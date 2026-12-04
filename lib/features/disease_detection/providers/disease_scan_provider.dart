import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../crop/data/last_scan.dart';
import '../classifiers/apple_disease_classifier.dart';
import '../classifiers/banana_disease_classifier.dart';
import '../classifiers/chilli_disease_classifier.dart';
import '../classifiers/cotton_disease_classifier.dart';
import '../classifiers/leaf_gate_classifier.dart';
import '../classifiers/maize_disease_classifier.dart';
import '../classifiers/mango_disease_classifier.dart';
import '../classifiers/potato_disease_classifier.dart';
import '../classifiers/sugarcane_disease_classifier.dart';
import '../classifiers/tomato_combined_classifier.dart';
import '../classifiers/wheat_combined_classifier.dart';
import '../classifiers/wheat_disease_classifier.dart' show DiseasePrediction;
import '../context/disease_rules.dart';
import '../context/weather_cache.dart';
import '../crop_type.dart';
import '../services/detect_upload.dart';

/// One crop's on-device model, whatever classifier class backs it.
class CropModel {
  final Future<void> Function() load;
  final Future<DiseasePrediction> Function(File image) classify;
  final void Function() dispose;
  const CropModel({required this.load, required this.classify, required this.dispose});
}

CropModel _wrap(dynamic c) => CropModel(
      load: () => c.loadModel() as Future<void>,
      classify: (f) => c.classify(f) as Future<DiseasePrediction>,
      dispose: () => c.dispose(),
    );

/// Makes each crop's model (not loaded yet). The models total ~250 MB, so
/// only the selected crop's is ever in memory; see [DiseaseScanNotifier].
/// Override in tests to supply fakes.
final cropModelsProvider = Provider<Map<CropType, CropModel Function()>>((ref) => {
      CropType.wheat: () => _wrap(WheatCombinedClassifier()),
      CropType.tomato: () => _wrap(TomatoCombinedClassifier()),
      CropType.cotton: () => _wrap(CottonDiseaseClassifier()),
      CropType.sugarcane: () => _wrap(SugarcaneDiseaseClassifier()),
      CropType.maize: () => _wrap(MaizeDiseaseClassifier()),
      CropType.potato: () => _wrap(PotatoDiseaseClassifier()),
      CropType.apple: () => _wrap(AppleDiseaseClassifier()),
      CropType.banana: () => _wrap(BananaDiseaseClassifier()),
      CropType.mango: () => _wrap(MangoDiseaseClassifier()),
      CropType.chilli: () => _wrap(ChilliDiseaseClassifier()),
    });

/// The leaf / not-leaf check run before any crop model.
class LeafGateModel {
  final Future<void> Function() load;
  final Future<LeafCheck> Function(File image) check;
  final void Function() dispose;
  const LeafGateModel({required this.load, required this.check, required this.dispose});
}

/// Makes the leaf check (small, kept loaded while the disease screen lives).
/// Override in tests to supply a fake.
final leafGateProvider = Provider<LeafGateModel Function()>((ref) => () {
      final g = LeafGateClassifier();
      return LeafGateModel(load: g.loadModel, check: g.check, dispose: g.dispose);
    });

/// Urdu disease names and weather rules (null until loaded / if missing).
final diseaseRulesProvider = FutureProvider<DiseaseRules?>((ref) async {
  try {
    return await DiseaseRules.load();
  } catch (_) {
    return null; // names then stay in English
  }
});

enum ModelLoad { loading, ready, failed }

class ModelStatus {
  final ModelLoad load;
  final String? error;
  const ModelStatus(this.load, [this.error]);
  bool get ready => load == ModelLoad.ready;
}

enum ScanErrorKind { notReady, pickFailed, classifyFailed, notLeaf, gateUnavailable }

/// A failure the screen turns into a sentence in the farmer's language.
class ScanError {
  final ScanErrorKind kind;
  final CropType crop;
  final String? detail;
  const ScanError(this.kind, this.crop, [this.detail]);
}

class ScanState {
  final CropType crop;
  final Map<CropType, ModelStatus> models;
  final File? image;
  final DiseasePrediction? result;
  final CropType? resultCrop;
  final bool classifying;
  final ScanError? error;

  const ScanState({
    this.crop = CropType.wheat,
    this.models = const {},
    this.image,
    this.result,
    this.resultCrop,
    this.classifying = false,
    this.error,
  });

