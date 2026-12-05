import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/models/farm_plot.dart';
import '../../../core/services/api_service.dart';
import '../../auth/repositories/user_repository.dart';
import '../../disease_detection/context/disease_rules.dart';
import '../../disease_detection/context/weather_cache.dart';
import '../../disease_detection/context/weather_data.dart';
import '../../disease_detection/context/weather_features.dart';
import '../data/crop_repository.dart';
import '../data/last_scan.dart';
import '../../notifications/crop_notifications.dart';
import '../engine/crop_engine.dart';
import '../engine/crop_notify.dart' show reminderIdsFor, reminderKindOfAction;
import '../engine/crop_protection.dart';
import '../models/crop_calendar.dart';
import '../models/crop_models.dart';
import '../models/crop_protection.dart';
import '../../../core/l10n/app_strings.dart' show apiLang;
import '../../soil_analysis/providers/soil_providers.dart' show soilApiProvider;

final cropRepositoryProvider = Provider<CropRepository>((_) => CropRepository.instance);

final cropCalendarProvider = FutureProvider<CropCalendar>((_) => CropCalendar.load());

/// Diseases and pests of every crop and how to treat them.
final protectionBookProvider = FutureProvider<ProtectionBook>((_) => ProtectionBook.load());

/// What is known about the soil of a crop's field: the plot's latest soil
/// analysis (Module 2) and its fixes, kept on the phone for offline use.
/// Null when the crop is on no saved plot.
final cropSoilProvider = FutureProvider.family<SoilStatus?, String>((ref, cropId) async {
  final crops = await ref.watch(cropsProvider.future);
  final plotId = crops.where((c) => c.id == cropId).firstOrNull?.farmPlotId;
  if (plotId == null) return null;
  final cached = await SoilStatusStore.forPlot(plotId);
  try {
    final plots = await UserRepository.instance.farmPlots().timeout(const Duration(seconds: 8));
    final latest = plots.where((p) => p.id == plotId).firstOrNull?.latestSoil;
    if (latest == null || latest.analysisId.isEmpty) return cached ?? const SoilStatus();
    if (cached?.analysisId == latest.analysisId) return cached;
    final a = await ref.read(soilApiProvider).analysis(latest.analysisId, lang: apiLang());
    final status = SoilStatus(
      lastTestAt: DateTime.tryParse(a.sampleDate ?? '') ?? DateTime.tryParse(a.createdAt) ?? DateTime.tryParse(latest.createdAt),
      analysisId: a.id,
      overall: a.result.overall,
      fixes: [
        for (final adv in a.result.advice)
          for (final p in adv.products)
            if (p.name.isNotEmpty)
              SoilFix(name: p.name, bagsPerAcre: p.bagsPerAcre, kgPerAcre: p.kgPerAcre, timing: p.timing),
      ],
    );
    await SoilStatusStore.save(plotId, status);
    return status;
  } catch (_) {
    return cached ?? const SoilStatus();
  }
});

/// The farmer's crops (active first, newest first).
class CropsNotifier extends AsyncNotifier<List<Crop>> {
  CropRepository get _repo => ref.read(cropRepositoryProvider);

  static List<Crop> _sorted(List<Crop> l) => [...l]
    ..sort((a, b) {
      if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
      return b.sowingDate.compareTo(a.sowingDate);
    });

  @override
  Future<List<Crop>> build() async {
    // Only farmers get here (home card, crop hub): keep the background
    // crop alert check scheduled and notifications allowed.
    CropNotifications.instance.start().ignore();
    // Phone copy first so the screen never waits on the network.
    final local = await _repo.localCrops();
    if (local.isNotEmpty) {
      Future(() async {
        final fresh = await _repo.crops();
        state = AsyncData(_sorted(fresh));
      }).ignore();
      return _sorted(local);
    }
    return _sorted(await _repo.crops());
  }

