import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/storage_service.dart';
import '../../shared/widgets/widgets.dart';
import '../notifications/push_service.dart' show appMessengerKey;
import 'providers/support_providers.dart';

/// Wraps the app: sends feedback and support requests that were saved
/// without a connection (SDS FR13.1) when the app starts, when it comes
/// back to the front, and every few minutes while something is waiting.
class SupportOutboxSync extends ConsumerStatefulWidget {
  final Widget child;
  const SupportOutboxSync({super.key, required this.child});

  @override
  ConsumerState<SupportOutboxSync> createState() => _SupportOutboxSyncState();
}

class _SupportOutboxSyncState extends ConsumerState<SupportOutboxSync> with WidgetsBindingObserver {
  static const _every = Duration(minutes: 3);
  Timer? _timer;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_flush());
    _timer = Timer.periodic(_every, (_) => unawaited(_flush()));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_flush());
  }

  Future<void> _flush() async {
    if (_running) return;
    _running = true;
    try {
      final repo = ref.read(supportRepositoryProvider);
      if ((await repo.outbox.load()).isEmpty) return;
      final token = await StorageService.instance.getAccessToken();
      if (token == null || token.isEmpty) return; // signed out: keep it for later
      final sent = await repo.flush();
      if (!mounted || sent.isEmpty) return;
      refreshSupportLists(ref.invalidate);
      appMessengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: ZaraiColors.neharDeep,
            behavior: SnackBarBehavior.floating,
            content: Text(
              tr('sup_outbox_sent', {'n': '${sent.length}'}),
              style: ZType.bodySm.copyWith(color: Colors.white),
            ),
          ),
        );
    } catch (_) {
      // never let a background send break the app; the next try will run
    } finally {
      _running = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
