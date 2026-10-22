import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/core/voice/intent_router.dart';

void main() {
  test('every tr() key used in lib/ has English and Urdu text', () {
    final used = <String>{
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>())
        if (f.path.endsWith('.dart'))
          for (final line in f.readAsLinesSync())
            if (!line.trimLeft().startsWith('//'))
              // tr('key') calls, plus tab_/st_ keys kept in lists/getters and translated at display
              for (final m in RegExp(r"""\btr\(\s*'([a-z0-9_]+)'|'((?:tab|st)_[a-z0-9_]+)'""").allMatches(line))
                m.group(1) ?? m.group(2)!,
      // built at runtime in MainPage: 'screen_${intent.name}'
      for (final i in VoiceIntent.values) 'screen_${i.name}',
    };
    expect(used, isNotEmpty);
    for (final lang in ['en', 'ur']) {
      currentLang = lang;
      final missing = used.where((k) => tr(k) == k).toList()..sort();
      expect(missing, isEmpty, reason: 'missing $lang text');
    }
    currentLang = 'ur';
  });

  test('Urdu avoids words farmers found unclear', () {
    final urdu = [
      for (final m in RegExp(r"'ur': '([^']*)'").allMatches(File('lib/core/l10n/app_strings.dart').readAsStringSync()))
        m.group(1)!,
    ];
    // "جاری" only for "continue" (جاری رکھیں); as "active" it reads as "still going".
    expect(urdu.where((u) => RegExp(r'جاری(?! رکھ)').hasMatch(u)), isEmpty);
    // "سودا دیکھیں" sounds like shopping; "سب دیکھیں" doesn't say what opens.
    expect(urdu.where((u) => u.contains('سودا دیکھیں') || u.contains('سب دیکھیں')), isEmpty);
  });

  test('placeholders are filled', () {
    currentLang = 'ur';
    expect(tr('price_per_maund', {'price': '3000'}), '3000 روپے فی من');
  });
}
