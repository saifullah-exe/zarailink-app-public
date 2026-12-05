import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/errors/app_error.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/voice/voice_service.dart';
import '../../shared/widgets/widgets.dart';
import '../marketplace/providers/marketplace_providers.dart';
import '../marketplace/screens/NegotiationThreadScreen.dart';
import '../marketplace/services/listing_services.dart';
import 'bilingual_text.dart';
import 'push_service.dart' show appNavigatorKey;

/// ZaraiAgent pushes (api reference §6, §8; 2026-12-01).
///
/// - They carry `voice_text` + `lang`: the app reads `voice_text` aloud.
/// - `agent_escalation` with a pending offer carries `offer_id` + `actions`
///   (accept / reject / counter), offered as one-tap buttons.
const agentPushTypes = {'agent_escalation', 'agent_expired', 'agent_escalation_forwarded'};

/// The offer actions a push offers, lower-case, in the server's order.
/// FCM data values are strings, so `actions` may be a JSON list or "a,b,c".
List<String> pushActions(Map<String, dynamic> data) {
  final raw = data['actions'];
  List list;
  if (raw is List) {
    list = raw;
  } else if (raw is String && raw.trim().isNotEmpty) {
    try {
      final j = jsonDecode(raw);
      list = j is List ? j : [raw];
    } catch (_) {
      list = raw.split(',');
    }
  } else {
    return const [];
  }
  const known = {'accept', 'reject', 'counter'};
  return [
    for (final a in list)
      if (known.contains('${a is Map ? a['action'] ?? a['type'] ?? a['id'] : a}'.trim().toLowerCase()))
        '${a is Map ? a['action'] ?? a['type'] ?? a['id'] : a}'.trim().toLowerCase(),
  ];
}

/// An escalation the farmer can answer from the push itself.
bool hasOfferActions(Map<String, dynamic> data) =>
    data['type'] == 'agent_escalation' &&
    (data['offer_id'] as String?)?.isNotEmpty == true &&
    pushActions(data).isNotEmpty;

/// Reads the push's `voice_text` aloud (never throws, never waits).
void speakPushText(Map<String, dynamic> data) {
  final text = (data['voice_text'] as String?)?.trim() ?? '';
  final ctx = _context();
  if (text.isEmpty || ctx == null) return;
  final voice = ProviderScope.containerOf(ctx, listen: false).read(voiceServiceProvider);
  unawaited(speakAloud(voice, text));
}

/// The app's navigator context, if the app is up.
BuildContext? _context() => appNavigatorKey.currentContext;

/// One-tap answers to an escalated offer: Accept, Reject, or Counter (opens
/// the chat to type a new price).
Future<void> showAgentOfferActions(Map<String, dynamic> data, {String? title, String? body}) async {
  final ctx = _context();
  if (ctx == null) return;
  final offerId = data['offer_id'] as String;
  final threadId = data['thread_id'] as String?;
  final actions = pushActions(data);
  // English, then Urdu, like the notification itself.
  final both = bilingualFromPushData(data);
  title = both?.title ?? title;
  body = both?.body ?? body;
  final choice = await showDialog<String>(
    context: ctx,
    builder: (d) => AlertDialog(
      title: Text(title?.isNotEmpty == true ? title! : d.tr('agent_escalation_t'), style: ZType.h3),
      content: Text(
        [body, data['voice_text']].whereType<String>().where((s) => s.trim().isNotEmpty).firstOrNull ?? d.tr('agent_escalation_b'),
        style: ZType.bodySm,
      ),
      actionsPadding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
      actions: [
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          alignment: WrapAlignment.end,
          children: [
            TextButton(onPressed: () => Navigator.pop(d), child: Text(d.tr('later'))),
            for (final a in actions)
              ZButton(
                label: d.tr('agent_act_$a'),
                expand: false,
                height: 42,
                kind: a == 'accept'
                    ? ZButtonKind.primary
                    : (a == 'reject' ? ZButtonKind.danger : ZButtonKind.secondary),
                onPressed: () => Navigator.pop(d, a),
              ),
          ],
        ),
      ],
    ),
  );
  if (choice == null) return;
  final c = _context();
  if (c == null || !c.mounted) return;
  if (choice == 'counter') {
    if (threadId != null) {
      Navigator.of(c).push(MaterialPageRoute(builder: (_) => NegotiationThreadScreen(threadId: threadId, role: 'farmer')));
    }
    return;
  }
  try {
    if (choice == 'accept') {
      await ListingService.acceptOffer(offerId);
    } else {
      await ListingService.rejectOffer(offerId);
    }
    final c2 = _context();
    if (c2 == null || !c2.mounted) return;
    refreshMarketActivity(ProviderScope.containerOf(c2, listen: false).invalidate);
    showZSnack(c2, c2.tr(choice == 'accept' ? 'agent_accepted' : 'agent_rejected'), tone: ZTone.good);
    if (choice == 'accept' && threadId != null) {
      // The farmer confirms pickup and payment in the chat next.
      Navigator.of(c2).push(MaterialPageRoute(builder: (_) => NegotiationThreadScreen(threadId: threadId, role: 'farmer')));
    }
  } catch (e) {
    final c2 = _context();
    if (c2 == null || !c2.mounted) return;
    // 409: another buyer bought it / no longer for sale. Say so; the lists reload.
    refreshMarketActivity(ProviderScope.containerOf(c2, listen: false).invalidate);
    final err = describeError(e);
    await showZAlert(c2, title: err.title, message: err.message, detail: err.detail);
  }
}
