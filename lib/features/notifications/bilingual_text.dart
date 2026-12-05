/// Phone notifications show English first, then Urdu (decided 2026-12-04),
/// for both the on-device crop alerts and FCM pushes, whatever language the
/// app is set to.
///
/// - title: `English · Urdu` (one line, so the folded notification already
///   shows both);
/// - body: the English text, a blank line, then the Urdu text.
///
/// A side that is empty, or the same as the other, is left out.
({String title, String body}) bilingualNotification({
  required String titleEn,
  required String titleUr,
  required String bodyEn,
  required String bodyUr,
}) {
  String join(String en, String ur, String sep) {
    final a = en.trim(), b = ur.trim();
    if (b.isEmpty || b == a) return a;
    if (a.isEmpty) return b;
    return '$a$sep$b';
  }

  return (title: join(titleEn, titleUr, ' · '), body: join(bodyEn, bodyUr, '\n\n'));
}

/// The bilingual text of an FCM push whose `data` carries both languages
/// (`title_en`, `title_ur`, `body_en`, `body_ur`; docs/backend/07-bilingual-notifications.md),
/// or null when it does not (older backend: show `notification.title/body` as sent).
({String title, String body})? bilingualFromPushData(Map<String, dynamic> data) {
  String s(String k) => (data[k] as String?)?.trim() ?? '';
  if (s('title_en').isEmpty && s('title_ur').isEmpty) return null;
  return bilingualNotification(
    titleEn: s('title_en'),
    titleUr: s('title_ur'),
    bodyEn: s('body_en'),
    bodyUr: s('body_ur'),
  );
}