  Future<Crop> add({
    required String cropType,
    required DateTime sowingDate,
    String? variety,
    FarmPlot? plot,
    double? areaAcres,
    String? notes,
  }) async {
    final cal = await ref.read(cropCalendarProvider.future);
    final spec = cal.specFor(cropType);
    final now = DateTime.now();
    final stage = spec == null ? null : stageOf(spec, sowingDate, now);
    final crop = Crop(
      id: newUuid(),
      cropType: spec?.appCrop ?? cropType,
      sowingDate: day(sowingDate),
      variety: variety?.trim().isEmpty ?? true ? null : variety!.trim(),
      farmPlotId: plot?.id,
      plotName: plot?.plotName,
      areaAcres: areaAcres ?? plot?.areaAcres,
      notes: notes?.trim().isEmpty ?? true ? null : notes!.trim(),
      expectedHarvestDate: spec == null ? null : day(sowingDate).add(Duration(days: spec.durationMin)),
      growthStage: stage?.stage?.code ?? 'sowing',
      createdAt: now,
      updatedAt: now,
    );
    final saved = await _repo.saveCrop(crop);
    state = AsyncData(_sorted([...state.valueOrNull ?? const [], saved]));
    return saved;
  }

  Future<void> save(Crop crop) async {
    final saved = await _repo.saveCrop(crop);
    state = AsyncData(_sorted([for (final c in state.valueOrNull ?? const <Crop>[]) c.id == crop.id ? saved : c]));
  }

  Future<void> markHarvested(Crop crop, DateTime on) =>
      save(crop.copyWith(status: 'harvested', actualHarvestDate: day(on), growthStage: 'harvest'));

  Future<void> markFailed(Crop crop) => save(crop.copyWith(status: 'failed', healthStatus: 'critical'));

  Future<void> remove(String id) async {
    await _repo.deleteCrop(id);
    state = AsyncData([
      for (final c in state.valueOrNull ?? const <Crop>[])
        if (c.id != id) c,
    ]);
    ref.invalidate(cropActionsProvider);
  }

  Future<void> refresh() async {
    state = AsyncData(_sorted(await _repo.crops()));
  }
}

final cropsProvider = AsyncNotifierProvider<CropsNotifier, List<Crop>>(CropsNotifier.new);

class CropActionsNotifier extends AsyncNotifier<List<CropAction>> {
  CropRepository get _repo => ref.read(cropRepositoryProvider);

  @override
  Future<List<CropAction>> build() => _repo.actions();

  Future<void> log({
    required String cropId,
    required String type,
    String? stepId,
    DateTime? scheduledFor,
    String? notes,
    String? disease,
    String? outcome,
    DateTime? at,
  }) async {
    final a = await _repo.logAction(
      CropAction(
        id: newUuid(),
        cropId: cropId,
        type: type,
        stepId: stepId,
        scheduledFor: scheduledFor,
        completedAt: at ?? DateTime.now(),
        notes: notes,
        disease: disease,
        outcome: outcome,
        pendingSync: true,
      ),
    );
    final before = state.valueOrNull ?? const <CropAction>[];
    state = AsyncData([...before, a]);
    // The reminders for this step are no longer needed in the tray (also
    // after a move: the old date's reminders are stale).
    final kind = reminderKindOfAction(type == 'note' && isReschedule(a) ? _typeOfStep(before, stepId) : type, stepId);
    if (kind != null && stepId != null) {
      final moves = [
        for (final m in before)
          if (isReschedule(m) && m.stepId == stepId && m.scheduledFor != null) m.scheduledFor!,
      ];
      for (final id in reminderIdsFor(kind, stepId, cropId, moves: moves)) {
        CropNotifications.instance.cancelAlert(id).ignore();
      }
    }
  }

  Future<void> undo(String actionId) async {
    await _repo.undoAction(actionId);
    state = AsyncData([
      for (final a in state.valueOrNull ?? const <CropAction>[])
        if (a.id != actionId) a,
    ]);
  }
}

