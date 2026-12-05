import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/features/notifications/bilingual_text.dart';

void main() {
  test('English first, then Urdu', () {
    final t = bilingualNotification(
      titleEn: 'Wheat: irrigation postponed',
      titleUr: 'گندم: پانی ابھی نہ لگائیں',
      bodyEn: 'About 20 mm of rain is expected.',
      bodyUr: 'تقریباً 20 ملی میٹر بارش متوقع ہے۔',
    );
    expect(t.title, 'Wheat: irrigation postponed · گندم: پانی ابھی نہ لگائیں');
    expect(t.body, 'About 20 mm of rain is expected.\n\nتقریباً 20 ملی میٹر بارش متوقع ہے۔');
  });

  test('a missing or identical side is left out', () {
    final t = bilingualNotification(titleEn: 'Deal', titleUr: '', bodyEn: 'x', bodyUr: 'x');
    expect(t.title, 'Deal');
    expect(t.body, 'x');
    expect(bilingualNotification(titleEn: '', titleUr: 'سودا', bodyEn: '', bodyUr: 'ب').title, 'سودا');
  });

  test('FCM data with both languages; older pushes fall back', () {
    final t = bilingualFromPushData({
      'type': 'offer_received',
      'title_en': 'New offer',
      'title_ur': 'نئی پیشکش',
      'body_en': 'Ali offers Rs. 3,100 per maund.',
      'body_ur': 'علی نے 3,100 روپے فی من کی پیشکش کی ہے۔',
    })!;
    expect(t.title, 'New offer · نئی پیشکش');
    expect(t.body, startsWith('Ali offers'));
    expect(t.body, endsWith('پیشکش کی ہے۔'));
    expect(bilingualFromPushData({'type': 'offer_received', 'thread_id': 't1'}), isNull);
  });
}
