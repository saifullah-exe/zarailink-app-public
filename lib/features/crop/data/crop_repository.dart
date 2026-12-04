import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/api_service.dart';
import '../models/crop_models.dart';

/// `POST /crops` refused the crop: its plot already has another active crop
/// (one sown crop per plot, api reference §19.3). The old crop must be
/// marked harvested (or failed) first.
class PlotHasActiveCrop implements Exception {
  final String? plotId;
  const PlotHasActiveCrop([this.plotId]);

  static bool matches(Object e) =>
      e is ApiException && e.statusCode == 409 && e.message.contains('plot_has_active_crop');

  @override
  String toString() => 'PlotHasActiveCrop($plotId)';
}

/// Crops, field actions and the alert log: saved on the phone first, then
/// synced with the backend (`/api/v1/crops`, `/api/v1/alerts`; contract in
/// lib/frontend/module3_crop_advisory_backend.md).
///
/// Offline, or before the backend has these routes, everything still works
/// from the phone; unsynced records are retried on the next load and are
/// never dropped (SDS Table 2.2 "Auto-Sync").
class CropRepository {
  CropRepository({ApiClient? api, Future<SharedPreferences> Function()? prefs})
    : _api = api ?? ApiClient.instance,
      _prefs = prefs ?? SharedPreferences.getInstance;

  static final CropRepository instance = CropRepository();

  final ApiClient _api;
  final Future<SharedPreferences> Function() _prefs;

  static const _cropsKey = 'm3_crops_v1';
  static const _actionsKey = 'm3_crop_actions_v1';
  static const _dismissedKey = 'm3_dismissed_alerts_v1';
  static const _serverAlertsKey = 'm3_server_alerts_v1';
  static const _base = '/api/v1/crops';
  static const _timeout = Duration(seconds: 10);

  /// Set when the list route answered 404/405/501: the Module 3 routes are
  /// not deployed yet, so stop calling them this session.
  bool _noBackend = false;
  bool _noAlerts = false;

