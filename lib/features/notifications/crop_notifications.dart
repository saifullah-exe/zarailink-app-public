import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;
import 'dart:ui' show Color, DartPluginRegistrant;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../../core/services/storage_service.dart';
import '../crop/data/crop_repository.dart';
import '../crop/data/last_scan.dart';
import '../crop/engine/crop_engine.dart';
import '../crop/engine/crop_notify.dart';
import '../crop/models/crop_calendar.dart';
import '../crop/models/crop_models.dart';
import '../crop/models/crop_protection.dart';
import '../disease_detection/context/disease_rules.dart';
import '../disease_detection/context/weather_cache.dart';
import '../disease_detection/context/weather_features.dart';
import 'bilingual_text.dart';
import 'push_service.dart';

/// Module 3 alerts as phone notifications, worked out on the phone.
///
/// A WorkManager task runs every 3 hours, even when the app is closed. It
/// runs the same crop engine as the dashboard on the phone's saved data
/// (crops, field actions, weather for the saved place, dismissed alerts) and
/// shows the alerts picked by [pickNotifications]. It works offline and
/// before the backend exists.
///
/// Living alongside FCM (module3_crop_advisory_backend.md §6):
/// - the same alert id is never shown twice: every alert notified here, and
///   every Module 3 push that reaches the phone, goes into one ledger;
/// - a notification is posted with Android tag = alert id, the same tag the
///   backend puts on its push, so if both arrive Android replaces one with
///   the other instead of showing two;
/// - both use the `crop_alerts` channel and the same `data`, so a tap opens
///   the same screen ([PushService.open]).
class CropNotifications {
  CropNotifications._();
  static final instance = CropNotifications._();

  static const channelId = 'crop_alerts';
  static const _ledgerKey = 'm3_notified_alerts_v1';
  static const _taskName = 'zarailink.cropAlertCheck';
  static const _uniqueName = 'm3-crop-alert-check';
  static const checkEvery = Duration(hours: 3);

