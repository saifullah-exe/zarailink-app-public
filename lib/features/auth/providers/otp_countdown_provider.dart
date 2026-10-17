import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Seconds left before a new one-time code may be requested. Starts when the
/// OTP screen first reads it and stops when the screen goes away.
class OtpCountdown extends AutoDisposeNotifier<int> {
  static const int seconds = 300;
  Timer? _timer;

  @override
  int build() {
    ref.onDispose(() => _timer?.cancel());
    _start();
    return seconds;
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (state <= 1) {
        t.cancel();
        state = 0;
      } else {
        state = state - 1;
      }
    });
  }

  /// Call after a new code was sent.
  void restart() {
    state = seconds;
    _start();
  }
}

final otpCountdownProvider = AutoDisposeNotifierProvider<OtpCountdown, int>(OtpCountdown.new);