/// The action type that completes [stepId], from its id.
String _typeOfStep(List<CropAction> _, String? stepId) {
  final s = stepId ?? '';
  if (s.startsWith('irr_')) return 'irrigation';
  if (s.startsWith('spray_')) return 'pesticide';
  if (s.startsWith('care_')) return 'treatment';
  if (s.startsWith('check_')) return 'disease_check';
  return 'fertilizer';
}

final cropActionsProvider = AsyncNotifierProvider<CropActionsNotifier, List<CropAction>>(CropActionsNotifier.new);

/// Saved hourly weather (refreshed quietly when stale; never asks for
/// location permission here, the home card does that).
final advisoryWeatherDataProvider = FutureProvider<WeatherData?>((ref) async {
  final cache = WeatherCache.instance;
  var data = await cache.load();
  if (data == null || data.ageHours() >= kFreshHours) {
    data = (await cache.refresh()).data ?? data;
  }
  return data;
});

final weatherOutlookProvider = FutureProvider<WeatherOutlook?>((ref) async {
  final data = await ref.watch(advisoryWeatherDataProvider.future);
  if (data == null) return null;
  final cal = await ref.watch(cropCalendarProvider.future);
  return outlookFrom(data, windowHours: cal.alerts.windowHours, heavyRainMm: cal.alerts.rain24hMm.amber);
});

/// Diseases / pests of [cropKey] that last week's weather favours.
final pestRisksProvider = FutureProvider.family<List<RuleEntry>, String>((ref, cropKey) async {
  final data = await ref.watch(advisoryWeatherDataProvider.future);
  if (data == null) return const [];
  try {
    final rules = await DiseaseRules.load();
    return rules.riskWatch(cropKey, WeatherFeatures.compute(data));
  } catch (_) {
    return const [];
  }
});

final serverAlertsProvider = FutureProvider<List<CropAlert>>((ref) => ref.read(cropRepositoryProvider).serverAlerts());

class DismissedNotifier extends AsyncNotifier<List<DismissedAlert>> {
  @override
  Future<List<DismissedAlert>> build() => ref.read(cropRepositoryProvider).dismissedLog();

  Future<void> dismiss(CropAlert a, String lang) async {
    await ref.read(cropRepositoryProvider).dismissAlert(a, lang);
    CropNotifications.instance.cancelAlert(a.id).ignore();
    state = AsyncData(await ref.read(cropRepositoryProvider).dismissedLog());
  }
}

final dismissedAlertsProvider = AsyncNotifierProvider<DismissedNotifier, List<DismissedAlert>>(DismissedNotifier.new);

/// Everything the Crop Lifecycle Dashboard shows for one crop (FR3.4).
/// Re-computes when crops, actions, weather or alerts change.
/// Bumped by [LastScanStore.save]: a new leaf scan rebuilds the crop screens.
final scanRevisionProvider = Provider<int>((ref) {
  void bump() => ref.invalidateSelf();
  LastScanStore.revision.addListener(bump);
  ref.onDispose(() => LastScanStore.revision.removeListener(bump));
  return LastScanStore.revision.value;
});

