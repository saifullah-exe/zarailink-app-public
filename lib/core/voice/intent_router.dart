/// Maps a transcript (Urdu, Punjabi (Shahmukhi), or Roman) to an app
/// destination. Keyword matching with 1-edit tolerance so STT slips still hit.
enum VoiceIntent {
  home, soil, disease, aiHelp, profile, marketplace, crop, insights, reels,
  // crop advisory, mandi sub-tabs, reels actions, app-wide
  cropHub, planting, addCrop, negotiations, orders, bids, reelsSearch, uploadReel, back, logout,
  // "where am I / what can I say here?": the app reads the current screen's guide aloud
  guide,
}

const _keywords = <VoiceIntent, List<String>>{
  // 'ہم پر جاؤ' / 'ہم تے چلو': how Whisper writes "go home" (ہوم -> ہم); never said otherwise
  VoiceIntent.home: ['ہوم', 'ہوم پیج', 'گھر', 'ہم پر جاؤ', 'ہم پر چلو', 'ہم تے جاؤ', 'ہم تے چلو', 'home', 'ghar'],
  VoiceIntent.soil: ['مٹی', 'میٹی', 'زمین', 'تجزیہ', 'soil', 'mitti', 'zameen'],
  VoiceIntent.disease: ['بیماری', 'بیماریاں', 'پتوں', 'پتے', 'پتیاں', 'کنگی', 'زنگ', 'دھبے', 'داغ', 'سنڈی', 'disease', 'bimari',
      'sick', 'pest', 'pests', 'insect', 'fungus', 'spots', 'health', 'bemari', 'keera'],
  VoiceIntent.aiHelp: ['مدد', 'سوال', 'اے آئی', 'help', 'madad', 'sawal', 'question', 'assistant'],
  VoiceIntent.profile: ['پروفائل', 'پروفیل', 'اکاؤنٹ', 'profile', 'account', 'settings'],
  VoiceIntent.reels: ['ریلز', 'ویڈیو', 'ویڈیوز', 'وڈیو', 'reels', 'reel', 'video'],
  VoiceIntent.marketplace: ['منڈی', 'بازار', 'مارکیٹ', 'بیچنا', 'بیچنی', 'بیچنے', 'ویچنا', 'ویچنی', 'فروخت', 'خریدار',
      'market', 'mandi', 'bazar', 'sell', 'selling', 'buyer', 'buyers', 'bechna', 'bechni', 'bechne'],
  VoiceIntent.crop: ['فصل', 'فصلیں', 'لسٹنگ', 'crop', 'fasal', 'listing', 'listings'],
  // the long phrases outweigh 'منڈی' alone: "منڈی کے ریٹ" means rates, not the mandi
  VoiceIntent.insights: ['ریٹ', 'قیمت', 'بھاؤ', 'بھاو', 'بھاء', 'منڈی کے ریٹ', 'منڈی کا ریٹ', 'منڈی کے بھاؤ',
      'rate', 'price', 'prices', 'bhao', 'bhav', 'market rate', 'market price', 'mandi rate'],
  // longer than 'فصل' alone, so "فصل کا مشورہ" opens advisory, not the listings
  VoiceIntent.cropHub: ['مشورہ', 'مشورے', 'دیکھ بھال', 'فصل کا مشورہ', 'فصل کی دیکھ بھال', 'زرعی مشورہ',
      'advisory', 'crop advisory', 'crop hub', 'mashwara'],
  // the plan screen only: "گندم کی بوائی کب کریں" is a question and stays with Zarai Madad's FAQ
  VoiceIntent.planting: ['بوائی کا منصوبہ', 'بیجائی کا منصوبہ', 'کاشت کا منصوبہ', 'planting plan', 'sowing plan'],
  VoiceIntent.addCrop: ['نئی فصل', 'فصل شامل', 'فصل لگائی', 'فصل درج', 'نویں فصل', 'add crop', 'new crop'],
  VoiceIntent.negotiations: ['بات چیت', 'مذاکرات', 'سودے بازی', 'negotiation', 'negotiations', 'baat cheet'],
  VoiceIntent.orders: ['آرڈر', 'آرڈرز', 'آڈر', 'order', 'orders'],
  VoiceIntent.bids: ['بولیاں', 'میری بولی', 'bids', 'my bids', 'boli'],
  VoiceIntent.reelsSearch: ['تلاش', 'ویڈیو تلاش', 'ریلز تلاش', 'ویڈیو ڈھونڈو', 'search video', 'explore'],
  VoiceIntent.uploadReel: ['اپلوڈ', 'اپ لوڈ', 'ویڈیو اپلوڈ', 'ویڈیو بناؤ', 'upload', 'upload video'],
  VoiceIntent.back: ['واپس', 'پیچھے جاؤ', 'پچھے', 'back', 'go back', 'wapas'],
  VoiceIntent.logout: ['لاگ آؤٹ', 'لاگ اؤٹ', 'logout', 'log out', 'sign out'],
  VoiceIntent.guide: ['رہنمائی', 'میں کہاں ہوں', 'یہاں کیا ہے', 'کیا بولوں', 'کیا کہوں', 'میں کتھے آں', 'ایتھے کی اے',
      'guide', 'where am i', 'what can i say', 'kahan hoon'],
};

/// Commands the farmer shell handles; the buyer shell has its own set.
const farmerIntents = {
  VoiceIntent.home, VoiceIntent.soil, VoiceIntent.disease, VoiceIntent.aiHelp, VoiceIntent.profile,
  VoiceIntent.marketplace, VoiceIntent.crop, VoiceIntent.insights, VoiceIntent.reels, VoiceIntent.cropHub,
  VoiceIntent.planting, VoiceIntent.addCrop, VoiceIntent.negotiations, VoiceIntent.orders,
  VoiceIntent.reelsSearch, VoiceIntent.uploadReel, VoiceIntent.back, VoiceIntent.logout, VoiceIntent.guide,
};
const buyerIntents = {
  VoiceIntent.home, VoiceIntent.marketplace, VoiceIntent.negotiations, VoiceIntent.bids, VoiceIntent.profile,
  VoiceIntent.insights, VoiceIntent.back, VoiceIntent.logout, VoiceIntent.guide,
};

final _neverFuzzy = {
  'میری', 'میرے', 'قسمت', 'پیچھے', 'بیچھے', 'بیچے', 'بیجنا', 'بیجنی', 'بیجنے', 'بیجو', 'کنی',
  // English words one letter from a keyword (home, sell, pest, rate, price, crop)
  'some', 'come', 'tell', 'well', 'self', 'best', 'rest', 'late', 'date', 'rice', 'drop',
}.map(normalizeVoiceText).toSet();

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

VoiceIntent? matchIntent(String transcript, {Set<VoiceIntent>? allowed}) =>
    matchIntentDetailed(transcript, allowed: allowed)?.intent;

/// [allowed]: only these commands can match (the current screen's commands);
/// fewer candidates means fewer wrong screens.
IntentMatch? matchIntentDetailed(String transcript, {Set<VoiceIntent>? allowed}) {
  final text = normalizeVoiceText(transcript);
  final tokens = text.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
  IntentMatch? best;
  var bestScore = 0;
  _keywords.forEach((intent, words) {
    if (allowed != null && !allowed.contains(intent)) return;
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