  ModelStatus statusOf(CropType c) => models[c] ?? const ModelStatus(ModelLoad.loading);
  ModelStatus get current => statusOf(crop);

  ScanState copyWith({
    CropType? crop,
    Map<CropType, ModelStatus>? models,
    File? image,
    DiseasePrediction? result,
    CropType? resultCrop,
    bool? classifying,
    ScanError? error,
    bool clearImage = false,
    bool clearResult = false,
    bool clearError = false,
  }) =>
      ScanState(
        crop: crop ?? this.crop,
        models: models ?? this.models,
        image: clearImage ? null : (image ?? this.image),
        result: clearResult ? null : (result ?? this.result),
        resultCrop: clearResult ? null : (resultCrop ?? this.resultCrop),
        classifying: classifying ?? this.classifying,
        error: clearError ? null : (error ?? this.error),
      );
}

/// Holds one crop model at a time: loading all ten (~250 MB) at start made
/// phones kill or freeze the app. A model loads when the disease screen
/// opens ([warmUp]) or its crop is chosen, and the previous one is freed.
class DiseaseScanNotifier extends AutoDisposeNotifier<ScanState> {
  late Map<CropType, CropModel Function()> _factories;
  late LeafGateModel Function() _gateFactory;
  late DetectUploader _upload;
  final _picker = ImagePicker();
  bool _alive = true;
  ImageSource _lastSource = ImageSource.camera; // for "Retake photo"

  LeafGateModel? _gate;
  Future<LeafGateModel?>? _gateLoading;

  CropModel? _model; // loaded model, for [_modelCrop]
  CropType? _modelCrop;
  CropType? _wanted; // latest crop asked for; older loads are thrown away
  Future<void>? _loading;

  @override
  ScanState build() {
    _factories = ref.watch(cropModelsProvider);
    _gateFactory = ref.watch(leafGateProvider);
    _upload = ref.watch(detectUploaderProvider);
    _alive = true;
    ref.onDispose(() {
      _alive = false;
      _model?.dispose();
      _model = null;
      _gate?.dispose();
      _gate = null;
      _gateLoading = null;
    });
    return ScanState(models: {for (final c in CropType.values) c: const ModelStatus(ModelLoad.loading)});
  }

  void _setModel(CropType c, ModelStatus s) {
    if (!_alive) return;
    state = state.copyWith(models: {...state.models, c: s});
  }

  /// The disease screen is showing: get the selected crop's model ready, and
  /// refresh the saved weather for the advice card (no permission pop-up).
  void warmUp() {
    WeatherCache.instance.warmUp();
    _ensureGate();
    _ensure(state.crop);
  }

  /// The leaf check, loaded once. Null if its model is missing or failed to
  /// load; scans are then refused (never sent to a crop model unchecked), and
  /// the next scan tries loading again.
  Future<LeafGateModel?> _ensureGate() => _gateLoading ??= () async {
        final g = _gateFactory();
        try {
          await g.load();
        } catch (e) {
          debugPrint('Leaf check FAILED to load, scans are blocked: $e');
          _gateLoading = null;
          return null;
        }
        if (!_alive) {
          g.dispose();
          return null;
        }
        debugPrint('Leaf check loaded');
        return _gate = g;
      }();

  /// [c]'s model, loading it (and freeing the previous one) if needed.
  /// Null if it failed or another crop was chosen meanwhile.
  Future<CropModel?> _ensure(CropType c) async {
    _wanted = c;
    if (_modelCrop == c && _model != null) return _model;
    final inFlight = _loading;
    if (inFlight != null) {
      await inFlight;
      if (_modelCrop == c && _model != null) return _model;
      if (_wanted != c) return null;
    }
    final previous = _modelCrop;
    _model?.dispose();
    _model = null;
    _modelCrop = null;
    if (previous != null && previous != c) _setModel(previous, const ModelStatus(ModelLoad.loading));

    final m = _factories[c]!();
    _setModel(c, const ModelStatus(ModelLoad.loading));
    final load = () async {
      try {
        await m.load();
        if (!_alive || _wanted != c) {
          m.dispose(); // not needed any more
          return;
        }
        _model = m;
        _modelCrop = c;
        _setModel(c, const ModelStatus(ModelLoad.ready));
      } catch (e) {
        debugPrint('Disease model ${c.name} failed to load: $e');
        _setModel(c, ModelStatus(ModelLoad.failed, e.toString()));
      }
    }();
    _loading = load;
    await load;
    if (identical(_loading, load)) _loading = null;
    return _modelCrop == c ? _model : null;
  }

