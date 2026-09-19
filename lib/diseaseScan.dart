// disease_scan_screen.dart
//
// Example screen: user taps a button, picks/takes a photo, the photo is
// classified on-device using WheatDiseaseClassifier, and the result is
// shown on screen. Wire this up as a route in your app, or copy the
// pattern into your own screen.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'wheat_disease_classifier.dart';

class DiseaseScanScreen extends StatefulWidget {
  const DiseaseScanScreen({super.key});

  @override
  State<DiseaseScanScreen> createState() => _DiseaseScanScreenState();
}

class _DiseaseScanScreenState extends State<DiseaseScanScreen> {
  final _classifier = WheatDiseaseClassifier();
  final _picker = ImagePicker();

  File? _selectedImage;
  DiseasePrediction? _result;
  bool _isModelLoading = true;
  bool _isClassifying = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  Future<void> _loadModel() async {
    try {
      await _classifier.loadModel();
    } catch (e) {
      _errorMessage = 'Failed to load model: $e';
    }
    setState(() => _isModelLoading = false);
  }

  Future<void> _pickAndClassify(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 90);
    if (picked == null) return; // user cancelled

    final imageFile = File(picked.path);
    setState(() {
      _selectedImage = imageFile;
      _result = null;
      _isClassifying = true;
      _errorMessage = null;
    });

    try {
      final result = await _classifier.classify(imageFile);
      setState(() => _result = result);
    } catch (e) {
      setState(() => _errorMessage = 'Could not classify image: $e');
    } finally {
      setState(() => _isClassifying = false);
    }
  }

  @override
  void dispose() {
    _classifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Wheat Disease Scanner')),
      body: _isModelLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (_selectedImage != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(_selectedImage!, height: 260, fit: BoxFit.cover),
              )
            else
              Container(
                height: 260,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(child: Text('No image selected')),
              ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Camera'),
                    onPressed: () => _pickAndClassify(ImageSource.camera),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Gallery'),
                    onPressed: () => _pickAndClassify(ImageSource.gallery),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            if (_isClassifying) const CircularProgressIndicator(),

            if (_errorMessage != null)
              Text(_errorMessage!, style: const TextStyle(color: Colors.red)),

            if (_result != null) _buildResultCard(_result!),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(DiseasePrediction result) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              result.label,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Text('${(result.confidence * 100).toStringAsFixed(1)}% confidence'),
            const SizedBox(height: 12),
            const Text('Other possibilities:', style: TextStyle(fontWeight: FontWeight.w600)),
            ...result.topPredictions.skip(1).map(
                  (p) => Text('${p.key} — ${(p.value * 100).toStringAsFixed(1)}%'),
            ),
          ],
        ),
      ),
    );
  }
}