import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/features/marketplace/screens/DealScreen.dart';
import 'package:zarailink_app/features/marketplace/screens/NegotiationThreadScreen.dart';
import 'package:zarailink_app/features/notifications/push_service.dart';
import 'package:zarailink_app/features/reels/screens/my_reels_screen.dart';

// Push `data` = the notification's data + `type` (api_documentation §2.8, §12).
void main() {
  test('offer and negotiation pushes open the thread', () {
    for (final type in ['negotiation_started', 'offer_received', 'offer_accepted', 'offer_rejected']) {
      final s = PushService.screenFor({'type': type, 'thread_id': 't1', 'offer_id': 'o1'});
      expect(s, isA<NegotiationThreadScreen>(), reason: type);
      expect((s as NegotiationThreadScreen).threadId, 't1');
    }
  });

  test('deal pushes open the deal, not the thread', () {
    final confirmed = PushService.screenFor({'type': 'deal_confirmed', 'deal_id': 'd1', 'thread_id': 't1'});
    expect((confirmed as DealScreen).dealId, 'd1');
    expect(PushService.screenFor({'type': 'deal_status', 'deal_id': 'd1', 'status': 'picked_up'}), isA<DealScreen>());
  });

  test('reel review pushes open my videos; others open nothing', () {
    expect(PushService.screenFor({'type': 'reel_approved', 'reel_id': 'r1'}), isA<MyReelsScreen>());
    expect(PushService.screenFor({'type': 'reel_rejected', 'reel_id': 'r1'}), isA<MyReelsScreen>());
    expect(PushService.screenFor({'type': 'contributor_suspended'}), isNull);
    expect(PushService.screenFor({}), isNull);
  });
}
