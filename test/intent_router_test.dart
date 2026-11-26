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

  test('new commands: crop advisory, mandi tabs, reels, back, logout', () {
    const cases = {
      'فصل کا مشورہ کھولو': VoiceIntent.cropHub,
      'گندم کی بوائی کا منصوبہ': VoiceIntent.planting,
      'نئی فصل شامل کرو': VoiceIntent.addCrop,
      'بات چیت دکھاؤ': VoiceIntent.negotiations,
      'میرے آرڈر': VoiceIntent.orders,
      'ویڈیو اپلوڈ کرنی ہے': VoiceIntent.uploadReel,
      'ویڈیو تلاش کرو': VoiceIntent.reelsSearch,
      'واپس جاؤ': VoiceIntent.back,
      'لاگ آؤٹ کرو': VoiceIntent.logout,
      'میری فصلیں': VoiceIntent.crop, // still the listings
      'میں کہاں ہوں': VoiceIntent.guide,
      'یہاں کیا ہے': VoiceIntent.guide,
      'کیا بولوں': VoiceIntent.guide,
      'میں کتھے آں': VoiceIntent.guide,
    };
    cases.forEach((text, intent) => expect(matchIntent(text, allowed: farmerIntents), intent, reason: text));
  });

  test('screen scope: a buyer command cannot open a farmer-only screen', () {
    expect(matchIntent('میری بولیاں', allowed: buyerIntents), VoiceIntent.bids);
    expect(matchIntent('میری بولیاں', allowed: farmerIntents), isNull);
    expect(matchIntent('مٹی کھولو', allowed: buyerIntents), isNull);
  });
}