final cropDashboardProvider = FutureProvider.family<CropDashboard?, String>((ref, cropId) async {
  ref.watch(scanRevisionProvider);
  final crops = await ref.watch(cropsProvider.future);
  final crop = crops.where((c) => c.id == cropId).firstOrNull;
  if (crop == null) return null;
  final cal = await ref.watch(cropCalendarProvider.future);
  final actions = await ref.watch(cropActionsProvider.future);
  final weather = await ref.watch(weatherOutlookProvider.future).catchError((_) => null);
  final spec = cal.specFor(crop.cropType);
  final risks = spec == null ? const <RuleEntry>[] : await ref.watch(pestRisksProvider(spec.key).future);
  final server = await ref.watch(serverAlertsProvider.future).catchError((_) => const <CropAlert>[]);
  final dismissed = {for (final d in await ref.watch(dismissedAlertsProvider.future)) d.alertId};
  // The latest scan of this crop (since sowing) counts as a disease check;
  // every scan since sowing can start or check a treatment course.
  final scanAction = scanAsAction(crop, await LastScanStore.forCrop(crop.cropType));
  final scans = await ScanHistory.forCrop(crop.cropType);
  final book = await ref.watch(protectionBookProvider.future).catchError((_) => const ProtectionBook());
  final soil = await ref.watch(cropSoilProvider(cropId).future).catchError((_) => null);
  final dash = buildDashboard(
    crop: crop,
    calendar: cal,
    actions: [...actions, ?scanAction],
    now: DateTime.now(),
    weather: weather,
    pestRisks: risks,
    serverAlerts: server,
    dismissed: dismissed,
    protection: book,
    problems: problemEventsFromScans(crop, scans),
    soil: soil,
  );
  // Keep the stored stage / health in step with the calendar (the backend's
  // daily job does the same; whichever runs first wins, both agree).
  final code = dash.stage?.stage?.code;
  if (crop.isActive && ((code != null && code != crop.growthStage) || dash.health != crop.healthStatus)) {
    Future(
      () => ref.read(cropsProvider.notifier).save(crop.copyWith(growthStage: code, healthStatus: dash.health)),
    ).ignore();
  }
  return dash;
});

/// Dashboards of all active crops, for the hub, the home card and ZaraiDost.
final activeDashboardsProvider = FutureProvider<List<CropDashboard>>((ref) async {
  final crops = await ref.watch(cropsProvider.future);
  return [for (final c in crops.where((c) => c.isActive)) ?await ref.watch(cropDashboardProvider(c.id).future)];
});

/// Alerts that are not tied to one crop (weather for the farmer's area),
/// shown on the hub and the home card even before any crop is added.
final areaAlertsProvider = FutureProvider<List<CropAlert>>((ref) async {
  final cal = await ref.watch(cropCalendarProvider.future);
  final wx = await ref.watch(weatherOutlookProvider.future).catchError((_) => null);
  final dismissed = {for (final d in await ref.watch(dismissedAlertsProvider.future)) d.alertId};
  final server = await ref.watch(serverAlertsProvider.future).catchError((_) => const <CropAlert>[]);
  return sortAlerts(
    [
      if (wx != null) ...weatherAlerts(wx, cal.alerts),
      for (final a in server)
        if (a.cropId == null) a,
    ].where((a) => !dismissed.contains(a.id)),
  );
});

/// Province / district from the profile (GET /users/me), remembered on the
/// phone; Punjab when unknown (the SDS target region).
class FarmerArea {
  final String province;
  final String? district;
  const FarmerArea(this.province, this.district);
}

final farmerAreaProvider = FutureProvider<FarmerArea>((ref) async {
  const key = 'm3_farmer_area';
  final prefs = await SharedPreferences.getInstance();
  String norm(String? p) {
    final s = (p ?? '').toLowerCase();
    if (s.contains('sindh')) return 'Sindh';
    if (s.contains('khyber') || s.contains('kpk') || s.contains('kp')) return 'KPK';
    if (s.contains('baloch')) return 'Balochistan';
    return 'Punjab';
  }

  try {
    final me = await ApiClient.instance.get('/api/v1/users/me').timeout(const Duration(seconds: 8));
    final data = (me is Map && me['data'] is Map ? me['data'] : me) as Map;
    final area = FarmerArea(norm(data['province'] as String?), data['district'] as String?);
    await prefs.setString(key, '${area.province}|${area.district ?? ''}');
    return area;
  } catch (_) {
    final saved = prefs.getString(key);
    if (saved == null) return const FarmerArea('Punjab', null);
    final p = saved.split('|');
    return FarmerArea(p.first, p.length > 1 && p[1].isNotEmpty ? p[1] : null);
  }
});

/// The farmer's registered plots, for linking a crop to a plot.
final farmPlotsProvider = FutureProvider.autoDispose<List<FarmPlot>>((ref) async {
  try {
    return await UserRepository.instance.farmPlots().timeout(const Duration(seconds: 8));
  } catch (_) {
    return const [];
  }
});
