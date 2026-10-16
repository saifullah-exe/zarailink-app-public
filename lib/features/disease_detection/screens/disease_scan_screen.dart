import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../classifiers/cotton_disease_classifier.dart';
import '../classifiers/sugarcane_disease_classifier.dart';
import '../classifiers/maize_disease_classifier.dart';
import '../classifiers/potato_disease_classifier.dart';
import '../classifiers/apple_disease_classifier.dart';
import '../classifiers/banana_disease_classifier.dart';
import '../classifiers/mango_disease_classifier.dart';
import '../classifiers/chilli_disease_classifier.dart';
import '../classifiers/wheat_combined_classifier.dart';
import '../classifiers/tomato_combined_classifier.dart';
import '../context/disease_names.dart';
import '../context/disease_rules.dart';
import '../context/weather_cache.dart';
import '../widgets/weather_context_card.dart';

/// Supported crops for on-device disease detection.
/// Wheat and Tomato each run two models on the same photo (ours + the
/// alternate model in assets/models/alternates/) and show one answer; see
/// wheat_combined_classifier.dart and tomato_combined_classifier.dart.
enum CropType {
  wheat(
    name: 'Wheat',
    urduName: 'گندم',
    emoji: '🌾',
    modelDesc: 'Wheat: 2 models (alternate main + ours for Tan spot)',
    modelDescUr: 'دو ماڈل مل کر جانچتے ہیں',
  ),
  tomato(
    name: 'Tomato',
    urduName: 'ٹماٹر',
    emoji: '🍅',
    modelDesc: 'Tomato: 2 models (ours main + alternate for Mosaic)',
    modelDescUr: 'دو ماڈل مل کر جانچتے ہیں',
  ),
  cotton(
    name: 'Cotton',
    urduName: 'کپاس',
    emoji: '🌿',
    modelDesc: 'Cotton Disease Model (Quantized • 13 classes)',
    modelDescUr: 'بیماری ماڈل • 13 اقسام',
  ),
  sugarcane(
    name: 'Sugarcane',
    urduName: 'گنا',
    emoji: '🎋',
    modelDesc: 'Sugarcane Disease Model (Quantized • 6 classes)',
    modelDescUr: 'بیماری ماڈل • 6 اقسام',
  ),
  maize(
    name: 'Maize',
    urduName: 'مکئی',
    emoji: '🌽',
    modelDesc: 'Maize Disease Model (Quantized • 5 classes)',
    modelDescUr: 'بیماری ماڈل • 5 اقسام',
  ),
  potato(
    name: 'Potato',
    urduName: 'آلو',
    emoji: '🥔',
    modelDesc: 'Potato Disease Model (Quantized • 3 classes)',
    modelDescUr: 'بیماری ماڈل • 3 اقسام',
  ),
  apple(
    name: 'Apple',
    urduName: 'سیب',
    emoji: '🍎',
    modelDesc: 'Apple Disease Model (Quantized • 6 classes)',
    modelDescUr: 'بیماری ماڈل • 6 اقسام',
  ),
  banana(
    name: 'Banana',
    urduName: 'کیلا',
    emoji: '🍌',
    modelDesc: 'Banana Disease Model (Quantized • 3 classes)',
    modelDescUr: 'بیماری ماڈل • 3 اقسام',
  ),
  mango(
    name: 'Mango',
    urduName: 'آم',
    emoji: '🥭',
    modelDesc: 'Mango Disease Model (Quantized • 6 classes)',
    modelDescUr: 'بیماری ماڈل • 6 اقسام',
  ),
  chilli(
    name: 'Chilli',
    urduName: 'مرچ',
    emoji: '🌶️',
    modelDesc: 'Chilli Disease Model (Quantized • 5 classes)',
    modelDescUr: 'بیماری ماڈل • 5 اقسام',
  );

  final String name;
  final String urduName;
  final String emoji;
  final String modelDesc;
  final String modelDescUr;

  const CropType({
    required this.name,
    required this.urduName,
    required this.emoji,
    required this.modelDesc,
    required this.modelDescUr,
  });

  /// Crop name in the app language.
  String label(String lang) => lang == 'ur' ? urduName : name;
}

