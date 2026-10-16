import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';
import 'intent_router.dart';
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
