import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/core/voice/intent_router.dart';

void main() {
  test('matches Urdu, Shahmukhi and Roman commands', () {
    const cases = {
      'مٹی کھولو': VoiceIntent.soil,
      'بیماری دکھاؤ': VoiceIntent.disease,
      'منڈی وچ جاؤ': VoiceIntent.marketplace,
      'mandi kholo': VoiceIntent.marketplace,
      'فصل کا بھاؤ': VoiceIntent.insights,
      'بیمار': VoiceIntent.disease, // STT dropped a letter
      'هوم پر جاو': VoiceIntent.home, // Arabic heh (U+0647) instead of Urdu ہ
    };
    cases.forEach((text, intent) => expect(matchIntent(text), intent, reason: text));
    expect(matchIntent('السلام علیکم'), isNull);
  });
}
