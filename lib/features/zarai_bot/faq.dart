import '../../core/voice/intent_router.dart' show isWithinOneEdit, normalizeVoiceText;

/// FAQ sections (SDS Module 13 FR13.2: "organised by topic").
enum FaqTopic { crops, pests, soilWeather, market, app }

/// One question in the farming / app-help FAQ (SDS Module 13 FE-2).
class FaqEntry {
  /// Short stable name for logs and tests, e.g. 'wheat_irrigation'.
  final String id;
  final String questionUr, questionEn, answerUr, answerEn;

  /// Words a farmer is likely to say; matched after normalizeVoiceText.
  final List<String> keywords;
  final FaqTopic topic;
  const FaqEntry(
    this.id,
    this.questionUr,
    this.questionEn,
    this.answerUr,
    this.answerEn,
    this.keywords, {
    required this.topic,
  });
}

const faqEntries = <FaqEntry>[
  FaqEntry(
    'wheat_irrigation',
    'گندم کو پہلا پانی کب لگانا چاہیے؟',
    'When should wheat get its first irrigation?',
    'عام طور پر گندم کو پہلا پانی بوائی کے تقریباً 20 سے 25 دن بعد دیا جاتا ہے۔ اس کے بعد شاخیں نکلنے، سٹہ نکلنے، پھول اور دانہ بننے کے وقت پانی خاص طور پر ضروری ہے۔ زمین اور موسم کے مطابق مقامی ماہرِ زراعت سے مشورہ کریں۔',
    'Wheat usually gets its first irrigation about 20–25 days after sowing. Water is then most important at tillering, booting, flowering and grain filling. Check with your local agriculture officer for your soil and weather.',
    ['پانی', 'آبپاشی', 'سیراب', 'گندم', 'کنک'],
    topic: FaqTopic.crops,
  ),
  FaqEntry(
    'wheat_sowing',
    'گندم کی بوائی کا بہترین وقت کیا ہے؟',
    'What is the best time to sow wheat?',
    'پنجاب کے نہری علاقوں میں گندم کی بوائی عموماً نومبر کے مہینے میں بہتر رہتی ہے۔ دیر سے بوائی کرنے پر پیداوار کم ہو سکتی ہے۔ اپنے علاقے کی تجویز کردہ قسم اور وقت محکمہ زراعت سے معلوم کریں۔',
    'In the canal-irrigated areas of Punjab, wheat is usually best sown in November; late sowing can lower the yield. Ask the Agriculture Department for the recommended variety and date for your area.',
    ['بوائی', 'کاشت', 'بیج', 'گندم', 'کنک', 'sow', 'sowing', 'seed', 'buwai'],
    topic: FaqTopic.crops,
  ),
  FaqEntry(
    'wheat_fertilizer',
    'گندم کو کھاد کتنی اور کب ڈالنی ہے؟',
    'How much fertilizer should wheat get, and when?',
    'فاسفورس والی کھاد (جیسے ڈی اے پی) عموماً بوائی کے وقت ڈالی جاتی ہے اور نائٹروجن (یوریا) کو حصوں میں پہلے اور دوسرے پانی کے ساتھ۔ صحیح مقدار کے لیے پہلے مٹی کا ٹیسٹ کروائیں — ایپ میں مٹی کا تجزیہ بھی دیکھیں۔',
    'Phosphorus fertilizer (such as DAP) is usually applied at sowing, and nitrogen (urea) in split doses with the first and second irrigation. Get a soil test first for the right amounts — see Soil Analysis in the app.',
    ['کھاد', 'یوریا', 'ڈی اے پی', 'ڈالنی', 'پاؤنی'],
    topic: FaqTopic.crops,
  ),
  FaqEntry(
    'yellow_rust',
    'گندم پر پیلی کنگی (زرد زنگ) ہو تو کیا کریں؟',
    'What should I do about yellow rust on wheat?',
    'پیلی کنگی میں پتوں پر پیلے رنگ کی دھاریاں اور پاؤڈر نظر آتا ہے، خاص طور پر ٹھنڈے اور نم موسم میں۔ متاثرہ کھیت کی جلد پہچان کریں، اگلی بار بیماری کے خلاف مزاحم قسم کاشت کریں، اور سپرے کے لیے محکمہ زراعت کی تجویز کردہ پھپھوند کش دوا استعمال کریں۔ ایپ میں بیماری کی پہچان سے تصویر لے کر جانچ کریں۔',
    'Yellow rust shows yellow stripes of powder on the leaves, especially in cool, damp weather. Spot it early, grow a resistant variety next season, and spray only a fungicide recommended by the Agriculture Department. Use Disease Detection in the app to check a photo.',
    ['کنگی', 'زنگ', 'رسٹ', 'پیلی', 'دھاریاں', 'دھبے'],
    topic: FaqTopic.pests,
  ),
  FaqEntry(
    'aphids',
    'گندم پر سست تیلا (ایفڈ) آ جائے تو کیا کریں؟',
    'What should I do about aphids on wheat?',
    'سست تیلا چھوٹے سبز یا کالے کیڑے ہوتے ہیں جو پتوں اور سٹوں کا رس چوستے ہیں۔ تھوڑی تعداد میں فائدہ مند کیڑے انہیں قابو کر لیتے ہیں، اس لیے صرف زیادہ حملے کی صورت میں ماہر کے مشورے سے سپرے کریں۔',
    'Aphids are small green or black insects that suck sap from leaves and ears. Natural enemies often keep small numbers in check, so spray only on a heavy attack and on expert advice.',
    ['تیلا', 'ایفڈ', 'کیڑے', 'کیڑا', 'سست'],
    topic: FaqTopic.pests,
  ),
  FaqEntry(
    'pink_bollworm',
    'کپاس پر گلابی سنڈی کا حملہ ہو تو کیا کریں؟',
    'What should I do about pink bollworm on cotton?',
    'گلابی سنڈی ٹینڈوں کے اندر نقصان کرتی ہے۔ فیرومون ٹریپ لگا کر حملے پر نظر رکھیں، پچھلی فصل کی چھڑیاں اور گرے ہوئے ٹینڈے تلف کریں، اور سپرے محکمہ زراعت کی ہدایت کے مطابق کریں۔',
    'Pink bollworm damages cotton from inside the bolls. Monitor it with pheromone traps, destroy last season\'s cotton sticks and fallen bolls, and spray as the Agriculture Department advises.',
    ['سنڈی', 'کپاس', 'کپاہ', 'گلابی', 'ٹینڈے', 'حملہ'],
    topic: FaqTopic.pests,
  ),
  FaqEntry(
    'soil_test',
    'مٹی کا ٹیسٹ کیسے اور کب کروائیں؟',
    'How and when should I get my soil tested?',
    'بوائی سے پہلے کھیت کے کئی حصوں سے تقریباً چھ انچ گہرائی تک مٹی لیں، اسے ملا کر ایک نمونہ بنائیں اور قریبی مٹی ٹیسٹنگ لیبارٹری بھیجیں۔ ہر دو تین سال بعد ٹیسٹ کروانا مفید ہے۔',
    'Before sowing, take soil from several spots in the field to about six inches deep, mix it into one sample and send it to the nearest soil-testing laboratory. Testing every two or three years is useful.',
    ['مٹی', 'ٹیسٹ', 'جانچ', 'نمونہ', 'لیبارٹری', 'زمین'],
    topic: FaqTopic.soilWeather,
  ),
  FaqEntry(
    'weather',
    'اس ہفتے بارش ہو گی؟ موسم کہاں دیکھوں؟',
    'Will it rain this week? Where do I see the weather?',
    'موسم کی پیشگوئی ایپ کی ہوم اسکرین پر موسم والے حصے میں دیکھیں۔ تیز بارش کی پیشگوئی ہو تو آبپاشی روک دیں اور کٹی ہوئی فصل محفوظ جگہ رکھیں۔',
    'See the forecast in the weather card on the app\'s Home screen. If heavy rain is forecast, hold off irrigation and keep harvested crop under cover.',
    ['بارش', 'موسم', 'مینہ', 'بادل', 'پیشگوئی', 'weather', 'rain', 'forecast', 'mausam', 'barish'],
    topic: FaqTopic.soilWeather,
  ),
  FaqEntry(
    'sell_crop',
    'ایپ پر اپنی فصل کیسے بیچوں؟',
    'How do I sell my crop in the app?',
    'منڈی میں جا کر "فروخت" پر دبائیں، پھر "نئی لسٹنگ بنائیں"۔ آپ فارم لکھ کر بھر سکتے ہیں یا "بول کر فارم بھریں" دبا کر بولیں، مثلاً: پچاس من گندم، کم از کم قیمت تین ہزار روپے فی من۔',
    'Open the Mandi, tap Sell, then Create New Listing. Fill in the form, or tap "Fill by speaking" and say, for example: 50 maund wheat, minimum price 3000 rupees per maund.',
    ['بیچوں', 'بیچنی', 'بیچنا', 'فروخت', 'ویچنی', 'لسٹنگ', 'منڈی'],
    topic: FaqTopic.market,
  ),
  FaqEntry(
    'zaraiagent',
    'زرعی ایجنٹ (ZaraiAgent) کیا کرتا ہے؟',
    'What does ZaraiAgent do?',
    'ZaraiAgent آپ کی طرف سے خریداروں سے سودا کرتا ہے۔ آپ کم از کم قیمت اور آخری تاریخ بتاتے ہیں؛ اس سے کم بولیاں خودبخود رد ہو جاتی ہیں اور آپ کی مانگی گئی قیمت پر بولی خودبخود قبول ہو جاتی ہے۔ اگر آپ ہر بولی کا جواب خود دینا چاہیں تو لسٹنگ بناتے وقت "ہر بولی کا جواب خود دیں" چنیں۔ ہر پیشکش آپ بات چیت میں سن بھی سکتے ہیں۔',
    'ZaraiAgent negotiates with buyers for you. You set a minimum price and a deadline; lower bids are rejected and bids at your asking price are accepted automatically. You can also listen to each offer in the chat.',
    ['ایجنٹ', 'زرعی', 'سودا', 'خودکار', 'بولی'],
    topic: FaqTopic.market,
  ),
  FaqEntry(
    'disease_scan',
    'فصل کی بیماری کیسے پہچانوں؟',
    'How do I identify a crop disease?',
    'نیچے "بیماری" پر جائیں، فصل منتخب کریں اور متاثرہ پتے کی صاف تصویر لیں — تقریباً ایک بالشت (15 سینٹی میٹر) فاصلے سے، دن کی اچھی روشنی میں۔ طریقہ جاننے کے لیے "اچھی تصویر لینے کی ہدایات دیکھیں" دبائیں۔ جانچ فون پر ہی ہوتی ہے، انٹرنیٹ کی ضرورت نہیں۔',
    'Go to Disease at the bottom, choose the crop and take a clear photo of an affected leaf — about 15 cm away, in good light. Tap "How to take a good photo" for step-by-step help. The check runs on your phone, so no internet is needed.',
    ['بیماری', 'پہچان', 'تصویر', 'اسکین', 'پتے'],
    topic: FaqTopic.pests,
  ),
  // App help: account, features and orders, so ZaraiDost can answer them offline too (FR13.4).
  FaqEntry(
    'login_otp',
    'او ٹی پی کوڈ نہیں آ رہا یا لاگ اِن نہیں ہو رہا؟',
    'The OTP code is not coming, or I cannot log in?',
    'نمبر 03 سے شروع کر کے پورا لکھیں اور سگنل چیک کریں۔ کوڈ آنے میں ایک دو منٹ لگ سکتے ہیں؛ وقت پورا ہونے پر "کوڈ دوبارہ بھیجیں" دبائیں۔ خریدار اپنے پاس ورڈ سے لاگ اِن کرتے ہیں۔ پھر بھی مسئلہ ہو تو پروفائل میں "مدد اور رابطہ" سے کال بیک کی درخواست کریں۔',
    'Enter the full number starting with 03 and check your signal. The code can take a minute or two; when the timer ends, tap Resend. Buyers log in with their password. If it still does not work, ask for a call back from Help & Support in your Profile.',
    ['او ٹی پی', 'کوڈ', 'لاگ ان', 'لاگ اِن', 'otp', 'login', 'log in', 'code'],
    topic: FaqTopic.app,
  ),
  FaqEntry(
    'change_language',
    'ایپ کی زبان اردو یا انگریزی کیسے کروں؟',
    'How do I switch the app between Urdu and English?',
    'نیچے "پروفائل" کھولیں، "اکاؤنٹ کی ترتیبات" میں "زبان" دبائیں۔ ایپ فوراً اردو سے انگریزی یا انگریزی سے اردو میں بدل جائے گی اور اگلی بار بھی یہی زبان رہے گی۔',
    'Open Profile at the bottom and tap Language under Account settings. The app switches between Urdu and English at once and remembers your choice.',
    ['زبان', 'انگریزی', 'انگلش', 'language', 'english', 'urdu', 'zaban'],
    topic: FaqTopic.app,
  ),
  FaqEntry(
    'voice_help',
    'مائیک یا آواز سے حکم کام نہیں کر رہا؟',
    'The microphone or voice commands are not working?',
    'پہلی بار مائیک دبانے پر ایپ کو مائیک کی اجازت دیں (فون کی سیٹنگز ← ایپس ← زرعی لنک ← اجازتیں)۔ فون منہ کے قریب رکھ کر صاف اور آہستہ بولیں، اور بولنے کے بعد دوبارہ دبا کر روکیں۔ پوری بات سمجھنے کے لیے انٹرنیٹ چاہیے؛ انٹرنیٹ کے بغیر صرف چند عام حکم چلتے ہیں۔',
    'The first time you tap the mic, allow microphone access (phone Settings → Apps → ZaraiLink → Permissions). Hold the phone near your mouth, speak clearly, and tap again to stop. Full sentences need internet; without it only a few common commands work.',
    ['مائیک', 'مائک', 'آواز', 'mic', 'microphone', 'voice', 'awaz'],
    topic: FaqTopic.app,
  ),
  FaqEntry(
    'order_status',
    'میرے سودے یا آرڈر کی صورتحال کہاں دیکھوں؟',
    'Where do I see the status of my deal or order?',
    'منڈی میں "آرڈرز" کھولیں۔ ہر سودے پر اس کی حالت لکھی ہوتی ہے: طے شدہ، اٹھانے کے لیے تیار، اٹھا لیا گیا یا مکمل۔ سودا طے ہونے پر دونوں فریقوں کو ایک دوسرے کا رابطہ نمبر دکھایا جاتا ہے۔ زرعی دوست سے بھی پوچھ سکتے ہیں: "میرے سودے کی کیا صورتحال ہے؟"',
    'Open Orders in the Mandi. Each deal shows its status: confirmed, ready for pickup, picked up or completed. Once a deal is confirmed, both sides see each other\'s phone number. You can also ask ZaraiDost: "What is the status of my deal?"',
    ['آرڈر', 'سودے', 'صورتحال', 'order', 'orders', 'deal status', 'status'],
    topic: FaqTopic.market,
  ),
  FaqEntry(
    'payment',
    'سودے کی ادائیگی ایپ میں ہوتی ہے؟',
    'Is the payment for a deal made in the app?',
    'نہیں، زرعی لنک رقم وصول یا ادا نہیں کرتا۔ سودا طے ہونے پر آپ خریدار سے براہ راست رابطہ کر کے ادائیگی اور مال اٹھانے کا وقت طے کرتے ہیں۔ پوری رقم ملنے سے پہلے مال حوالے نہ کریں۔',
    'No, ZaraiLink does not collect or pay money. Once a deal is confirmed you contact the buyer directly to settle the payment and pickup. Do not hand over the crop before you are paid in full.',
    ['ادائیگی', 'پیسے', 'رقم', 'payment', 'pay', 'paisay', 'raqam'],
    topic: FaqTopic.market,
  ),
  FaqEntry(
    'report_problem',
    'ایپ میں خرابی کی شکایت یا ٹیم سے رابطہ کیسے کروں؟',
    'How do I report a problem or contact the ZaraiLink team?',
    'پروفائل میں "مدد اور رابطہ" کھولیں۔ "رائے یا خرابی بھیجیں" سے مسئلہ لکھیں یا بول کر بتائیں، چاہیں تو اسکرین کی تصویر بھی لگائیں۔ "کال بیک کی درخواست" سے ٹیم آپ کو فون کرے گی (پیر سے ہفتہ، صبح 9 سے شام 5 بجے)۔ انٹرنیٹ نہ ہو تو درخواست محفوظ ہو جاتی ہے اور بعد میں خود بھیج دی جاتی ہے۔',
    'Open Help & Support in your Profile. Use Send feedback to describe the problem in writing or by voice, with a screenshot if you like. Use Request a call back and the team will phone you (Monday to Saturday, 9 AM to 5 PM). Without internet, your request is saved and sent automatically later.',
    ['شکایت', 'خرابی', 'رابطہ', 'کال بیک', 'complaint', 'support', 'feedback', 'callback', 'call back', 'bug'],
    topic: FaqTopic.app,
  ),
];

