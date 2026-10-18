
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
    return combine(results[0], results[1]);
  }

  /// The two-model rule, kept free of TFLite so it can be unit tested.
  static DiseasePrediction combine(DiseasePrediction ours, DiseasePrediction other) {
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
