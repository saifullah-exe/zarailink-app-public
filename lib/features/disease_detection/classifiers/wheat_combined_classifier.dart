// ============================================================================
// wheat_combined_classifier.dart
//
// Wheat scan = two models on the same photo, one answer shown to the user:
//   * main model     : assets/models/alternates/wheat.tflite (better overall
//                      in the phone test, 2026-10-08)
//   * Tan spot model : our wheat_model.tflite (better on Tan spot)
//
// Rule: if our model's top answer is Tan spot with confidence >= kTanSpotMinConf,
// the result is Tan spot. Otherwise the main model's answer is used.
// Tune kTanSpotMinConf after phone testing: too low and Tan spot overrides
// correct answers of the main model, too high and Tan spot is missed.
// ============================================================================

import 'dart:io';

import 'alternate_classifier.dart';
import 'wheat_disease_classifier.dart';

const double kTanSpotMinConf = 0.60;

class WheatCombinedClassifier {
  final AlternateClassifier _main = AlternateClassifier('wheat');
  final WheatDiseaseClassifier _tanSpot = WheatDiseaseClassifier();

  bool get isLoaded => _main.isLoaded && _tanSpot.isLoaded;

  Future<void> loadModel() async {
    await Future.wait([_main.loadModel(), _tanSpot.loadModel()]);
  }

  // our labels file has notes after some names ("Tan spot  my"), so match the start
  static bool _isTanSpot(String label) =>
      label.trim().toLowerCase().startsWith('tan spot');

  Future<DiseasePrediction> classify(File imageFile) async {
    final results = await Future.wait(
        [_main.classify(imageFile), _tanSpot.classify(imageFile)]);
    final main = results[0];
    final ours = results[1];

    if (_isTanSpot(ours.label) && ours.confidence >= kTanSpotMinConf) {
      return DiseasePrediction(
        label: 'Tan spot',
        confidence: ours.confidence,
        topPredictions: [
          MapEntry('Tan spot', ours.confidence),
          ...main.topPredictions.where((e) => !_isTanSpot(e.key)).take(2),
        ],
        rawTop: [
          MapEntry('Tan spot', ours.confidence),
          ...main.rawTop.where((e) => !_isTanSpot(e.key)).take(2),
        ],
      );
    }
    return main;
  }

  void dispose() {
    _main.dispose();
    _tanSpot.dispose();
  }
}
