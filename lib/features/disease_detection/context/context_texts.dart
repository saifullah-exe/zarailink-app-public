// ============================================================================
// context_texts.dart
// Fixed-text (template) version of the weather card, in English and Urdu.
// Used offline, and whenever the backend's LLM text is not available.
// The LLM, when online, rewrites the same facts more naturally; it never adds
// or changes a disease.
// ============================================================================

import 'disease_rules.dart';
import 'weather_features.dart';

class ContextTexts {
  final String weather;
  final String? fit; // only for a named diagnosis
  final String? risk; // only for Healthy / Not sure
  final String? spray; // only for a named diagnosis

  const ContextTexts({required this.weather, this.fit, this.risk, this.spray});

  Map<String, String?> toJson() =>
      {'weather_summary': weather, 'fit_text': fit, 'risk_text': risk, 'spray_text': spray};

  /// Builds from a backend reply, falling back field by field to [fallback].
  factory ContextTexts.fromJson(Map<String, dynamic>? j, ContextTexts fallback) {
    String? pick(String k, String? fb) {
      final v = j?[k];
      return (v is String && v.trim().isNotEmpty && fb != null) ? v.trim() : fb;
    }

    return ContextTexts(
      weather: pick('weather_summary', fallback.weather) ?? fallback.weather,
      fit: pick('fit_text', fallback.fit),
      risk: pick('risk_text', fallback.risk),
      spray: pick('spray_text', fallback.spray),
    );
  }
}

String _n(double x) => x.isNaN ? '-' : x.round().toString();

String weatherSummary(WeatherFeatures f, String lang) {
  final t = _n(f['temp_mean_7d']), tmin = _n(f['tmin_daily_mean_7d']);
  final tmax = _n(f['tmax_daily_mean_7d']), humid = _n(f['rh90_hours_7d']);
  final rd = f['rain_days_7d'], mm = f['rain_mm_7d'];
  final noRain = rd.isNaN || rd == 0;
  if (lang == 'ur') {
    final rain = noRain ? 'بارش نہیں ہوئی' : '${_n(rd)} دن بارش (${_n(mm)} ملی میٹر)';
    return 'پچھلے 7 دن: اوسط درجہ حرارت $t°C (راتیں $tmin°C، دن $tmax°C)، '
        '$humid گھنٹے بہت زیادہ نمی، $rain۔';
  }
  final rain = noRain ? 'no rain' : 'rain on ${_n(rd)} day(s) (${_n(mm)} mm)';
  return 'Last 7 days: average $t°C (nights $tmin°C, days $tmax°C), '
      'very humid for $humid hours, $rain.';
}

String? fitText(Verdict? v, String lang) {
  if (v == null) return null;
  final name = v.entry.name(lang);
  final why = v.why(lang) ?? '';
  if (lang == 'ur') {
    return switch (v.fit) {
      WeatherFit.supports => 'موسم $name کے مطابق ہے۔ $why',
      WeatherFit.against =>
        'اس وقت موسم $name کے لیے سازگار نہیں۔ $why نتیجے پر شک ہو تو کسی ماہر سے تصدیق کریں۔',
      WeatherFit.neutral => 'پچھلے ہفتے کا موسم $name کے نہ حق میں ہے نہ خلاف۔',
      WeatherFit.noLink => '$name پر موسم کا خاص اثر نہیں؛ علاج کی ہدایات پر عمل کریں۔',
    };
  }
  return switch (v.fit) {
    WeatherFit.supports => 'The weather fits $name. $why',
    WeatherFit.against =>
      'The weather does not favour $name right now. $why If you are unsure about the result, confirm with an expert.',
    WeatherFit.neutral => "Last week's weather neither favours nor rules out $name.",
    WeatherFit.noLink => 'Weather has little effect on $name; follow the treatment advice.',
  };
}

