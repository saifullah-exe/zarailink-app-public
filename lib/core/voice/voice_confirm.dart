import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/widgets/widgets.dart' show showZSnack;
import '../l10n/app_strings.dart';
import 'intent_router.dart';
import 'offline_intent.dart';
import 'voice_mic_button.dart';
import 'voice_service.dart';

/// Asks [question] aloud and on screen; the farmer answers by tapping, or by
/// saying yes / no ("ہاں"، "جی"، "ٹھیک" / "نہیں") — SDS FR11.3. True only for yes.
Future<bool> confirmByVoice(BuildContext context, String question) async {
  final voice = ProviderScope.containerOf(context).read(voiceServiceProvider);
  unawaited(speakAloud(voice, question));
  final yes = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      content: Text(question),
      actions: [
        VoiceMicButton(
          compact: true,
          tooltip: c.tr('answer_by_voice'),
          // yes / no works on the phone too, without the server
          offlineLabels: const {'yes', 'no'},
          onOffline: (g) async {
            if (g != null && g.likely) return Navigator.pop(c, g.label == 'yes');
            unawaited(speakAloud(voice, c.tr('say_yes_no')));
          },
          onTranscript: (t) async {
            switch (offerReply(t)) {
              case OfferReply.accept:
                Navigator.pop(c, true);
              case OfferReply.reject:
                Navigator.pop(c, false);
              case null:
                unawaited(speakAloud(voice, c.tr('say_yes_no')));
            }
          },
        ),
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.tr('no'))),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(c.tr('yes'))),
      ],
    ),
  );
  return yes == true;
}

/// Confirms a weak match by voice, says what is opening, then calls [open].
/// [speak] false when the screen speaks for itself (the rates screen reads the rate).
Future<void> actOnVoice(BuildContext context, VoiceIntent intent,
    {required bool exact, bool speak = true, required VoidCallback open}) async {
  final screen = context.tr('screen_${intent.name}');
  if (!exact) {
    final yes = await confirmByVoice(context, context.tr('did_you_mean', {'screen': screen}));
    if (!yes || !context.mounted) return;
  }
  if (speak) {
    final voice = ProviderScope.containerOf(context).read(voiceServiceProvider);
    unawaited(speakAloud(voice, context.tr('opening', {'screen': screen})));
  }
  open();
}

/// The on-phone model's guess as a command; null when it is not good enough to act on.
VoiceIntent? offlineCommand(OfflineGuess? g) =>
    g != null && g.likely ? VoiceIntent.values.asNameMap()[g.label] : null;

/// Reads the guide for the screen in front of the user (string key [key]):
/// where they are, what is here, what to say next. On screen too, for reading.
void speakGuide(BuildContext context, String key) {
  final text = context.tr(key);
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 10)));
  final voice = ProviderScope.containerOf(context).read(voiceServiceProvider);
  unawaited(speakAloud(voice, text));
}

/// "Not understood" on screen and aloud.
void sayNotUnderstood(BuildContext context, [String? heard]) {
  showZSnack(context, heard == null ? context.tr('not_understood') : '${context.tr('not_understood')}: $heard');
  final voice = ProviderScope.containerOf(context).read(voiceServiceProvider);
  unawaited(speakAloud(voice, context.tr('say_again')));
}