  // ── local store ──────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> _read(String key) async {
    try {
      final raw = (await _prefs()).getString(key);
      if (raw == null) return [];
      return [for (final e in jsonDecode(raw) as List) Map<String, dynamic>.from(e as Map)];
    } catch (_) {
      return []; // corrupt entry: start clean rather than crash the tab
    }
  }

  Future<void> _write(String key, List<Map<String, dynamic>> rows) async =>
      (await _prefs()).setString(key, jsonEncode(rows));

  Future<List<Crop>> localCrops() async => [for (final j in await _read(_cropsKey)) Crop.fromJson(j)];
  Future<List<CropAction>> localActions() async => [for (final j in await _read(_actionsKey)) CropAction.fromJson(j)];

  Future<void> _saveCrops(List<Crop> crops) => _write(_cropsKey, [for (final c in crops) c.toJson()]);
  Future<void> _saveActions(List<CropAction> a) => _write(_actionsKey, [for (final x in a) x.toJson()]);

  bool _isMissingRoute(Object e) =>
      e is ApiException && (e.statusCode == 404 || e.statusCode == 405 || e.statusCode == 501);

  /// [probe]: a list route; its 404 means "not deployed" (a 404 on one
  /// record does not).
  Future<T?> _remote<T>(Future<T> Function() call, {bool probe = false}) async {
    if (_noBackend) return null;
    try {
      return await call().timeout(_timeout);
    } catch (e) {
      if (probe && _isMissingRoute(e)) _noBackend = true;
      dev.log('[CropRepository] remote call failed: $e', name: 'CropRepository');
      return null;
    }
  }

  static List _list(dynamic json) {
    if (json is List) return json;
    if (json is Map && json['data'] is List) return json['data'] as List;
    if (json is Map && json['items'] is List) return json['items'] as List;
    return const [];
  }

  // ── crops ────────────────────────────────────────────────────────────────

  /// Phone copy merged with the server's, after pushing anything unsynced.
  Future<List<Crop>> crops() async {
    var local = await localCrops();
    await _syncPending(local, await localActions());
    local = await localCrops();
    final remote = await _remote(() => _api.get(_base), probe: true);
    if (remote == null) return local;
    final server = [
      for (final j in _list(remote))
        if (j is Map) Crop.fromJson(Map<String, dynamic>.from(j)),
    ];
    final pending = {
      for (final c in local)
        if (c.pendingSync) c.id: c,
    };
    final merged = [for (final c in server) pending.remove(c.id) ?? c, ...pending.values];
    await _saveCrops(merged);
    return merged;
  }

  Future<Crop> saveCrop(Crop crop) async {
    final list = await localCrops();
    final draft = crop.copyWith(pendingSync: true);
    final i = list.indexWhere((c) => c.id == crop.id);
    final before = i >= 0 ? list[i] : null;
    if (i >= 0) {
      list[i] = draft;
    } else {
      list.add(draft);
    }
    await _saveCrops(list);
    try {
      final ok = await _pushCrop(draft);
      return ok ? draft.copyWith(pendingSync: false) : draft;
    } on PlotHasActiveCrop {
      // Put the phone copy back as it was, so the refused crop is not kept.
      await _saveCrops([
        for (final c in await localCrops())
          if (c.id != crop.id) c else ?before,
      ]);
      rethrow;
    }
  }

  /// POST is an upsert keyed by the phone-made id, so a crop created offline
  /// and edited twice before syncing still ends up as one server row.
  /// Throws [PlotHasActiveCrop] when the server refuses a second active
  /// crop on the plot; any other failure returns false (retried later).
  Future<bool> _pushCrop(Crop c) async {
    if (_noBackend) return false;
    try {
      await _api.post(_base, c.toApi()).timeout(_timeout);
    } catch (e) {
      if (PlotHasActiveCrop.matches(e)) throw PlotHasActiveCrop(c.farmPlotId);
      dev.log('[CropRepository] remote call failed: $e', name: 'CropRepository');
      return false;
    }
    await _markCrop(c.id);
    return true;
  }

  Future<void> _markCrop(String id) async {
    final list = await localCrops();
    await _saveCrops([for (final c in list) c.id == id ? c.copyWith(pendingSync: false) : c]);
  }

  Future<void> deleteCrop(String id) async {
    await _saveCrops([
      for (final c in await localCrops())
        if (c.id != id) c,
    ]);
    await _saveActions([
      for (final a in await localActions())
        if (a.cropId != id) a,
    ]);
    await _remote(() => _api.delete('$_base/$id'));
  }

  // ── actions ──────────────────────────────────────────────────────────────

  Future<List<CropAction>> actions() async {
    final local = await localActions();
    // ponytail: actions are pulled per crop only when the backend has them;
    // the phone copy is the source until GET /crops/{id}/actions exists.
    return local;
  }

  Future<CropAction> logAction(CropAction a) async {
    final list = [...await localActions(), a];
    await _saveActions(list);
    final res = await _remote(() => _api.post('$_base/${a.cropId}/actions', a.toApi()));
    if (res == null) return a;
    await _saveActions([for (final x in await localActions()) x.id == a.id ? x.synced() : x]);
    return a.synced();
  }

  Future<void> undoAction(String actionId) async {
    final list = await localActions();
    final a = list.where((x) => x.id == actionId).firstOrNull;
    await _saveActions([
      for (final x in list)
        if (x.id != actionId) x,
    ]);
    if (a != null) await _remote(() => _api.delete('$_base/${a.cropId}/actions/$actionId'));
  }

  Future<void> _syncPending(List<Crop> crops, List<CropAction> actions) async {
    if (_noBackend) return;
    for (final c in crops.where((c) => c.pendingSync)) {
      try {
        if (!await _pushCrop(c)) return; // offline: try next time
      } on PlotHasActiveCrop {
        // Made offline on a plot that has an active crop on the server: it
        // stays on the phone until the farmer harvests the other one.
        continue;
      }
    }
    for (final a in actions.where((a) => a.pendingSync)) {
      final res = await _remote(() => _api.post('$_base/${a.cropId}/actions', a.toApi()));
      if (res == null) return;
      await _saveActions([for (final x in await localActions()) x.id == a.id ? x.synced() : x]);
    }
  }

  // ── alerts ───────────────────────────────────────────────────────────────

  /// Alerts made by the backend jobs (weather poller, pest risk, staleness).
  /// The last good list is kept for offline use.
  Future<List<CropAlert>> serverAlerts() async {
    final res = _noAlerts
        ? null
        : await _remote(
            () => _api.get('/api/v1/alerts?active=true').catchError((Object e) {
              if (_isMissingRoute(e)) _noAlerts = true;
              throw e;
            }),
          );
    if (res == null) return [for (final j in await _read(_serverAlertsKey)) CropAlert.fromJson(j)];
    final list = [
      for (final j in _list(res))
        if (j is Map) CropAlert.fromJson(Map<String, dynamic>.from(j)),
    ];
    await _write(_serverAlertsKey, [for (final a in list) a.toJson()]);
    return list;
  }

  /// The last server alerts saved on the phone, without calling the backend
  /// (the background notification check runs without a session).
  Future<List<CropAlert>> cachedServerAlerts() async => [
    for (final j in await _read(_serverAlertsKey)) CropAlert.fromJson(j),
  ];

  Future<List<DismissedAlert>> dismissedLog() async => [
    for (final j in await _read(_dismissedKey)) DismissedAlert.fromJson(j),
  ];

  /// FR3.5: dismissed alerts go to the notification log (kept 90 days).
  Future<void> dismissAlert(CropAlert a, String lang) async {
    final cutoff = DateTime.now().subtract(const Duration(days: 90));
    final log = [
      for (final d in await dismissedLog())
        if (d.dismissedAt.isAfter(cutoff) && d.alertId != a.id) d,
      DismissedAlert(a.id, DateTime.now(), a.titleOf(lang), a.severity.name),
    ];
    await _write(_dismissedKey, [for (final d in log) d.toJson()]);
    if (a.source == 'server') {
      unawaited(_remote(() => _api.post('/api/v1/alerts/${a.id}/dismiss', {})));
    } else {
      unawaited(
        _remote(
          () => _api.post('/api/v1/alerts/log', {
            'alert_id': a.id,
            'crop_id': a.cropId,
            'alert_type': a.type,
            'severity': a.severity.name,
            'title': a.title,
            'dismissed_at': DateTime.now().toIso8601String(),
          }),
        ),
      );
    }
  }
}
