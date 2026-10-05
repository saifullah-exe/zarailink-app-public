import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'core/theme/app_theme.dart';
import 'rice_disease_detection.dart';
import 'wheat_disease_classifier.dart';
import 'tomato_disease_classifier.dart';
import 'cotton_disease_classifier.dart';

/// Supported crops for on-device disease detection.
enum CropType {
  wheat(
    name: 'Wheat',
    urduName: 'گندم',
    emoji: '🌾',
    modelDesc: 'Wheat Disease Model (Float32 • 18 classes)',
  ),
  rice(
    name: 'Rice',
    urduName: 'چاول',
    emoji: '🍚',
    modelDesc: 'Rice Disease Model (INT8 Quantized • 9 classes)',
  ),
  tomato(
    name: 'Tomato',
    urduName: 'ٹماٹر',
    emoji: '🍅',
    modelDesc: 'Tomato Disease Model (Quantized • 11 classes)',
  ),
  cotton(
    name: 'Cotton',
    urduName: 'کپاس',
    emoji: '🌿',
    modelDesc: 'Cotton Disease Model (Quantized • 13 classes)',
  );

  final String name;
  final String urduName;
  final String emoji;
  final String modelDesc;

  const CropType({
    required this.name,
    required this.urduName,
    required this.emoji,
    required this.modelDesc,
  });
}

class DiseaseScanScreen extends StatefulWidget {
  const DiseaseScanScreen({super.key});

  @override
  State<DiseaseScanScreen> createState() => _DiseaseScanScreenState();
}

class _DiseaseScanScreenState extends State<DiseaseScanScreen> {
  CropType _selectedCrop = CropType.wheat;

  final WheatDiseaseClassifier _wheatClassifier = WheatDiseaseClassifier();
  final RiceDiseaseClassifier _riceClassifier = RiceDiseaseClassifier();
  final TomatoDiseaseClassifier _tomatoClassifier = TomatoDiseaseClassifier();
  final CottonDiseaseClassifier _cottonClassifier = CottonDiseaseClassifier();
  final ImagePicker _picker = ImagePicker();

  bool _wheatLoaded = false;
  bool _riceLoaded = false;
  bool _tomatoLoaded = false;
  bool _cottonLoaded = false;
  bool _isInitializing = true;
  String? _wheatLoadError;
  String? _riceLoadError;
  String? _tomatoLoadError;
  String? _cottonLoadError;

  File? _selectedImage;
  DiseasePrediction? _result;
  CropType? _resultCrop;
  bool _isClassifying = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initAllModels();
  }

  Future<void> _initAllModels() async {
    setState(() => _isInitializing = true);
    await Future.wait([
      _loadWheat(),
      _loadRice(),
      _loadTomato(),
      _loadCotton(),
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

  Future<void> _loadRice() async {
    try {
      await _riceClassifier.loadModel();
      if (mounted) {
        setState(() {
          _riceLoaded = true;
          _riceLoadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _riceLoaded = false;
          _riceLoadError = e.toString();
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

  bool _isCropLoaded(CropType crop) {
    switch (crop) {
      case CropType.wheat:
        return _wheatLoaded;
      case CropType.rice:
        return _riceLoaded;
      case CropType.tomato:
        return _tomatoLoaded;
      case CropType.cotton:
        return _cottonLoaded;
    }
  }

  bool get _isCurrentModelReady => _isCropLoaded(_selectedCrop);

  String? get _currentModelError {
    switch (_selectedCrop) {
      case CropType.wheat:
        return _wheatLoadError;
      case CropType.rice:
        return _riceLoadError;
      case CropType.tomato:
        return _tomatoLoadError;
      case CropType.cotton:
        return _cottonLoadError;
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
        setState(() => _errorMessage = 'Failed to select image: $e');
      }
    }
  }

  Future<void> _classifyImage(File imageFile) async {
    final activeCrop = _selectedCrop;

    if (!_isCurrentModelReady) {
      setState(() {
        _errorMessage =
            '${activeCrop.name} model is not ready. ${_currentModelError ?? "Please wait for it to load."}';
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
        case CropType.rice:
          prediction = await _riceClassifier.classify(imageFile);
          break;
        case CropType.tomato:
          prediction = await _tomatoClassifier.classify(imageFile);
          break;
        case CropType.cotton:
          prediction = await _cottonClassifier.classify(imageFile);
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
          _errorMessage = 'Could not classify ${_selectedCrop.name} image: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isClassifying = false);
      }
    }
  }

  void _onCropChanged(CropType? newCrop) {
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
    _riceClassifier.dispose();
    _tomatoClassifier.dispose();
    _cottonClassifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F6),
      appBar: AppBar(
        title: Text('${_selectedCrop.emoji} ${_selectedCrop.name} Disease Scanner'),
        backgroundColor: AppColors.forestGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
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
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Select Crop Model',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.almostBlack,
                      ),
                    ),
                    Text(
                      'Choose whether to detect Wheat, Rice, Tomato, or Cotton disease',
                      style: TextStyle(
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
                                  '${crop.name} (${crop.urduName})',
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
                                  crop.modelDesc,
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
                                  '${crop.name} (${crop.urduName})',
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
                                  crop.modelDesc,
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
      return const Row(
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.seaGreen),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Loading TensorFlow models into memory...',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: AppColors.slate500),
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
              '${_selectedCrop.name} model active and ready for scanning',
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
            'Model not ready: ${_currentModelError ?? "Initialization failed"}',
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
              case CropType.rice:
                _loadRice();
                break;
              case CropType.tomato:
                _loadTomato();
                break;
              case CropType.cotton:
                _loadCotton();
                break;
            }
          },
          child: const Text('Retry', style: TextStyle(fontSize: 12)),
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
                            'Target: ${_selectedCrop.name}',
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
                    'No ${_selectedCrop.name} Image Selected',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.almostBlack,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Take a clear photo of the ${_selectedCrop.name.toLowerCase()} leaf or pick from gallery',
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
            label: const Text(
              'Camera',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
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
            label: const Text(
              'Gallery',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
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
            'Analyzing ${_selectedCrop.name} Leaf with AI Model...',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.forestGreen,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Running inference on-device with TensorFlow Lite',
            style: TextStyle(fontSize: 12, color: AppColors.slate500),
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
    final badgeColor = isHealthy ? AppColors.forestGreen : const Color(0xFFD32F2F);
    final badgeBg = isHealthy ? AppColors.green50 : const Color(0xFFFFEBEE);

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
                    '${_resultCrop?.emoji ?? ""} ${_resultCrop?.name ?? ""} Scan Result',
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
                      isHealthy ? 'Healthy Leaf' : 'Disease Detected',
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
            result.label,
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
                '${confidencePct.toStringAsFixed(1)}% Confidence',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: badgeColor,
                ),
              ),
              Text(
                confidencePct >= 80
                    ? 'High Confidence'
                    : (confidencePct >= 50 ? 'Moderate' : 'Low Confidence'),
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
            const Text(
              'Other Possibilities',
              style: TextStyle(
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
                            prediction.key,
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
                    'To test another crop model, simply switch the dropdown above.',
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