String riskText(List<RuleEntry> risks, {required bool unsure, required String lang}) {
  final parts = <String>[];
  if (unsure) {
    parts.add(lang == 'ur'
        ? 'تصویر سے بیماری کا نام واضح نہیں ہوا، اس لیے موسم کو کسی بیماری سے نہیں ملایا گیا۔'
        : 'The photo was not clear enough to name a disease, so the weather is not matched to one.');
  }
  if (risks.isEmpty) {
    parts.add(lang == 'ur'
        ? 'پچھلے ہفتے کا موسم اس فصل کی جانچی گئی بیماریوں کے لیے سازگار نہیں تھا۔'
        : "Last week's weather did not favour any of the problems we check for this crop.");
  } else {
    final names = risks.map((e) => e.name(lang)).join(lang == 'ur' ? '، ' : ', ');
    parts.add(lang == 'ur'
        ? 'خبردار: اس ہفتے کا موسم $names کے لیے سازگار ہے۔ 3-4 دن بعد فصل دوبارہ دیکھیں۔'
        : "Watch out: this week's weather favours $names. Check your crop again in 3-4 days.");
  }
  return parts.join(' ');
}

String _when(DateTime hour, DateTime now, String lang) {
  final sameDay = hour.year == now.year && hour.month == now.month && hour.day == now.day;
  final h12 = hour.hour % 12 == 0 ? 12 : hour.hour % 12;
  if (lang == 'ur') {
    final part = hour.hour < 12 ? 'صبح' : (hour.hour < 16 ? 'دوپہر' : 'شام');
    return '${sameDay ? 'آج' : 'کل'} $part $h12 بجے';
  }
  return '${sameDay ? 'today' : 'tomorrow'} $h12 ${hour.hour < 12 ? 'am' : 'pm'}';
}

String? sprayText(SprayAdvice a, SpraySettings s, DateTime now, String lang) {
  final rf = s.rainFreeHours.round(), wind = s.windMaxKmh.round(), heat = s.tempMaxC.round();
  final ur = lang == 'ur';
  switch (a.status) {
    case SprayStatus.unknown:
      return null;
    case SprayStatus.now:
      return ur
          ? 'ابھی اسپرے کا اچھا وقت ہے: ہوا کم ہے اور $rf گھنٹے بارش متوقع نہیں۔ دوا کے لیبل پر عمل کریں۔'
          : 'Good time to spray now: low wind and no rain expected for $rf hours. Follow the product label.';
    case SprayStatus.later:
      final w = _when(a.bestHour!, now, lang);
      return ur
          ? 'اسپرے کا بہترین وقت: $w (ہوا کم، اس کے بعد $rf گھنٹے بارش نہیں)۔ دوا کے لیبل پر عمل کریں۔'
          : 'Best time to spray: $w (low wind, no rain for $rf hours after). Follow the product label.';
    case SprayStatus.noWindow:
      switch (a.blocker) {
        case 'wind':
          return ur
              ? 'اگلے 24 گھنٹوں میں ہوا بہت تیز ہے ($wind کلومیٹر فی گھنٹہ سے زیادہ)، اسپرے اُڑ جائے گا۔ ہوا تھمنے کا انتظار کریں۔'
              : 'Too windy in the next 24 hours (over $wind km/h); spray would drift. Wait for calmer weather.';
        case 'heat':
          return ur
              ? 'دن میں بہت گرمی ہے ($heat°C سے زیادہ)؛ صبح سویرے یا شام کو اسپرے کریں۔'
              : 'Too hot in the daytime (over $heat°C); spray early in the morning or in the evening.';
        default:
          final inH = a.hoursToRain == null ? '' : a.hoursToRain!.round().toString();
          return ur
              ? 'اگلے 24 گھنٹوں میں اسپرے کا اچھا وقت نہیں: ${inH.isEmpty ? '' : '$inH گھنٹے میں '}بارش متوقع ہے۔ بارش گزرنے کا انتظار کریں۔'
              : 'No good time to spray in the next 24 hours: rain expected${inH.isEmpty ? '' : ' in about $inH hours'}. Wait until it has passed.';
      }
  }
}

String ageNote(double ageHours, String lang) {
  if (ageHours < 3) return '';
  final h = ageHours.round();
  final ago = h < 48 ? (lang == 'ur' ? '$h گھنٹے پہلے' : '$h hours ago')
      : (lang == 'ur' ? '${(h / 24).round()} دن پہلے' : '${(h / 24).round()} days ago');
  return lang == 'ur'
      ? 'موسم کا ڈیٹا $ago محفوظ کیا گیا (آف لائن)۔'
      : 'Weather data saved $ago (offline).';
}
