import '../../core/voice/intent_router.dart' show isWithinOneEdit, normalizeVoiceText;

/// One question in the farming / app-help FAQ (SDS Module 13 FE-2).
class FaqEntry {
  /// Short stable name for logs and tests, e.g. 'wheat_irrigation'.
  final String id;
  final String questionUr, questionEn, answerUr, answerEn;

  /// Words a farmer is likely to say; matched after normalizeVoiceText.
  final List<String> keywords;
  const FaqEntry(this.id, this.questionUr, this.questionEn, this.answerUr, this.answerEn, this.keywords);
}

const faqEntries = <FaqEntry>[
  FaqEntry(
    'wheat_irrigation',
    'گندم کو پہلا پانی کب لگانا چاہیے؟',
    'When should wheat get its first irrigation?',
    'عام طور پر گندم کو پہلا پانی بوائی کے تقریباً 20 سے 25 دن بعد دیا جاتا ہے۔ اس کے بعد شاخیں نکلنے، سٹہ نکلنے، پھول اور دانہ بننے کے وقت پانی خاص طور پر ضروری ہے۔ زمین اور موسم کے مطابق مقامی ماہرِ زراعت سے مشورہ کریں۔',
    'Wheat usually gets its first irrigation about 20–25 days after sowing. Water is then most important at tillering, booting, flowering and grain filling. Check with your local agriculture officer for your soil and weather.',
    ['پانی', 'آبپاشی', 'سیراب', 'گندم', 'کنک'],
  ),
  FaqEntry(
    'wheat_sowing',
    'گندم کی بوائی کا بہترین وقت کیا ہے؟',
    'What is the best time to sow wheat?',
    'پنجاب کے نہری علاقوں میں گندم کی بوائی عموماً نومبر کے مہینے میں بہتر رہتی ہے۔ دیر سے بوائی کرنے پر پیداوار کم ہو سکتی ہے۔ اپنے علاقے کی تجویز کردہ قسم اور وقت محکمہ زراعت سے معلوم کریں۔',
    'In the canal-irrigated areas of Punjab, wheat is usually best sown in November; late sowing can lower the yield. Ask the Agriculture Department for the recommended variety and date for your area.',
    ['بوائی', 'کاشت', 'بیج', 'گندم', 'کنک', 'sow', 'sowing', 'seed', 'buwai'],
  ),
  FaqEntry(
    'wheat_fertilizer',
    'گندم کو کھاد کتنی اور کب ڈالنی ہے؟',
    'How much fertilizer should wheat get, and when?',
    'فاسفورس والی کھاد (جیسے ڈی اے پی) عموماً بوائی کے وقت ڈالی جاتی ہے اور نائٹروجن (یوریا) کو حصوں میں پہلے اور دوسرے پانی کے ساتھ۔ صحیح مقدار کے لیے پہلے مٹی کا ٹیسٹ کروائیں — ایپ میں مٹی کا تجزیہ بھی دیکھیں۔',
    'Phosphorus fertilizer (such as DAP) is usually applied at sowing, and nitrogen (urea) in split doses with the first and second irrigation. Get a soil test first for the right amounts — see Soil Analysis in the app.',
    ['کھاد', 'یوریا', 'ڈی اے پی', 'ڈالنی', 'پاؤنی'],
  ),
  FaqEntry(
    'yellow_rust',
    'گندم پر پیلی کنگی (زرد زنگ) ہو تو کیا کریں؟',
    'What should I do about yellow rust on wheat?',
    'پیلی کنگی میں پتوں پر پیلے رنگ کی دھاریاں اور پاؤڈر نظر آتا ہے، خاص طور پر ٹھنڈے اور نم موسم میں۔ متاثرہ کھیت کی جلد پہچان کریں، اگلی بار بیماری کے خلاف مزاحم قسم کاشت کریں، اور سپرے کے لیے محکمہ زراعت کی تجویز کردہ پھپھوند کش دوا استعمال کریں۔ ایپ میں بیماری کی پہچان سے تصویر لے کر جانچ کریں۔',
    'Yellow rust shows yellow stripes of powder on the leaves, especially in cool, damp weather. Spot it early, grow a resistant variety next season, and spray only a fungicide recommended by the Agriculture Department. Use Disease Detection in the app to check a photo.',
    ['کنگی', 'زنگ', 'رسٹ', 'پیلی', 'دھاریاں', 'دھبے'],
  ),
  FaqEntry(
    'aphids',
    'گندم پر سست تیلا (ایفڈ) آ جائے تو کیا کریں؟',
    'What should I do about aphids on wheat?',
    'سست تیلا چھوٹے سبز یا کالے کیڑے ہوتے ہیں جو پتوں اور سٹوں کا رس چوستے ہیں۔ تھوڑی تعداد میں فائدہ مند کیڑے انہیں قابو کر لیتے ہیں، اس لیے صرف زیادہ حملے کی صورت میں ماہر کے مشورے سے سپرے کریں۔',
    'Aphids are small green or black insects that suck sap from leaves and ears. Natural enemies often keep small numbers in check, so spray only on a heavy attack and on expert advice.',
    ['تیلا', 'ایفڈ', 'کیڑے', 'کیڑا', 'سست'],
  ),
  FaqEntry(
    'pink_bollworm',
    'کپاس پر گلابی سنڈی کا حملہ ہو تو کیا کریں؟',
    'What should I do about pink bollworm on cotton?',
    'گلابی سنڈی ٹینڈوں کے اندر نقصان کرتی ہے۔ فیرومون ٹریپ لگا کر حملے پر نظر رکھیں، پچھلی فصل کی چھڑیاں اور گرے ہوئے ٹینڈے تلف کریں، اور سپرے محکمہ زراعت کی ہدایت کے مطابق کریں۔',
    'Pink bollworm damages cotton from inside the bolls. Monitor it with pheromone traps, destroy last season\'s cotton sticks and fallen bolls, and spray as the Agriculture Department advises.',
    ['سنڈی', 'کپاس', 'کپاہ', 'گلابی', 'ٹینڈے', 'حملہ'],
  ),
  FaqEntry(
    'soil_test',
    'مٹی کا ٹیسٹ کیسے اور کب کروائیں؟',
    'How and when should I get my soil tested?',
    'بوائی سے پہلے کھیت کے کئی حصوں سے تقریباً چھ انچ گہرائی تک مٹی لیں، اسے ملا کر ایک نمونہ بنائیں اور قریبی مٹی ٹیسٹنگ لیبارٹری بھیجیں۔ ہر دو تین سال بعد ٹیسٹ کروانا مفید ہے۔',
    'Before sowing, take soil from several spots in the field to about six inches deep, mix it into one sample and send it to the nearest soil-testing laboratory. Testing every two or three years is useful.',
    ['مٹی', 'ٹیسٹ', 'جانچ', 'نمونہ', 'لیبارٹری', 'زمین'],
  ),
  FaqEntry(
    'weather',
    'اس ہفتے بارش ہو گی؟ موسم کہاں دیکھوں؟',
    'Will it rain this week? Where do I see the weather?',
    'موسم کی پیشگوئی ایپ کی ہوم اسکرین پر موسم والے حصے میں دیکھیں۔ تیز بارش کی پیشگوئی ہو تو آبپاشی روک دیں اور کٹی ہوئی فصل محفوظ جگہ رکھیں۔',
    'See the forecast in the weather card on the app\'s Home screen. If heavy rain is forecast, hold off irrigation and keep harvested crop under cover.',
    ['بارش', 'موسم', 'مینہ', 'بادل', 'پیشگوئی', 'weather', 'rain', 'forecast', 'mausam', 'barish'],
  ),
  FaqEntry(
    'sell_crop',
    'ایپ پر اپنی فصل کیسے بیچوں؟',
    'How do I sell my crop in the app?',
    'منڈی میں جا کر "فروخت" پر دبائیں، پھر "نئی لسٹنگ بنائیں"۔ آپ فارم لکھ کر بھر سکتے ہیں یا "بول کر فارم بھریں" دبا کر بولیں، مثلاً: پچاس من گندم، کم از کم قیمت تین ہزار روپے فی من۔',
    'Open the Mandi, tap Sell, then Create New Listing. Fill in the form, or tap "Fill by speaking" and say, for example: 50 maund wheat, minimum price 3000 rupees per maund.',
    ['بیچوں', 'بیچنی', 'بیچنا', 'فروخت', 'ویچنی', 'لسٹنگ', 'منڈی'],
  ),
  FaqEntry(
    'zaraiagent',
    'زرعی ایجنٹ (ZaraiAgent) کیا کرتا ہے؟',
    'What does ZaraiAgent do?',
    'ZaraiAgent آپ کی طرف سے خریداروں سے سودا کرتا ہے۔ آپ کم از کم قیمت اور آخری تاریخ بتاتے ہیں؛ اس سے کم بولیاں خودبخود رد ہو جاتی ہیں اور آپ کی مانگی گئی قیمت پر بولی خودبخود قبول ہو جاتی ہے۔ اگر آپ ہر بولی کا جواب خود دینا چاہیں تو لسٹنگ بناتے وقت "ہر بولی کا جواب خود دیں" چنیں۔ ہر پیشکش آپ بات چیت میں سن بھی سکتے ہیں۔',
    'ZaraiAgent negotiates with buyers for you. You set a minimum price and a deadline; lower bids are rejected and bids at your asking price are accepted automatically. You can also listen to each offer in the chat.',
    ['ایجنٹ', 'زرعی', 'سودا', 'خودکار', 'بولی'],
  ),
  FaqEntry(
    'disease_scan',
    'فصل کی بیماری کیسے پہچانوں؟',
    'How do I identify a crop disease?',
    'نیچے "بیماری" پر جائیں، فصل منتخب کریں اور متاثرہ پتے کی صاف تصویر لیں — تقریباً ایک بالشت (15 سینٹی میٹر) فاصلے سے، دن کی اچھی روشنی میں۔ طریقہ جاننے کے لیے "اچھی تصویر لینے کی ہدایات دیکھیں" دبائیں۔ جانچ فون پر ہی ہوتی ہے، انٹرنیٹ کی ضرورت نہیں۔',
    'Go to Disease at the bottom, choose the crop and take a clear photo of an affected leaf — about 15 cm away, in good light. Tap "How to take a good photo" for step-by-step help. The check runs on your phone, so no internet is needed.',
    ['بیماری', 'پہچان', 'تصویر', 'اسکین', 'پتے'],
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
