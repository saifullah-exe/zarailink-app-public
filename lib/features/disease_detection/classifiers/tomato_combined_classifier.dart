// ============================================================================
// tomato_combined_classifier.dart
//
// Tomato scan = two models on the same photo, one answer shown to the user:
//   * main model   : our tomato_model_quant.tflite
//   * Mosaic virus : assets/models/alternates/tomato.tflite (better on mosaic
//                    in the phone comparison, 2026-10-08)
//
// Rules, in order:
//  1. The second model says Mosaic virus with confidence >= kMosaicMinConf
//     -> Mosaic virus.
//  2. Our answer is a class that failed in the phone test (both models got it
//     wrong: Bacterial spot, Septoria, Spider mites, Target spot)
//     -> "Not sure - confirm with an expert"; the model's guesses are listed
//        under "Other Possibilities".
//  3. Otherwise our answer.
// Tune kMosaicMinConf after more photos. Update kUnreliable when a class holds
// up on 10+ phone photos.
// ============================================================================

import 'dart:io';

import 'alternate_classifier.dart';
import 'tomato_disease_classifier.dart';

const double kMosaicMinConf = 0.70;

/// true  = our answer in the failed classes becomes "Not sure - confirm with an expert"
/// false = our answer is shown as it is (no "Not sure" rule)
const bool kNotSureForFailedClasses = true;
const String kNotSureLabel = 'Not sure - confirm with an expert';
const List<String> kUnreliable = ['bacterial', 'septoria', 'spider', 'target'];

class TomatoCombinedClassifier {
  final TomatoDiseaseClassifier _ours = TomatoDiseaseClassifier();
  final AlternateClassifier _mosaic = AlternateClassifier('tomato');

  bool get isLoaded => _ours.isLoaded && _mosaic.isLoaded;

  Future<void> loadModel() async {
    await Future.wait([_ours.loadModel(), _mosaic.loadModel()]);
  }

  Future<DiseasePrediction> classify(File imageFile) async {
    final results =
        await Future.wait([_ours.classify(imageFile), _mosaic.classify(imageFile)]);
    final ours = results[0];
    final other = results[1];

    if (other.label.toLowerCase().contains('mosaic') &&
        other.confidence >= kMosaicMinConf) {
      return DiseasePrediction(
        label: 'Tomato mosaic virus',
        confidence: other.confidence,
        topPredictions: [
          MapEntry('Tomato mosaic virus', other.confidence),
          ...ours.topPredictions
              .where((e) => !e.key.toLowerCase().contains('mosaic'))
              .take(2),
        ],
        rawTop: [
          MapEntry('Tomato_mosaic_virus', other.confidence),
          ...ours.rawTop.where((e) => e.key != 'Tomato_mosaic_virus').take(2),
        ],
      );
    }

    final l = ours.label.toLowerCase();
    if (kNotSureForFailedClasses && kUnreliable.any(l.contains)) {
      return DiseasePrediction(
        label: kNotSureLabel,
        confidence: ours.confidence,
        topPredictions: [MapEntry(kNotSureLabel, ours.confidence), ...ours.topPredictions],
        rawTop: ours.rawTop,
        isUnsure: true,
      );
    }
    return ours;
  }

  void dispose() {
    _ours.dispose();
    _mosaic.dispose();
  }
}
