import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../shared/widgets/z_icons.dart';
import '../l10n/app_strings.dart';
import 'offline_intent.dart';
import 'voice_service.dart';
import '../../shared/widgets/z_loader.dart';

/// Decides when the farmer has finished speaking, from microphone loudness.
class SilenceDetector {
  // Calibration knobs (dBFS, 0 = loudest): tune on real phones / field noise.
  static const speechDb = -35.0, silenceDb = -45.0;
  static const silenceAfterSpeech = Duration(milliseconds: 1200);

  bool _heardSpeech = false;
  Duration? _quietSince;

  /// Feed one loudness reading taken [at] since recording started; true = stop now.
  bool update(double db, Duration at) {
    if (db > speechDb) {
      _heardSpeech = true;
      _quietSince = null;
    } else if (_heardSpeech && db < silenceDb) {
      _quietSince ??= at;
      return at - _quietSince! >= silenceAfterSpeech;
    }
    return false;
  }
}

class VoiceMicButton extends ConsumerStatefulWidget {
  final Future<void> Function(String transcript) onTranscript;

  /// Labels the on-phone command model may pick here (this screen's commands).
  /// When set, a sure on-phone guess acts at once without the server, and when the
  /// server can't be reached, [onOffline] gets the guess (or null: nothing usable).
  final Set<String>? offlineLabels;
  final Future<void> Function(OfflineGuess? guess)? onOffline;

  /// False: always try the server first (a whole spoken sentence carries more than
  /// one label, e.g. the listing form's quantity + price); the guess is the fallback.
  final bool offlineFirst;
  final String? label;
  final bool compact;
  final String? tooltip;
  final Widget Function(BuildContext context, bool recording, bool busy, VoidCallback onTap)?
      builder;
  const VoiceMicButton(
      {super.key,
      required this.onTranscript,
      this.offlineLabels,
      this.onOffline,
      this.offlineFirst = true,
      this.label,
      this.compact = false,
      this.tooltip,
      this.builder});

  @override
  ConsumerState<VoiceMicButton> createState() => _VoiceMicButtonState();
}

class _VoiceMicButtonState extends ConsumerState<VoiceMicButton> {
  static const _maxRecording = Duration(seconds: 8);
  final _rec = AudioRecorder();
  bool _recording = false, _busy = false;
  Timer? _autoStop;
  StreamSubscription<Amplitude>? _level;

  @override
  void dispose() {
    _autoStop?.cancel();
    _level?.cancel();
    _rec.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    final noMic = context.tr('mic_permission');
    final failed = context.tr('voice_error');
    final notSet = context.tr('voice_not_set');
    if (!_recording) {
      if (!await _rec.hasPermission()) {
        messenger.showSnackBar(SnackBar(content: Text(noMic)));
        return;
      }
      final dir = await getTemporaryDirectory();
      await _rec.start(
        const RecordConfig(encoder: AudioEncoder.wav, sampleRate: 16000, numChannels: 1),
        path: '${dir.path}/voice_cmd.wav',
      );
      if (!mounted) return;
      setState(() => _recording = true);
      _autoStop = Timer(_maxRecording, () {
        if (_recording) _toggle();
      });
      final silence = SilenceDetector();
      final started = DateTime.now();
      _level = _rec.onAmplitudeChanged(const Duration(milliseconds: 200)).listen((a) {
        if (_recording && silence.update(a.current, DateTime.now().difference(started))) _toggle();
      });
      return;
    }
    _autoStop?.cancel();
    unawaited(_level?.cancel());
    _level = null;
    setState(() {
      _recording = false;
      _busy = true;
    });
    String? path;
    try {
      path = await _rec.stop();
      if (path == null) return;
      final offline = widget.offlineLabels == null || widget.onOffline == null
          ? null
          : await ref.read(offlineIntentProvider).classify(path, allowed: widget.offlineLabels);
      if (!mounted) return;
      if (widget.offlineFirst && offline != null && offline.skipServer) return await widget.onOffline!(offline);
      String text;
      try {
        // UI language: in English mode Whisper writes English, so English commands match
        final lang = ref.read(localeProvider).languageCode;
        text = await ref.read(voiceServiceProvider).transcribe(File(path), lang: lang);
      } catch (e) {
        // no server / no internet: the on-phone guess is all we have
        if (widget.onOffline != null && offline != null) return await widget.onOffline!(offline);
        rethrow;
      }
      if (!mounted) return;
      await widget.onTranscript(text);
    } on VoiceNotConfigured {
      messenger.showSnackBar(SnackBar(content: Text(notSet)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$failed: $e')));
    } finally {
      // SDS HI-3: audio is not kept on the device after transcription
      if (path != null) File(path).delete().ignore();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.builder != null) return widget.builder!(context, _recording, _busy, _toggle);
    final icon = _busy
        ? const ZDots(size: 5)
        : Icon(_recording ? ZIcons.stop : ZIcons.mic);
    final color = _recording ? Colors.red : null;
    if (widget.compact) {
      return IconButton(
        onPressed: _toggle,
        icon: icon,
        color: color,
        tooltip: widget.tooltip,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
      );
    }
    if (widget.label == null) {
      return FloatingActionButton(onPressed: _toggle, backgroundColor: color, child: icon);
    }
    return ElevatedButton.icon(
      onPressed: _toggle,
      style: ElevatedButton.styleFrom(backgroundColor: color),
      icon: icon,
      label: Text(_recording ? context.tr('tap_to_stop') : widget.label!),
    );
  }
}
