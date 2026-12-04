import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../models/soil_models.dart';
import '../services/soil_service.dart';

final soilApiProvider = Provider<SoilApi>((_) => const HttpSoilApi());
final soilReaderProvider = Provider<SoilReportReader>((_) => const MlKitReportReader());

/// The `lang` soil calls send. Watching the locale makes the texts reload
/// when the farmer switches language.
final soilLangProvider = Provider<String>((ref) {
  ref.watch(localeProvider);
  return apiLang();
});

/// FR2.8: what the area around a plot is usually like (before any lab test).
final areaEstimateProvider = FutureProvider.autoDispose.family<AreaEstimate, String>((ref, plotId) {
  return ref.watch(soilApiProvider).areaEstimate(plotId: plotId, lang: ref.watch(soilLangProvider));
});

/// The nearest government and private soil labs to a plot.
final soilLabsProvider = FutureProvider.autoDispose.family<List<SoilLab>, String>((ref, plotId) {
  return ref.watch(soilApiProvider).labs(plotId: plotId);
});

/// Saved analyses of a plot, newest first (FR2.6).
final soilHistoryProvider = FutureProvider.autoDispose.family<List<SoilAnalysisSummary>, String>((ref, plotId) {
  return ref.watch(soilApiProvider).history(plotId: plotId, lang: ref.watch(soilLangProvider));
});

/// One saved analysis, texts in the current language (FR2.7).
final soilAnalysisProvider = FutureProvider.autoDispose.family<SoilAnalysis, String>((ref, id) {
  return ref.watch(soilApiProvider).analysis(id, lang: ref.watch(soilLangProvider));
});

/// After 3 unreadable scans in one session the app switches to typing the
/// values in (SDS event table).
const kMaxUnreadableScans = 3;

/// Unreadable scans so far in this scan session.
final unreadableScansProvider = StateProvider.autoDispose<int>((_) => 0);

/// Did this scan give anything worth confirming? Not a soil report, or no
/// number read, counts as unreadable.
bool scanUnreadable(ParsedReport r) => !r.isSoilReport || r.readCount == 0;

/// The values to start the confirm screen with: read numbers, units for EC,
/// and the field names to highlight.
class ScanPrefill {
  final Map<String, double> values;
  final String? ecUnit;
  final Set<String> lowConfidence;
  final Set<String> unreadable;
  final String? labName;
  final String? sampleDate;

  const ScanPrefill({
    this.values = const {},
    this.ecUnit,
    this.lowConfidence = const {},
    this.unreadable = const {},
    this.labName,
    this.sampleDate,
  });

  factory ScanPrefill.fromReport(ParsedReport r) {
    final values = <String, double>{};
    String? ecUnit;
    for (final e in r.fields.entries) {
      final v = e.value.value;
      // FR2.2: below 0.60 the server sends no value; never guess one.
      if (v == null || r.unreadable.contains(e.key)) continue;
      values[e.key] = v;
      if (e.key == 'ec' && ecUnits.contains(e.value.unit)) ecUnit = e.value.unit;
    }
    return ScanPrefill(
      values: values,
      ecUnit: ecUnit,
      lowConfidence: r.lowConfidence,
      unreadable: r.unreadable,
      labName: r.labName,
      sampleDate: r.sampleDate,
    );
  }
}