  /// Android notification id; the alert id is the tag (see class doc).
  static const _notificationId = 0;

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  AndroidFlutterLocalNotificationsPlugin? get _androidPlugin =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Once in main() (after [PushService.init]) and in the background task.
  /// Never throws: without the plugin (tests, desktop) there are simply no
  /// notifications.
  Future<void> init({bool background = false}) async {
    if (_ready) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_crop'),
          // Permission is asked later, not on the first screen.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (r) => _openPayload(r.payload),
      );
      _ready = true;
      if (background) return;
      // Opened from one of these notifications while the app was closed:
      // open it once the dashboard shows (same path as an FCM tap).
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        final data = _decode(launch!.notificationResponse?.payload);
        if (data != null) PushService.instance.queueTap(data);
      }
      if (_android) await Workmanager().initialize(cropAlertsDispatcher);
    } catch (e) {
      dev.log('Local notifications unavailable: $e', name: 'CropNotifications');
    }
  }

  /// Farmer signed in: check every [checkEvery] from now on, and make sure
  /// notifications are allowed.
  Future<void> start() async {
    if (!_ready || !_android) return;
    try {
      await Workmanager().registerPeriodicTask(
        _uniqueName,
        _taskName,
        frequency: checkEvery,
        // Keeps the schedule if already registered (each app start calls this).
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      );
      // With Firebase, PushService.register() asks for the same permission;
      // asking twice at once would only show one dialog anyway.
      if (!PushService.instance.isReady && (await _androidPlugin?.areNotificationsEnabled()) == false) {
        await _androidPlugin?.requestNotificationsPermission();
      }
    } catch (e) {
      dev.log('Could not schedule crop checks: $e', name: 'CropNotifications');
    }
  }

  /// Logout: no more checks or notifications for this account on this phone.
  Future<void> stop() async {
    try {
      if (_android) await Workmanager().cancelByUniqueName(_uniqueName);
      if (_ready) await _plugin.cancelAll();
      await (await SharedPreferences.getInstance()).remove(_ledgerKey);
    } catch (_) {
      // Logging out must not fail because of this.
    }
  }

  /// Removes a shown notification (the farmer dismissed the alert in the app,
  /// or logged the irrigation it reminded about).
  Future<void> cancelAlert(String alertId) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: _notificationId, tag: alertId);
    } catch (_) {}
  }

  // ── the check ─────────────────────────────────────────────────────────────

  /// Works out the current alerts and notifies the new ones. Returns how
  /// many were shown.
  Future<int> check({DateTime? now}) async {
    final at = now ?? DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    // Another isolate (the app, an FCM handler) may have written since.
    await prefs.reload();
    if ((await StorageService.instance.getAccessToken() ?? '').isEmpty) return 0; // signed out

    final cal = await CropCalendar.load();
    final repo = CropRepository.instance;
    final crops = await repo.localCrops();
    final actions = await repo.localActions();
    final dismissed = {for (final d in await repo.dismissedLog()) d.alertId};
    final server = await repo.cachedServerAlerts();

    final saved = await WeatherCache.instance.refreshSaved();
    final data = saved != null && saved.ageHours() <= kMaxUsableHours ? saved : null;
    final wx = data == null
        ? null
        : outlookFrom(data, windowHours: cal.alerts.windowHours, heavyRainMm: cal.alerts.rain24hMm.amber);
    DiseaseRules? rules;
    try {
      rules = await DiseaseRules.load();
    } catch (_) {}
    final features = data == null ? null : WeatherFeatures.compute(data);
    final scans = await LastScanStore.all();
    final history = await ScanHistory.all();
    ProtectionBook? book;
    try {
      book = await ProtectionBook.load();
    } catch (_) {}
    final soils = await SoilStatusStore.all();

    final dashboards = <CropDashboard>[
      for (final c in crops.where((c) => c.isActive))
        buildDashboard(
          crop: c,
          calendar: cal,
          actions: [
            ...actions,
            ?scanAsAction(c, scans.where((s) => s.crop.toLowerCase() == c.cropType.toLowerCase()).firstOrNull),
          ],
          now: at,
          weather: wx,
          pestRisks: rules == null || features == null || cal.specFor(c.cropType) == null
              ? const []
              : rules.riskWatch(cal.specFor(c.cropType)!.key, features),
          serverAlerts: server,
          dismissed: dismissed,
          protection: book,
          problems: problemEventsFromScans(c, history),
          soil: c.farmPlotId == null ? null : soils[c.farmPlotId],
        ),
    ];
    final area = [
      if (wx != null) ...weatherAlerts(wx, cal.alerts),
      for (final a in server)
        if (a.cropId == null) a,
    ].where((a) => !dismissed.contains(a.id)).toList();

    final ledger = pruneLedger(_readLedger(prefs), at);
    final pick = pickNotifications(
      notificationCandidates(dashboards, area, at),
      ledger: ledger,
      dismissed: dismissed,
      now: at,
    );
    for (final a in pick) {
      await _show(a);
      ledger[a.id] = Notified(at, a.severity);
    }
    await _writeLedger(prefs, ledger);
    return pick.length;
  }

  /// English first, then Urdu ([bilingualNotification]), the same as FCM pushes.
  Future<void> _show(CropAlert a) async {
    String body(String lang) => [a.messageOf(lang), ?a.actionOf(lang)].where((s) => s.isNotEmpty).join('\n');
    final text = bilingualNotification(
      titleEn: a.titleOf('en'),
      titleUr: a.titleOf('ur'),
      bodyEn: body('en'),
      bodyUr: body('ur'),
    );
    final title = text.title;
    await _plugin.show(
      id: _notificationId,
      title: title,
      body: text.body,
      payload: jsonEncode(pushDataFor(a)),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          'Crop alerts · فصل کی اطلاعات',
          channelDescription:
              'Weather, pest, irrigation and crop stage alerts for your crops · آپ کی فصلوں کے لیے موسم، کیڑوں، پانی اور فصل کے مرحلے کی اطلاعات',
          importance: Importance.high,
          priority: a.severity == AlertSeverity.red ? Priority.max : Priority.high,
          tag: a.id,
          groupKey: 'm3_crop_alerts',
          color: switch (a.severity) {
            AlertSeverity.red => const Color(0xFFC62828),
            AlertSeverity.amber => const Color(0xFFE09B00),
            AlertSeverity.green => const Color(0xFF2E7D32),
          },
          category: AndroidNotificationCategory.reminder,
          styleInformation: BigTextStyleInformation(text.body, contentTitle: title),
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }

  // ── ledger (shared with FCM) ──────────────────────────────────────────────

  static Map<String, Notified> _readLedger(SharedPreferences prefs) {
    try {
      final raw = prefs.getString(_ledgerKey);
      if (raw == null) return {};
      return {
        for (final e in (jsonDecode(raw) as Map).entries)
          '${e.key}': Notified.fromJson(Map<String, dynamic>.from(e.value as Map)),
      };
    } catch (_) {
      return {};
    }
  }

  static Future<void> _writeLedger(SharedPreferences prefs, Map<String, Notified> ledger) =>
      prefs.setString(_ledgerKey, jsonEncode({for (final e in ledger.entries) e.key: e.value.toJson()}));

  /// A Module 3 FCM push reached the phone (shown by Android or by the app):
  /// remember its alert so the on-device check does not show it again.
  static Future<void> markPushed(Map<String, dynamic> data) async {
    final id = data['alert_id'] as String?;
    if (id == null || id.isEmpty || !cropAdvisoryPushTypes.contains(data['type'])) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final ledger = _readLedger(prefs);
      if (ledger.containsKey(id)) return;
      ledger[id] = Notified(DateTime.now(), severityFrom(data['severity'] as String?));
      await _writeLedger(prefs, ledger);
    } catch (_) {}
  }

  static Map<String, dynamic>? _decode(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(payload) as Map);
    } catch (_) {
      return null;
    }
  }

  void _openPayload(String? payload) {
    final data = _decode(payload);
    if (data != null) PushService.instance.open(data);
  }
}

/// WorkManager entry point: runs [CropNotifications.check] in the background.
@pragma('vm:entry-point')
void cropAlertsDispatcher() {
  Workmanager().executeTask((task, _) async {
    WidgetsFlutterBinding.ensureInitialized(); // assets (crop calendar, rules)
    DartPluginRegistrant.ensureInitialized();
    try {
      await CropNotifications.instance.init(background: true);
      final n = await CropNotifications.instance.check();
      dev.log('Crop alert check: $n shown', name: 'CropNotifications');
    } catch (e) {
      dev.log('Crop alert check failed: $e', name: 'CropNotifications');
    }
    // Always "success": a failed check just waits for the next period.
    return true;
  });
}