/// Best FAQ for a typed or spoken question, or null when nothing fits well.
FaqEntry? matchFaq(String question) {
  final text = normalizeVoiceText(question);
  final tokens = text.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
  FaqEntry? best;
  var bestScore = 0;
  for (final e in faqEntries) {
    var score = 0;
    for (final w in e.keywords) {
      final k = normalizeVoiceText(w);
      if (text.contains(k)) {
        score += 2 * k.length;
      } else if (k.length >= 4 && tokens.any((t) => isWithinOneEdit(t, k))) {
        score += k.length;
      }
    }
    if (score > bestScore) {
      bestScore = score;
      best = e;
    }
  }
  // ponytail: fixed threshold (one solid keyword); tune when real questions are logged
  return bestScore >= 6 ? best : null;
}

/// FAQ entries for the help centre's search box (FR13.2), in [topic] when
/// given. Every word typed must appear in the entry (either language; a
/// one-letter slip is allowed in longer words). The entry [matchFaq] picks
/// for the whole sentence comes first.
List<FaqEntry> searchFaq(String query, {FaqTopic? topic}) {
  final pool = [
    for (final e in faqEntries)
      if (topic == null || e.topic == topic) e,
  ];
  final text = normalizeVoiceText(query).trim();
  if (text.isEmpty) return pool;
  final words = text.split(RegExp(r'\s+')).where((w) => w.length >= 2).toList();
  bool hit(FaqEntry e) {
    final hay = normalizeVoiceText([e.questionUr, e.questionEn, e.answerUr, e.answerEn, ...e.keywords].join(' '));
    final tokens = hay.split(RegExp(r'\s+'));
    return words.every((w) => hay.contains(w) || (w.length >= 4 && tokens.any((t) => isWithinOneEdit(t, w))));
  }

  final best = matchFaq(query);
  return [
    if (best != null && pool.contains(best)) best,
    for (final e in pool)
      if (e != best && hit(e)) e,
  ];
}