class DiseaseScanScreen extends StatefulWidget {
  const DiseaseScanScreen({super.key, this.showAppBar = true});

  /// false when the screen is a tab inside a page that has its own app bar
  /// (MainPage bottom navigation).
  final bool showAppBar;

  @override
  State<DiseaseScanScreen> createState() => _DiseaseScanScreenState();
}

class _DiseaseScanScreenState extends State<DiseaseScanScreen> {
  CropType _selectedCrop = CropType.wheat;

  final WheatCombinedClassifier _wheatClassifier = WheatCombinedClassifier();
  final TomatoCombinedClassifier _tomatoClassifier = TomatoCombinedClassifier();
  final CottonDiseaseClassifier _cottonClassifier = CottonDiseaseClassifier();
  final SugarcaneDiseaseClassifier _sugarcaneClassifier =
      SugarcaneDiseaseClassifier();
  final MaizeDiseaseClassifier _maizeClassifier = MaizeDiseaseClassifier();
  final PotatoDiseaseClassifier _potatoClassifier = PotatoDiseaseClassifier();
  final AppleDiseaseClassifier _appleClassifier = AppleDiseaseClassifier();
  final BananaDiseaseClassifier _bananaClassifier = BananaDiseaseClassifier();
  final MangoDiseaseClassifier _mangoClassifier = MangoDiseaseClassifier();
  final ChilliDiseaseClassifier _chilliClassifier = ChilliDiseaseClassifier();
  final ImagePicker _picker = ImagePicker();

  bool _wheatLoaded = false;
  bool _tomatoLoaded = false;
  bool _cottonLoaded = false;
  bool _sugarcaneLoaded = false;
  bool _maizeLoaded = false;
  bool _potatoLoaded = false;
  bool _appleLoaded = false;
  bool _bananaLoaded = false;
  bool _mangoLoaded = false;
  bool _chilliLoaded = false;
  bool _isInitializing = true;
  String? _wheatLoadError;
  String? _tomatoLoadError;
  String? _cottonLoadError;
  String? _sugarcaneLoadError;
  String? _maizeLoadError;
  String? _potatoLoadError;
  String? _appleLoadError;
  String? _bananaLoadError;
  String? _mangoLoadError;
  String? _chilliLoadError;

  File? _selectedImage;
  DiseasePrediction? _result;
  CropType? _resultCrop;
  bool _isClassifying = false;
  String? _errorMessage;

  /// Urdu disease names (from the weather rules file); null until loaded.
  DiseaseRules? _rules;

  @override
  void initState() {
    super.initState();
    _initAllModels();
    DiseaseRules.load().then((r) {
      if (mounted) setState(() => _rules = r);
    }).catchError((_) {}); // names then stay in English
    // Weather for the context card: refresh the saved copy in the background
    // (no permission pop-up here; the card asks when needed).
    WeatherCache.instance.warmUp();
  }

  Future<void> _initAllModels() async {
    setState(() => _isInitializing = true);
    await Future.wait([
      _loadWheat(),
      _loadTomato(),
      _loadCotton(),
      _loadSugarcane(),
      _loadMaize(),
      _loadPotato(),
      _loadApple(),
      _loadBanana(),
      _loadMango(),
      _loadChilli(),
    ]);
    if (mounted) {
      setState(() => _isInitializing = false);
    }
  }

  Future<void> _loadWheat() async {
    try {
      await _wheatClassifier.loadModel();
      if (mounted) {
        setState(() {
          _wheatLoaded = true;
          _wheatLoadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _wheatLoaded = false;
          _wheatLoadError = e.toString();
        });
      }
    }
  }

  Future<void> _loadTomato() async {
    try {
      await _tomatoClassifier.loadModel();
      if (mounted) {
        setState(() {
          _tomatoLoaded = true;
          _tomatoLoadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _tomatoLoaded = false;
          _tomatoLoadError = e.toString();
        });
      }
    }
  }

  Future<void> _loadCotton() async {
    try {
      await _cottonClassifier.loadModel();
      if (mounted) {
        setState(() {
          _cottonLoaded = true;
          _cottonLoadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _cottonLoaded = false;
          _cottonLoadError = e.toString();
        });
      }
    }
  }

