/// Maps a transcript (Urdu, Punjabi (Shahmukhi), or Roman) to an app
/// destination. Keyword matching with 1-edit tolerance so STT slips still hit.
enum VoiceIntent { home, soil, disease, aiHelp, profile, marketplace, crop, insights }

const _keywords = <VoiceIntent, List<String>>{
  // 'ہم پر جاؤ' / 'ہم تے چلو': how Whisper writes "go home" (ہوم -> ہم); never said otherwise
  VoiceIntent.home: ['ہوم', 'ہوم پیج', 'گھر', 'ہم پر جاؤ', 'ہم پر چلو', 'ہم تے جاؤ', 'ہم تے چلو', 'home', 'ghar'],
  VoiceIntent.soil: ['مٹی', 'میٹی', 'زمین', 'تجزیہ', 'soil', 'mitti', 'zameen'],
  VoiceIntent.disease: ['بیماری', 'بیماریاں', 'پتوں', 'پتے', 'پتیاں', 'کنگی', 'زنگ', 'دھبے', 'داغ', 'سنڈی', 'disease', 'bimari'],
  VoiceIntent.aiHelp: ['مدد', 'سوال', 'اے آئی', 'help', 'madad', 'sawal'],
  VoiceIntent.profile: ['پروفائل', 'پروفیل', 'اکاؤنٹ', 'profile'],
  VoiceIntent.marketplace: ['منڈی', 'بازار', 'مارکیٹ', 'بیچنا', 'بیچنی', 'بیچنے', 'ویچنا', 'ویچنی', 'فروخت', 'خریدار',
      'market', 'mandi', 'bazar'],
  VoiceIntent.crop: ['فصل', 'فصلیں', 'لسٹنگ', 'crop', 'fasal'],
  // the long phrases outweigh 'منڈی' alone: "منڈی کے ریٹ" means rates, not the mandi
  VoiceIntent.insights: ['ریٹ', 'قیمت', 'بھاؤ', 'بھاو', 'بھاء', 'منڈی کے ریٹ', 'منڈی کا ریٹ', 'منڈی کے بھاؤ',
      'rate', 'price', 'bhao'],
};

/// Everyday words one letter away from a keyword of a different meaning; they
/// never count as a misspelling of it. Grow this list from MISS lines in
/// voice_eval (e.g. میری "my" ~ میٹی soil, قسمت "fate" ~ قیمت price,
/// بیچے / پیچھے "back" ~ بیچنے sell, بیجنی "to sow" ~ بیچنی "to sell",
/// Punjabi کنی "how much" ~ کنگی rust).
final _neverFuzzy = {
  'میری', 'میرے', 'قسمت', 'پیچھے', 'بیچھے', 'بیچے', 'بیجنا', 'بیجنی', 'بیجنے', 'بیجو', 'کنی',
}.map(normalizeVoiceText).toSet();

/// Sound-alike letters Urdu STT spells interchangeably (منڈی/مندی, مٹی/مطی, فصل/فسل),
/// plus Arabic code points Whisper sometimes emits for Urdu letters (ه for ہ).
/// Folded on both sides, so keywords and transcripts still compare equal.
const _soundAlike = {
  'ط': 'ت', 'ٹ': 'ت', 'ص': 'س', 'ث': 'س', 'ذ': 'ز', 'ض': 'ز', 'ظ': 'ز',
  'ڈ': 'د', 'ڑ': 'ر', 'ح': 'ہ', 'ه': 'ہ', 'ں': 'ن', 'ى': 'ی', 'أ': 'ا', 'إ': 'ا', 'آ': 'ا',
};

/// Unify Arabic/Persian letter variants and sound-alike letters, drop diacritics
/// and punctuation, lowercase.
String normalizeVoiceText(String s) => s
    .split('')
    .map((c) => _soundAlike[c] ?? c)
    .join()
    .toLowerCase()
    .replaceAll(RegExp('[ً-ٰٟ]'), '')
    .replaceAll('ي', 'ی')
    .replaceAll('ك', 'ک')
    .replaceAll('ؤ', 'و')
    .replaceAll(RegExp('[ھہۃة]'), 'ہ')
    .replaceAll(RegExp('[ےۓ]'), 'ے')
    .replaceAll(RegExp('[،؛؟۔]'), ' ') // Urdu comma, semicolon, question mark, full stop
    .replaceAll(RegExp(r'[^\w\s؀-ۿ]'), ' ');

/// A match plus whether any keyword appeared exactly; fuzzy-only matches
/// (e.g. "قسمت" one letter from "قیمت") should be confirmed with the farmer.
class IntentMatch {
  final VoiceIntent intent;
  final bool exact;
  const IntentMatch(this.intent, {required this.exact});
}

VoiceIntent? matchIntent(String transcript) => matchIntentDetailed(transcript)?.intent;

IntentMatch? matchIntentDetailed(String transcript) {
  final text = normalizeVoiceText(transcript);
  final tokens = text.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
  IntentMatch? best;
  var bestScore = 0;
  _keywords.forEach((intent, words) {
    var score = 0;
    var exact = false;
    for (final w in words) {
      final k = normalizeVoiceText(w);
      // weight by keyword length so "فصل کا بھاؤ" (rate) beats "فصل" (crops)
      if (text.contains(k)) {
        score += 2 * k.length;
        exact = true;
      // one-letter tolerance for 4+ letter keywords, except known everyday words
      } else if (k.length >= 4 &&
          tokens.any((t) => !_neverFuzzy.contains(t) && isWithinOneEdit(t, k))) {
        score += k.length;
      }
    }
    if (score > bestScore) {
      bestScore = score;
      best = IntentMatch(intent, exact: exact);
    }
  });
  return best;
}

/// True when a and b differ by at most one insert/delete/substitute.
bool isWithinOneEdit(String a, String b) {
  if ((a.length - b.length).abs() > 1) return false;
  var i = 0, j = 0, edits = 0;
  while (i < a.length && j < b.length) {
    if (a[i] == b[j]) {
      i++;
      j++;
    } else {
      if (++edits > 1) return false;
      if (a.length > b.length) {
        i++;
      } else if (a.length < b.length) {
        j++;
      } else {
        i++;
        j++;
      }
    }
  }
  return edits + (a.length - i) + (b.length - j) <= 1;
}

/// Farmer's spoken answer to a buyer's offer, or to any yes / no question.
enum OfferReply { accept, reject }

final _rejectWords = {'مسترد', 'رد', 'نہیں', 'نئیں', 'نہ', 'انکار'}.map(normalizeVoiceText).toSet();
final _acceptWords = {'قبول', 'منظور', 'منو', 'ٹھیک', 'ہاں', 'جی'}.map(normalizeVoiceText).toSet();

/// Refusal wins over acceptance, so "منظور نہیں" / "نہ منو" mean reject.
OfferReply? offerReply(String transcript) {
  final words = normalizeVoiceText(transcript).split(RegExp(r'\s+')).toSet();
  if (words.any(_rejectWords.contains)) return OfferReply.reject;
  if (words.any(_acceptWords.contains)) return OfferReply.accept;
  return null;
}
