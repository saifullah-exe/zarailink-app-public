
import 'dart:io';

import 'alternate_classifier.dart';
import 'wheat_disease_classifier.dart';

const double kTanSpotMinConf = 0.60;

/// Shown instead of plain "Healthy". Must contain "Healthy" (the scan screen
/// checks for it to pick the green badge).
const String kWheatHealthyLabel =
    'Healthy (with caution) - no wheat disease found by this scanner';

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
    return combine(results[0], results[1]);
  }

  /// The two-model rule, kept free of TFLite so it can be unit tested.
  static DiseasePrediction combine(DiseasePrediction main, DiseasePrediction ours) {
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
    if (main.label.trim().toLowerCase() == 'healthy') {
      return DiseasePrediction(
        label: kWheatHealthyLabel,
        confidence: main.confidence,
        topPredictions: [
          MapEntry(kWheatHealthyLabel, main.confidence),
          ...main.topPredictions.skip(1).take(2),
        ],
        rawTop: main.rawTop,
      );
    }
    return main;
  }

  void dispose() {
    _main.dispose();
    _tanSpot.dispose();
  }
}
