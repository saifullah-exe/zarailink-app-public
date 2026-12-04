import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../shared/widgets/widgets.dart';
import '../marketplace/providers/marketplace_providers.dart';
import '../marketplace/providers/thread_provider.dart';
import '../reels/providers/reels_providers.dart';
import '../support/providers/support_providers.dart';
import 'agent_push.dart';
import 'bilingual_text.dart';
import 'push_service.dart';
import '../crop/providers/crop_providers.dart';

/// Wraps the app: a push that arrives while the app is open reloads what it
/// changed (an accepted offer, a confirmed deal…) and shows a banner that
/// opens it.
class PushListener extends ConsumerStatefulWidget {
  final Widget child;
  const PushListener({super.key, required this.child});

  @override
  ConsumerState<PushListener> createState() => _PushListenerState();
}

class _PushListenerState extends ConsumerState<PushListener> {
  StreamSubscription<RemoteMessage>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = PushService.instance.foreground.listen(_onPush);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _onPush(RemoteMessage m) {
    final data = m.data;
    final type = data['type'] as String? ?? '';
    final threadId = data['thread_id'] as String?;
    final dealId = data['deal_id'] as String?;

    if (type.startsWith('offer_') ||
        type.startsWith('deal_') ||
        type.startsWith('listing_') ||
        type.startsWith('agent_') ||
        type == 'negotiation_started') {
      refreshMarketActivity(ref.invalidate);
      if (threadId != null) ref.invalidate(threadProvider(threadId));
      if (dealId != null) ref.invalidate(dealProvider(dealId));
      if (type.startsWith('listing_') || type.startsWith('agent_')) ref.invalidate(myListingsProvider);
    }
    // ZaraiAgent: read its message aloud, and let the farmer answer an
    // escalated offer with one tap instead of a banner.
    speakPushText(data);
    if (hasOfferActions(data)) {
      showAgentOfferActions(data, title: m.notification?.title, body: m.notification?.body);
      return;
    }
    if (type.startsWith('reel_')) ref.invalidate(reelFeedProvider(ReelFeedKey.mine));
    if (type == 'feedback_resolved') ref.invalidate(myFeedbackProvider);
    if (cropAdvisoryPushTypes.contains(type)) {
      ref.invalidate(serverAlertsProvider);
      ref.invalidate(cropsProvider);
    }

    // English, then Urdu: from the push's per-language fields when the backend
    // sends them, else the notification text as sent (already bilingual).
    final both = bilingualFromPushData(data);
    final title = both?.title ?? m.notification?.title ?? '';
    final body = both?.body ?? m.notification?.body ?? '';
    final text = [title, body].where((s) => s.isNotEmpty).join('\n');
    final messenger = appMessengerKey.currentState;
    if (text.isEmpty || messenger == null) return;
    final canOpen = PushService.screenFor(data) != null;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: ZaraiColors.neharDeep,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          content: Text(text, style: ZType.bodySm.copyWith(color: Colors.white)),
          action: canOpen
              ? SnackBarAction(
                  label: tr('view'),
                  textColor: ZaraiColors.sarson,
                  onPressed: () => PushService.instance.open(data),
                )
              : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