  /// Try loading the selected crop's model again.
  Future<void> retryModel() => _ensure(state.crop);

  /// Choose a crop; a photo already on screen is checked again with it.
  Future<void> selectCrop(CropType c) async {
    if (c == state.crop) return;
    state = state.copyWith(crop: c, clearError: true);
    final img = state.image;
    if (img != null) {
      await _classify(img);
    } else {
      await _ensure(c);
    }
  }

  void clearPhoto() => state = state.copyWith(clearImage: true, clearResult: true, clearError: true);

  /// "Retake photo" after the leaf check turned a photo down: same source
  /// (camera or gallery) as last time.
  Future<void> retake() async {
    clearPhoto();
    await pickAndClassify(_lastSource);
  }

  Future<void> pickAndClassify(ImageSource source) async {
    _lastSource = source;
    try {
      // Camera photos are 12+ MP; the models look at 224 px (chilli tiles a
      // 3x3 grid), so a smaller copy is plenty and decodes much faster.
      final picked = await _picker.pickImage(source: source, imageQuality: 90, maxWidth: 1280, maxHeight: 1280);
      if (picked == null || !_alive) return; // cancelled
      await scanFile(File(picked.path));
    } catch (e) {
      debugPrint('Disease scan: image pick failed: $e');
      if (_alive) state = state.copyWith(error: ScanError(ScanErrorKind.pickFailed, state.crop, '$e'));
    }
  }

  /// Shows [file] and checks it, as if it had just been picked.
  Future<void> scanFile(File file) async {
    state = state.copyWith(image: file, clearError: true);
    await _classify(file);
  }

  Future<void> _classify(File image) async {
    final crop = state.crop;
    state = state.copyWith(classifying: true, clearError: true, clearResult: true);
    // Not a leaf (a person, an object...): no disease name at all.
    final gate = await _ensureGate();
    if (!_alive) return;
    if (gate == null) {
      state = state.copyWith(classifying: false, error: ScanError(ScanErrorKind.gateUnavailable, crop));
      return;
    }
    try {
      final c = await gate.check(image);
      if (!_alive) return;
      debugPrint('Leaf check: p(leaf)=${c.leafProb.toStringAsFixed(3)}, threshold ${c.threshold} -> '
          '${c.isLeaf ? 'leaf' : 'NOT a leaf'}');
      if (!c.isLeaf) {
        state = state.copyWith(
          classifying: false,
          error: ScanError(ScanErrorKind.notLeaf, crop, 'leaf p=${c.leafProb.toStringAsFixed(3)}'),
        );
        return;
      }
    } catch (e) {
      debugPrint('Leaf check failed on this photo: $e');
      if (_alive) state = state.copyWith(classifying: false, error: ScanError(ScanErrorKind.classifyFailed, crop, '$e'));
      return;
    }
    // The model may still be loading (first scan after opening): wait for it.
    final model = await _ensure(crop);
    if (!_alive) return;
    if (model == null) {
      state = state.copyWith(
        classifying: false,
        error: ScanError(ScanErrorKind.notReady, crop, state.statusOf(crop).error),
      );
      return;
    }
    try {
      final p = await model.classify(image);
      if (_alive) state = state.copyWith(result: p, resultCrop: crop);
      // Module 3: the crop dashboard and ZaraiDost use the latest scan.
      unawaited(LastScanStore.save(LastScan(
        crop: crop.name,
        label: p.label,
        labelKey: p.labelKey,
        confidence: p.confidence,
        unsure: p.isUnsure,
        healthy: (p.labelKey ?? '').toLowerCase().contains('healthy'),
        at: DateTime.now(),
      )));
      // §19.3: the server keeps the phone's real result (not its mock).
      unawaited(_upload(image, crop.name, p));
    } catch (e) {
      debugPrint('Disease scan: ${crop.name} classify failed: $e');
      if (_alive) state = state.copyWith(error: ScanError(ScanErrorKind.classifyFailed, crop, '$e'));
    } finally {
      if (_alive) state = state.copyWith(classifying: false);
    }
  }
}

final diseaseScanProvider = AutoDisposeNotifierProvider<DiseaseScanNotifier, ScanState>(DiseaseScanNotifier.new);