  Future<void> _loadSugarcane() async {
    try {
      await _sugarcaneClassifier.loadModel();
      if (mounted) {
        setState(() {
          _sugarcaneLoaded = true;
          _sugarcaneLoadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _sugarcaneLoaded = false;
          _sugarcaneLoadError = e.toString();
        });
      }
    }
  }

  Future<void> _loadMaize() async {
    try {
      await _maizeClassifier.loadModel();
      if (mounted) {
        setState(() {
          _maizeLoaded = true;
          _maizeLoadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _maizeLoaded = false;
          _maizeLoadError = e.toString();
        });
      }
    }
  }

  Future<void> _loadPotato() async {
    try {
      await _potatoClassifier.loadModel();
      if (mounted) {
        setState(() {
          _potatoLoaded = true;
          _potatoLoadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _potatoLoaded = false;
          _potatoLoadError = e.toString();
        });
      }
    }
  }

  Future<void> _loadApple() async {
    try {
      await _appleClassifier.loadModel();
      if (mounted) {
        setState(() {
          _appleLoaded = true;
          _appleLoadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _appleLoaded = false;
          _appleLoadError = e.toString();
        });
      }
    }
  }

  Future<void> _loadBanana() async {
    try {
      await _bananaClassifier.loadModel();
      if (mounted) {
        setState(() {
          _bananaLoaded = true;
          _bananaLoadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _bananaLoaded = false;
          _bananaLoadError = e.toString();
        });
      }
    }
  }

  Future<void> _loadMango() async {
    try {
      await _mangoClassifier.loadModel();
      if (mounted) {
        setState(() {
          _mangoLoaded = true;
          _mangoLoadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _mangoLoaded = false;
          _mangoLoadError = e.toString();
        });
      }
    }
  }

  Future<void> _loadChilli() async {
    try {
      await _chilliClassifier.loadModel();
      if (mounted) {
        setState(() {
          _chilliLoaded = true;
          _chilliLoadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _chilliLoaded = false;
          _chilliLoadError = e.toString();
        });
      }
    }
  }


  bool _isCropLoaded(CropType crop) {
    switch (crop) {
      case CropType.wheat:
        return _wheatLoaded;
      case CropType.tomato:
        return _tomatoLoaded;
      case CropType.cotton:
        return _cottonLoaded;
      case CropType.sugarcane:
        return _sugarcaneLoaded;
      case CropType.maize:
        return _maizeLoaded;
      case CropType.potato:
        return _potatoLoaded;
      case CropType.apple:
        return _appleLoaded;
      case CropType.banana:
        return _bananaLoaded;
      case CropType.mango:
        return _mangoLoaded;
      case CropType.chilli:
        return _chilliLoaded;
    }
  }

  bool get _isCurrentModelReady => _isCropLoaded(_selectedCrop);

  String? get _currentModelError {
    switch (_selectedCrop) {
      case CropType.wheat:
        return _wheatLoadError;
      case CropType.tomato:
        return _tomatoLoadError;
      case CropType.cotton:
        return _cottonLoadError;
      case CropType.sugarcane:
        return _sugarcaneLoadError;
      case CropType.maize:
        return _maizeLoadError;
      case CropType.potato:
        return _potatoLoadError;
      case CropType.apple:
        return _appleLoadError;
      case CropType.banana:
        return _bananaLoadError;
      case CropType.mango:
        return _mangoLoadError;
      case CropType.chilli:
        return _chilliLoadError;
    }
  }

  Future<void> _pickAndClassify(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 90);
      if (picked == null) return; // user cancelled

      final imageFile = File(picked.path);
      setState(() {
        _selectedImage = imageFile;
        _errorMessage = null;
      });

