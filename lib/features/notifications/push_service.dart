// getToken / onTokenRefresh / deleteToken: see PushService.register.
// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:developer' as dev;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../../core/services/api_service.dart';
import '../../firebase_options.dart';
import '../marketplace/screens/DealScreen.dart';
import '../marketplace/screens/MarketPlacePage.dart';
import '../marketplace/screens/NegotiationThreadScreen.dart';
import '../marketplace/screens/agent_log_screen.dart';
import '../reels/screens/my_reels_screen.dart';
import '../support/screens/support_screen.dart';
import '../crop/screens/crop_dashboard_screen.dart';
import '../crop/screens/crop_hub_screen.dart';
import 'agent_push.dart';
import 'crop_notifications.dart';

/// Lets push taps open screens and show banners from outside the widget tree.
final appNavigatorKey = GlobalKey<NavigatorState>();
final appMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Push notifications (FCM, Firebase project zarailink-be-1).
///
/// The backend sends a push for every event in docs/backend/01-api-reference-full.md §12;
/// each carries `notification.title/body` and `data` = the notification's ids
/// plus `type`. The app's part (§2.8): hand the device token to the backend
/// after login and on every refresh (`PATCH /users/me {fcm_token}`), clear it
/// on logout (`""`), and open the right screen when a push is tapped.
/// Push types sent by the Module 3 jobs; all open the crop dashboard. The
/// on-device crop alert notifications use the same types and data
/// (crop_notifications.dart), so both open the same screen.
const cropAdvisoryPushTypes = {
  'weather_alert',
  'pest_alert',
  'crop_stage',
  'advisory_stale',
  'irrigation_reminder',
  'fertilizer_reminder',
  'harvest_reminder',
  'protection_reminder',
  'soil_reminder',
};

/// A push that arrives while the app is in the background or closed (Android
/// shows it itself). Only notes Module 3 alerts so the on-device check does
/// not show the same alert again.
@pragma('vm:entry-point')
Future<void> _onBackgroundPush(RemoteMessage m) => CropNotifications.markPushed(m.data);

class PushService {
  PushService._();
  static final instance = PushService._();

  bool _ready = false;

  /// Firebase is up (pushes can arrive, and [register] asks for permission).
  bool get isReady => _ready;
  StreamSubscription<String>? _tokenRefresh;
  Map<String, dynamic>? _pendingTap;
  final _foreground = StreamController<RemoteMessage>.broadcast();

  /// Pushes that arrive while the app is open (Android/iOS do not show
  /// those themselves); [PushListener] shows them in the app.
  Stream<RemoteMessage> get foreground => _foreground.stream;

