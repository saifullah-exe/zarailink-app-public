import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../classifiers/apple_disease_classifier.dart';
import '../classifiers/banana_disease_classifier.dart';
import '../classifiers/chilli_disease_classifier.dart';
import '../classifiers/cotton_disease_classifier.dart';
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

/// One crop's on-device model, whatever classifier class backs it.
class CropModel {
  final Future<void> Function() load;
  final Future<DiseasePrediction> Function(File image) classify;
  final void Function() dispose;
  const CropModel({required this.load, required this.classify, required this.dispose});
}

/// The ten crop models. Released when no scan screen uses them.
/// Override in tests to supply fakes.
final cropModelsProvider = Provider.autoDispose<Map<CropType, CropModel>>((ref) {
  CropModel wrap(dynamic c) => CropModel(
        load: () => c.loadModel() as Future<void>,
        classify: (f) => c.classify(f) as Future<DiseasePrediction>,
        dispose: () => c.dispose(),
      );
  final models = {
    CropType.wheat: wrap(WheatCombinedClassifier()),
    CropType.tomato: wrap(TomatoCombinedClassifier()),
    CropType.cotton: wrap(CottonDiseaseClassifier()),
    CropType.sugarcane: wrap(SugarcaneDiseaseClassifier()),
    CropType.maize: wrap(MaizeDiseaseClassifier()),
    CropType.potato: wrap(PotatoDiseaseClassifier()),
    CropType.apple: wrap(AppleDiseaseClassifier()),
    CropType.banana: wrap(BananaDiseaseClassifier()),
    CropType.mango: wrap(MangoDiseaseClassifier()),
    CropType.chilli: wrap(ChilliDiseaseClassifier()),
  };
  ref.onDispose(() {
    for (final m in models.values) {
      m.dispose();
    }
  });
  return models;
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

enum ScanErrorKind { notReady, pickFailed, classifyFailed }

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

class DiseaseScanNotifier extends AutoDisposeNotifier<ScanState> {
  late Map<CropType, CropModel> _models;
  final _picker = ImagePicker();
  bool _alive = true;

  @override
  ScanState build() {
    _models = ref.watch(cropModelsProvider);
    _alive = true;
    ref.onDispose(() => _alive = false);
    // Weather for the advice card: refresh the saved copy in the background
    // (no permission pop-up here; the card asks when needed).
    WeatherCache.instance.warmUp();
    Future.microtask(() => Future.wait(CropType.values.map(_load)));
    return ScanState(models: {for (final c in CropType.values) c: const ModelStatus(ModelLoad.loading)});
  }

  void _setModel(CropType c, ModelStatus s) {
    if (!_alive) return;
    state = state.copyWith(models: {...state.models, c: s});
  }

  Future<void> _load(CropType c) async {
    _setModel(c, const ModelStatus(ModelLoad.loading));
    try {
      await _models[c]!.load();
      _setModel(c, const ModelStatus(ModelLoad.ready));
    } catch (e) {
      debugPrint('Disease model ${c.name} failed to load: $e');
      _setModel(c, ModelStatus(ModelLoad.failed, e.toString()));
    }
  }

  /// Try loading the selected crop's model again.
  Future<void> retryModel() => _load(state.crop);

  /// Choose a crop; a photo already on screen is checked again with it.
  Future<void> selectCrop(CropType c) async {
    if (c == state.crop) return;
    state = state.copyWith(crop: c, clearError: true);
    final img = state.image;
    if (img != null) await _classify(img);
  }

  void clearPhoto() => state = state.copyWith(clearImage: true, clearResult: true, clearError: true);

  Future<void> pickAndClassify(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 90);
      if (picked == null || !_alive) return; // cancelled
      final file = File(picked.path);
      state = state.copyWith(image: file, clearError: true);
      await _classify(file);
    } catch (e) {
      debugPrint('Disease scan: image pick failed: $e');
      if (_alive) state = state.copyWith(error: ScanError(ScanErrorKind.pickFailed, state.crop, '$e'));
    }
  }

  Future<void> _classify(File image) async {
    final crop = state.crop;
    final status = state.statusOf(crop);
    if (!status.ready) {
      state = state.copyWith(error: ScanError(ScanErrorKind.notReady, crop, status.error));
      return;
    }
    state = state.copyWith(classifying: true, clearError: true, clearResult: true);
    try {
      final p = await _models[crop]!.classify(image);
      if (_alive) state = state.copyWith(result: p, resultCrop: crop);
    } catch (e) {
      debugPrint('Disease scan: ${crop.name} classify failed: $e');
      if (_alive) state = state.copyWith(error: ScanError(ScanErrorKind.classifyFailed, crop, '$e'));
    } finally {
      if (_alive) state = state.copyWith(classifying: false);
    }
  }
}

final diseaseScanProvider = AutoDisposeNotifierProvider<DiseaseScanNotifier, ScanState>(DiseaseScanNotifier.new);
