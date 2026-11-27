import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/core/voice/intent_router.dart';

/// Every fixed Urdu voice reply has a bundled clip, so voice control talks back
/// without a server. Fails after a string change: run voice_eval/intent_net/make_replies.py.
void main() {
  test('bundled clip for every fixed Urdu reply', () {
    currentLang = 'ur';
    final index = jsonDecode(File('assets/voice_replies/index.json').readAsStringSync()) as Map<String, dynamic>;
    final texts = [
      for (final i in VoiceIntent.values) ...[
        tr('opening', {'screen': tr('screen_${i.name}')}),
        tr('did_you_mean', {'screen': tr('screen_${i.name}')}),
      ],
      tr('say_again'),
      tr('say_yes_no'),
      tr('voice_offline_choices'),
      for (var t = 0; t < 5; t++) tr('guide_farmer_$t'),
      for (var t = 0; t < 4; t++) tr('guide_buyer_$t'),
      tr('guide_listing'),
    ];
    for (final t in texts) {
      expect(index.containsKey(t), isTrue, reason: 'no clip for "$t"');
      expect(File('assets/voice_replies/${index[t]}').existsSync(), isTrue, reason: index[t] as String);
    }
  });
}