      await _classifyImage(imageFile);
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = context.tr('ds_pick_failed', {'error': '$e'}));
      }
    }
  }

  Future<void> _classifyImage(File imageFile) async {
    final activeCrop = _selectedCrop;

    if (!_isCurrentModelReady) {
      setState(() {
        _errorMessage = context.tr('ds_not_ready_error', {
          'crop': _cropName(activeCrop),
          'reason': _currentModelError ?? context.tr('ds_wait_load'),
        });
      });
      return;
    }

    setState(() {
      _isClassifying = true;
      _errorMessage = null;
      _result = null;
    });

    try {
      final DiseasePrediction prediction;
      switch (activeCrop) {
        case CropType.wheat:
          prediction = await _wheatClassifier.classify(imageFile);
          break;
        case CropType.tomato:
          prediction = await _tomatoClassifier.classify(imageFile);
          break;
        case CropType.cotton:
          prediction = await _cottonClassifier.classify(imageFile);
          break;
        case CropType.sugarcane:
          prediction = await _sugarcaneClassifier.classify(imageFile);
          break;
        case CropType.maize:
          prediction = await _maizeClassifier.classify(imageFile);
          break;
        case CropType.potato:
          prediction = await _potatoClassifier.classify(imageFile);
          break;
        case CropType.apple:
          prediction = await _appleClassifier.classify(imageFile);
          break;
        case CropType.banana:
          prediction = await _bananaClassifier.classify(imageFile);
          break;
        case CropType.mango:
          prediction = await _mangoClassifier.classify(imageFile);
          break;
        case CropType.chilli:
          prediction = await _chilliClassifier.classify(imageFile);
          break;
      }

      if (mounted) {
        setState(() {
          _result = prediction;
          _resultCrop = activeCrop;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = context.tr('ds_classify_failed',
              {'crop': _cropName(_selectedCrop), 'error': '$e'});
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isClassifying = false);
      }
    }
  }

  Future<void> _onCropChanged(CropType? newCrop) async {
    if (newCrop == null || newCrop == _selectedCrop) return;
    setState(() {
      _selectedCrop = newCrop;
      _errorMessage = null;
    });


    // If an image is already loaded, automatically re-classify using the newly chosen crop model
    if (_selectedImage != null) {
      _classifyImage(_selectedImage!);
    }
  }

  @override
  void dispose() {
    _wheatClassifier.dispose();
    _tomatoClassifier.dispose();
    _cottonClassifier.dispose();
    _sugarcaneClassifier.dispose();
    _maizeClassifier.dispose();
    _potatoClassifier.dispose();
    _appleClassifier.dispose();
    _bananaClassifier.dispose();
    _mangoClassifier.dispose();
    _chilliClassifier.dispose();
    super.dispose();
  }

  String get _lang => Localizations.localeOf(context).languageCode;

  String _cropName(CropType crop) => crop.label(_lang);

  /// "Wheat (گندم)" in English, "گندم (Wheat)" in Urdu.
  String _cropOption(CropType crop) => _lang == 'ur'
      ? '${crop.urduName} (${crop.name})'
      : '${crop.name} (${crop.urduName})';

  String _modelDesc(CropType crop) =>
      _lang == 'ur' ? crop.modelDescUr : crop.modelDesc;

  /// Classifier label in the app language.
  String _diseaseText(String label) => diseaseLabel(
      label, _rules?.crops[(_resultCrop ?? _selectedCrop).name.toLowerCase()], _lang);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F6),
      appBar: widget.showAppBar
          ? AppBar(
              title: Text(context.tr('ds_title', {
                'emoji': _selectedCrop.emoji,
                'crop': _cropName(_selectedCrop),
              })),
              backgroundColor: AppColors.forestGreen,
              foregroundColor: Colors.white,
              elevation: 0,
              centerTitle: true,
            )
          : null,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Crop Selector Card ──
            _buildCropSelectorCard(),
            const SizedBox(height: 16),

            // ── Image Preview Area ──
            _buildImageCard(),
            const SizedBox(height: 16),

            // ── Action Buttons (Camera & Gallery) ──
            _buildActionButtons(),
            const SizedBox(height: 20),

            // ── Loading Spinner ──
            if (_isClassifying) _buildClassifyingIndicator(),

            // ── Error Message ──
            if (_errorMessage != null) _buildErrorCard(_errorMessage!),

            // ── Classification Result Card ──
            if (_result != null && !_isClassifying) _buildResultCard(_result!),

            // ── Weather & spray advice (context layer; never changes the result) ──
            if (_result != null && !_isClassifying && _resultCrop != null)
              WeatherContextCard(
                key: ObjectKey(_result),
                crop: _resultCrop!.name.toLowerCase(),
                prediction: _result!,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCropSelectorCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.slate200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.green50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.spa_rounded,
                  color: AppColors.forestGreen,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('ds_select_crop'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.almostBlack,
                      ),
                    ),
                    Text(
                      context.tr('ds_select_crop_sub'),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.slate500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Dropdown
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAF8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.slate300),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<CropType>(
                value: _selectedCrop,
                isExpanded: true,
                itemHeight: null,
                icon: const Icon(
                  Icons.arrow_drop_down_circle_rounded,
                  color: AppColors.forestGreen,
                ),
                selectedItemBuilder: (BuildContext context) {
                  return CropType.values.map((crop) {
                    final isLoaded = _isCropLoaded(crop);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Text(
                            crop.emoji,
                            style: const TextStyle(fontSize: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _cropOption(crop),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: AppColors.almostBlack,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _modelDesc(crop),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isLoaded
                                        ? AppColors.seaGreen
                                        : Colors.orange.shade800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList();
                },
                items: CropType.values.map((crop) {
                  final isLoaded = _isCropLoaded(crop);
                  return DropdownMenuItem<CropType>(
                    value: crop,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Text(
                            crop.emoji,
                            style: const TextStyle(fontSize: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _cropOption(crop),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: AppColors.almostBlack,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _modelDesc(crop),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isLoaded
                                        ? AppColors.seaGreen
                                        : Colors.orange.shade800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
                onChanged: _isClassifying ? null : _onCropChanged,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Status indicator for active model
          _buildModelStatusIndicator(),
        ],
      ),
    );
  }

  Widget _buildModelStatusIndicator() {
    if (_isInitializing) {
      return Row(
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.seaGreen),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.tr('ds_loading_models'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.slate500),
            ),
          ),
        ],
      );
    }

    if (_isCurrentModelReady) {
      return Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: AppColors.seaGreen, size: 16),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              context.tr('ds_model_ready', {'crop': _cropName(_selectedCrop)}),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.seaGreen,
              ),
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 16),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            context.tr('ds_model_not_ready',
                {'error': _currentModelError ?? context.tr('ds_init_failed')}),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: Colors.redAccent),
          ),
        ),
        TextButton(
          onPressed: () {
            switch (_selectedCrop) {
              case CropType.wheat:
                _loadWheat();
                break;
              case CropType.tomato:
                _loadTomato();
                break;
              case CropType.cotton:
                _loadCotton();
                break;
              case CropType.sugarcane:
                _loadSugarcane();
                break;
              case CropType.maize:
                _loadMaize();
                break;
              case CropType.potato:
                _loadPotato();
                break;
              case CropType.apple:
                _loadApple();
                break;
              case CropType.banana:
                _loadBanana();
                break;
              case CropType.mango:
                _loadMango();
                break;
              case CropType.chilli:
                _loadChilli();
                break;
            }
          },
          child: Text(context.tr('retry'), style: const TextStyle(fontSize: 12)),
        ),
      ],
    );
  }

  Widget _buildImageCard() {
    return Container(
      height: 260,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.slate200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: _selectedImage != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    _selectedImage!,
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: CircleAvatar(
                      backgroundColor: Colors.black54,
                      radius: 18,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.close, color: Colors.white, size: 18),
                        onPressed: () {
                          setState(() {
                            _selectedImage = null;
                            _result = null;
                            _errorMessage = null;
                          });
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _selectedCrop.emoji,
                            style: const TextStyle(fontSize: 14),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            context.tr('ds_target', {'crop': _cropName(_selectedCrop)}),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.green50,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.filter_vintage_rounded,
                      size: 48,
                      color: AppColors.forestGreen.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    context.tr('ds_no_image', {'crop': _cropName(_selectedCrop)}),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.almostBlack,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    switch (_selectedCrop) {
                      CropType.maize => context.tr('ds_tip_maize'),
                      CropType.apple => context.tr('ds_tip_apple'),
                      CropType.banana => context.tr('ds_tip_banana'),
                      CropType.mango => context.tr('ds_tip_mango'),
                      CropType.chilli => context.tr('ds_tip_chilli'),
                      _ => context.tr('ds_tip_default', {
                          'crop': _lang == 'ur'
                              ? _selectedCrop.urduName
                              : _selectedCrop.name.toLowerCase(),
                        }),
                    },
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.slate500,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.forestGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 2,
            ),
            icon: const Icon(Icons.camera_alt_rounded),
            label: Text(
              context.tr('camera'),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            onPressed: _isClassifying ? null : () => _pickAndClassify(ImageSource.camera),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.forestGreen,
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: const BorderSide(color: AppColors.forestGreen, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            icon: const Icon(Icons.photo_library_rounded),
            label: Text(
              context.tr('gallery'),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            onPressed: _isClassifying ? null : () => _pickAndClassify(ImageSource.gallery),
          ),
        ),
      ],
    );
  }

  Widget _buildClassifyingIndicator() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.slate200),
      ),
      child: Column(
        children: [
          const SizedBox(
            width: 36,
            height: 36,
            child: CircularProgressIndicator(
              color: AppColors.forestGreen,
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            context.tr('ds_analyzing', {'crop': _cropName(_selectedCrop)}),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.forestGreen,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr('ds_on_device'),
            style: const TextStyle(fontSize: 12, color: AppColors.slate500),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(String error) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEBEE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFCDD2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: Colors.redAccent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              error,
              style: const TextStyle(fontSize: 13, color: Color(0xFFC62828)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard(DiseasePrediction result) {
    final isHealthy = result.label.toLowerCase().contains('healthy');
    final confidencePct = (result.confidence * 100).clamp(0.0, 100.0);
    final isNotSure = result.label.startsWith('Not sure');
    final isPossible = result.label.startsWith('Possible'); // weak class: confirm with an expert
    final badgeColor = isHealthy
        ? AppColors.forestGreen
        : (isNotSure || isPossible ? Colors.orange.shade800 : const Color(0xFFD32F2F));
    final badgeBg = isHealthy
        ? AppColors.green50
        : (isNotSure || isPossible ? Colors.orange.shade50 : const Color(0xFFFFEBEE));

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isHealthy ? AppColors.seaGreen.withValues(alpha: 0.3) : Colors.red.shade200,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with crop tag and badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.slate100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    context.tr('ds_scan_result', {
                      'emoji': _resultCrop?.emoji ?? '',
                      'crop': _resultCrop == null ? '' : _cropName(_resultCrop!),
                    }),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.slate700,
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isHealthy ? Icons.check_circle_rounded : Icons.warning_rounded,
                      size: 14,
                      color: badgeColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      context.tr(isHealthy
                          ? 'ds_healthy_leaf'
                          : (isNotSure ? 'ds_not_sure' : (isPossible ? 'ds_possible' : 'ds_detected'))),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: badgeColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Disease Name
          Text(
            _diseaseText(result.label),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.almostBlack,
            ),
          ),
          const SizedBox(height: 6),

          // Confidence Progress Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.tr('ds_confidence', {'pct': confidencePct.toStringAsFixed(1)}),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: badgeColor,
                ),
              ),
              Text(
                context.tr(confidencePct >= 80
                    ? 'ds_conf_high'
                    : (confidencePct >= 50 ? 'ds_conf_mid' : 'ds_conf_low')),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.slate500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (confidencePct / 100).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppColors.slate200,
              valueColor: AlwaysStoppedAnimation<Color>(badgeColor),
            ),
          ),

          // Other Possibilities
          if (result.topPredictions.length > 1) ...[
            const SizedBox(height: 18),
            const Divider(),
            const SizedBox(height: 8),
            Text(
              context.tr('ds_other'),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.slate700,
              ),
            ),
            const SizedBox(height: 10),
            ...result.topPredictions.skip(1).map((prediction) {
              final pct = (prediction.value * 100).clamp(0.0, 100.0);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            _diseaseText(prediction.key),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.almostBlack,
                            ),
                          ),
                        ),
                        Text(
                          '${pct.toStringAsFixed(1)}%',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.slate500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (pct / 100).clamp(0.0, 1.0),
                        minHeight: 4,
                        backgroundColor: AppColors.slate100,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.slate400),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],

          const SizedBox(height: 12),
          // Quick Tip
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAF8),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 16, color: AppColors.forestGreen),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr('ds_switch_tip'),
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}