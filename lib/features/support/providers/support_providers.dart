import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/support_models.dart';
import '../services/support_service.dart';

final supportRepositoryProvider = Provider<SupportRepository>((_) => SupportRepository());

/// The clock the hours check uses (overridden in tests).
final supportClockProvider = Provider<DateTime Function()>((_) => DateTime.now);

/// Feedback and callback requests the server has, newest first.
final myFeedbackProvider = FutureProvider.autoDispose<List<FeedbackItem>>(
  (ref) => ref.watch(supportRepositoryProvider).api.mine(),
);

/// Drafts still waiting on the phone for a connection.
final supportOutboxProvider = FutureProvider.autoDispose<List<FeedbackDraft>>(
  (ref) => ref.watch(supportRepositoryProvider).outbox.load(),
);

/// Reloads both lists after something was sent or queued.
void refreshSupportLists(void Function(ProviderOrFamily) invalidate) {
  invalidate(myFeedbackProvider);
  invalidate(supportOutboxProvider);
}