  /// Call once in main(), before runApp. Never throws: without Firebase
  /// (desktop, no network on first start) the app simply has no pushes.
  Future<void> init() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    } catch (e) {
      dev.log('Firebase unavailable, pushes off: $e', name: 'PushService');
      return;
    }
    _ready = true;
    FirebaseMessaging.onMessage.listen((m) {
      CropNotifications.markPushed(m.data).ignore();
      _foreground.add(m);
    });
    FirebaseMessaging.onMessageOpenedApp.listen((m) {
      CropNotifications.markPushed(m.data).ignore();
      open(m.data, title: m.notification?.title, body: m.notification?.body);
    });
    FirebaseMessaging.onBackgroundMessage(_onBackgroundPush);
    try {
      // Opened from a push while the app was closed: open it once the
      // splash screen has reached the dashboard.
      _pendingTap = (await FirebaseMessaging.instance.getInitialMessage())?.data;
    } catch (_) {}
  }

  /// After login, and on start when already logged in: ask permission, send
  /// this phone's token, and keep it current.
  ///
  /// Uses the classic FCM registration token on purpose. firebase_messaging 17
  /// deprecates it for register()/onRegistered, but those return a Firebase
  /// Installation ID for FCM's newer direct-send API; the backend's
  /// `fcm_token` is a device token (api_documentation §2.8). Switch only
  /// together with the backend.
  Future<void> register() async {
    if (!_ready) return;
    try {
      final m = FirebaseMessaging.instance;
      final settings = await m.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      final token = await m.getToken();
      if (token != null) await _send(token);
      _tokenRefresh ??= m.onTokenRefresh.listen((t) => _send(t));
    } catch (e) {
      dev.log('Push registration failed: $e', name: 'PushService');
    }
  }

  /// Before logging out (needs the session): stop pushes for this user on
  /// this phone.
  Future<void> unregister() async {
    if (!_ready) return;
    await _tokenRefresh?.cancel();
    _tokenRefresh = null;
    try {
      await _send('');
      await FirebaseMessaging.instance.deleteToken();
    } catch (_) {
      // Logging out must not fail because of this.
    }
  }

  Future<void> _send(String token) => ApiClient.instance.patch('/api/v1/users/me', {'fcm_token': token});

  /// A tap that launched the app (e.g. an on-device crop alert): opened by
  /// [openPendingTap] once the dashboard shows.
  void queueTap(Map<String, dynamic> data) => _pendingTap = data;

  /// Opens the push that launched the app, if any. Call when the dashboard shows.
  void openPendingTap() {
    final data = _pendingTap;
    _pendingTap = null;
    if (data == null) return;
    // Let the dashboard's route settle first.
    WidgetsBinding.instance.addPostFrameCallback((_) => open(data));
  }

  /// The screen for a push's `data`, per the table in api_documentation §12.
  static Widget? screenFor(Map<String, dynamic> data) {
    final type = data['type'] as String? ?? '';
    final dealId = data['deal_id'] as String?;
    final threadId = data['thread_id'] as String?;
    final listingId = data['listing_id'] as String?;
    // deal_confirmed, deal_status, deal_disputed, deal_dispute_resolved.
    if (type.startsWith('deal_') && dealId != null && dealId.isNotEmpty) {
      return DealScreen(dealId: dealId);
    }
    if (threadId != null && threadId.isNotEmpty) {
      return NegotiationThreadScreen(threadId: threadId, role: type.startsWith('agent_') ? 'farmer' : null);
    }
    if (type == 'reel_approved' || type == 'reel_rejected') return const MyReelsScreen();
    // Module 13: the support team resolved the user's feedback / callback request.
    if (type == 'feedback_resolved') return const SupportScreen();
    // ZaraiAgent notices without a chat (expired, forwarded): its log.
    if (agentPushTypes.contains(type) && listingId != null && listingId.isNotEmpty) {
      return AgentLogScreen(listingId: listingId, crop: data['crop_type'] as String? ?? '');
    }
    // listing_sold_out / listing_quantity_changed / listing_expired: the farmer's listings.
    if (type.startsWith('listing_') || agentPushTypes.contains(type)) return const Marketplacepage();
    // Module 3 advisory pushes (module3_crop_advisory_backend.md §6).
    if (cropAdvisoryPushTypes.contains(type)) {
      final cropId = data['crop_id'] as String?;
      return cropId != null && cropId.isNotEmpty ? CropDashboardScreen(cropId: cropId) : const CropHubScreen();
    }
    return null;
  }

  /// Opens the push's screen. ZaraiAgent pushes are also read aloud
  /// (`voice_text`) and an escalated offer gets its one-tap answers.
  void open(Map<String, dynamic> data, {String? title, String? body}) {
    final screen = screenFor(data);
    final nav = appNavigatorKey.currentState;
    if (screen == null) return;
    if (nav == null) {
      _pendingTap = data; // app still starting: open after the splash
      return;
    }
    nav.push(MaterialPageRoute(builder: (_) => screen));
    speakPushText(data);
    if (hasOfferActions(data)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => showAgentOfferActions(data, title: title, body: body));
    }
  }
}
