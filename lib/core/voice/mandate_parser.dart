import 'intent_router.dart' show isWithinOneEdit, normalizeVoiceText;

/// Turns a spoken (or STT-transcribed) Urdu / Punjabi-Shahmukhi trading phrase
/// into ZaraiAgent mandate fields, e.g. "کم از کم قیمت تین ہزار روپے فی من ہے".
/// Understands number words, digits (ASCII / Arabic-Indic), ڈیڑھ / ڈھائی / ساڑھے.
class MandateDraft {
  double? reservationPrice, preferredPrice, counterPrice; // rupees per [priceUnit]
  String? priceUnit; // 'maund' | 'kg' | 'ton'; null = not spoken
  double? quantityKg;
  double? minOrderKg;
  int? deadlineDays;
  double? minBuyerScore;
  String? crop;

  /// Price per maund (40 kg), assuming maund when no unit was spoken (mandi convention).
  double? perMaund(double? price) => price == null
      ? null
      : switch (priceUnit) { 'kg' => price * 40, 'ton' => price / 25, _ => price };

  bool get isEmpty =>
      reservationPrice == null &&
      preferredPrice == null &&
      counterPrice == null &&
      quantityKg == null &&
      minOrderKg == null &&
      deadlineDays == null &&
      minBuyerScore == null &&
      crop == null;

  @override
  String toString() => 'reserve=$reservationPrice preferred=$preferredPrice counter=$counterPrice '
      'unit=$priceUnit qtyKg=$quantityKg minOrderKg=$minOrderKg days=$deadlineDays '
      'score=$minBuyerScore crop=$crop';
}

const _units = {'من': 40.0, 'کلو': 1.0, 'کلوگرام': 1.0, 'ٹن': 1000.0};
const _money = {'روپے', 'روپئے', 'روپیہ', 'روپیے', 'روپی', 'rs', 'rupees'};
const _crops = {
  'گندم': 'wheat', 'کنک': 'wheat', 'مکئی': 'maize', 'چاول': 'rice', 'دھان': 'rice',
  'کپاس': 'cotton', 'کپاہ': 'cotton', 'آلو': 'potato', 'آلواں': 'potato', 'چول': 'rice',
  'ٹماٹر': 'tomato', 'پیاز': 'onion', 'گنا': 'sugarcane',
};

// Urdu 0-100 are irregular, so they are listed. Punjabi differs from Urdu on
// many words; the common ones are here, extend as recordings show gaps.
const _numberWords = <String, double>{
  'صفر': 0, 'ایک': 1, 'اک': 1, 'دو': 2, 'تین': 3, 'تن': 3, 'چار': 4, 'پانچ': 5, 'پنج': 5,
  'چھ': 6, 'چھے': 6, 'سات': 7, 'ست': 7, 'آٹھ': 8, 'اٹھ': 8, 'نو': 9, 'دس': 10,
  'گیارہ': 11, 'گیاراں': 11, 'بارہ': 12, 'بارہاں': 12, 'تیرہ': 13, 'تیراں': 13,
  'چودہ': 14, 'چوداں': 14, 'پندرہ': 15, 'پندراں': 15, 'سولہ': 16, 'سولاں': 16,
  'سترہ': 17, 'ستاراں': 17, 'اٹھارہ': 18, 'اٹھاراں': 18, 'انیس': 19, 'انیہہ': 19,
  'بیس': 20, 'ویہہ': 20, 'ویہ': 20, 'اکیس': 21, 'اکیہہ': 21, 'بائیس': 22, 'بائی': 22,
  'تئیس': 23, 'تیئس': 23, 'تیئی': 23, 'چوبیس': 24, 'چوبی': 24, 'پچیس': 25, 'پچیہ': 25,
  'پچیہاں': 25, 'چھبیس': 26, 'چھبی': 26, 'ستائیس': 27, 'ستائی': 27, 'اٹھائیس': 28,
  'اٹھائی': 28, 'انتیس': 29, 'انتی': 29, 'تیس': 30, 'تیہہ': 30, 'اکتیس': 31, 'بتیس': 32,
  'تینتیس': 33, 'چونتیس': 34, 'پینتیس': 35, 'چھتیس': 36, 'سینتیس': 37, 'اڑتیس': 38,
  'انتالیس': 39, 'چالیس': 40, 'چالی': 40, 'اکتالیس': 41, 'بیالیس': 42, 'تینتالیس': 43,
  'چوالیس': 44, 'پینتالیس': 45, 'چھیالیس': 46, 'سینتالیس': 47, 'اڑتالیس': 48, 'انچاس': 49,
  'پچاس': 50, 'پنجاہ': 50, 'اکاون': 51, 'باون': 52, 'ترپن': 53, 'چون': 54, 'چوّن': 54,
  'پچپن': 55, 'چھپن': 56, 'ستاون': 57, 'اٹھاون': 58, 'انسٹھ': 59, 'ساٹھ': 60, 'سٹھ': 60,
  'اکسٹھ': 61, 'باسٹھ': 62, 'تریسٹھ': 63, 'چونسٹھ': 64, 'پینسٹھ': 65, 'چھیاسٹھ': 66,
  'سڑسٹھ': 67, 'اڑسٹھ': 68, 'انہتر': 69, 'ستر': 70, 'اکہتر': 71, 'بہتر': 72, 'تہتر': 73,
  'چوہتر': 74, 'پچھتر': 75, 'چھہتر': 76, 'ستتر': 77, 'اٹھہتر': 78, 'اناسی': 79, 'اسی': 80,
  'اکیاسی': 81, 'بیاسی': 82, 'تراسی': 83, 'چوراسی': 84, 'پچاسی': 85, 'چھیاسی': 86,
  'ستاسی': 87, 'اٹھاسی': 88, 'نواسی': 89, 'نوے': 90, 'اکانوے': 91, 'بانوے': 92,
  'ترانوے': 93, 'چورانوے': 94, 'پچانوے': 95, 'چھیانوے': 96, 'ستانوے': 97, 'اٹھانوے': 98,
  'ننانوے': 99,
  'ڈیڑھ': 1.5, 'ڈھائی': 2.5, 'اڑھائی': 2.5, 'سوا': 1.25,
};
const _scales = {'سو': 100.0, 'ہزار': 1000.0, 'لاکھ': 100000.0, 'کروڑ': 10000000.0};

final _nw = {for (final e in _numberWords.entries) normalizeVoiceText(e.key): e.value};
final _sc = {for (final e in _scales.entries) normalizeVoiceText(e.key): e.value};
final _un = {for (final e in _units.entries) normalizeVoiceText(e.key): e.value};
final _mo = _money.map(normalizeVoiceText).toSet();
final _cr = {for (final e in _crops.entries) normalizeVoiceText(e.key): e.value};
final _half = normalizeVoiceText('ساڑھے');

/// One number in the token stream.
class _Num {
  final int start, end; // token range [start, end)
  final double value;
  _Num(this.start, this.end, this.value);
}

List<String> _tokens(String s) {
  s = s
      .replaceAllMapped(RegExp(r'(\d),(\d{3})'), (m) => '${m[1]}${m[2]}') // 3,000
      .replaceAllMapped(RegExp('[٠-٩۰-۹]'), (m) {
        final c = m[0]!.codeUnitAt(0);
        return '${c >= 0x06F0 ? c - 0x06F0 : c - 0x0660}';
      })
      .replaceAllMapped(RegExp(r'(\d)(\D)'), (m) => '${m[1]} ${m[2]}')
      .replaceAllMapped(RegExp(r'(\D)(\d)'), (m) => '${m[1]} ${m[2]}');
  return normalizeVoiceText(s).split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
}

List<_Num> _findNumbers(List<String> t) {
  final out = <_Num>[];
  var i = 0;
  while (i < t.length) {
    final start = i;
    double total = 0, cur = 0;
    var seen = false, half = false, lastWasScale = false;
    for (; i < t.length; i++) {
      final w = t[i];
      final digits = double.tryParse(w);
      if (digits != null) {
        if (seen && !lastWasScale) break; // two separate numbers side by side
        cur += digits;
        lastWasScale = false;
      } else if (w == _half) {
        if (seen) break;
        half = true;
        seen = true;
        continue;
      } else if (_nw.containsKey(w)) {
        // "تن" is both Punjabi 3 and (folded) ٹن ton: after a number or "فی" it is the unit
        if (_un.containsKey(w) && i > 0 && (_isNum(t[i - 1]) || _per.contains(t[i - 1]))) break;
        if (seen && !lastWasScale && !half) break;
        cur += _nw[w]! + (half ? 0.5 : 0);
        half = false;
        lastWasScale = false;
      } else if (_sc.containsKey(w) && (seen || cur > 0)) {
        final s = _sc[w]!;
        if (s == 100) {
          cur = (cur == 0 ? 1 : cur) * 100;
        } else {
          total += (cur == 0 ? 1 : cur) * s;
          cur = 0;
        }
        lastWasScale = true;
      } else if (_sc.containsKey(w) && !seen) {
        cur = _sc[w]!; // bare "سو" = 100
        lastWasScale = true;
      } else {
        break;
      }
      seen = true;
    }
    if (seen && i > start && (total + cur) > 0) {
      out.add(_Num(start, i, total + cur));
    } else if (i == start) {
      i++;
    }
  }
  return out;
}

bool _any(List<String> t, int from, int to, Set<String> words) {
  for (var i = from < 0 ? 0 : from; i < to && i < t.length; i++) {
    if (words.contains(t[i])) return true;
  }
  return false;
}

final _kwReserve = {'کم', 'گھٹ', 'گہٹ', 'ریزرو'}.map(normalizeVoiceText).toSet();
final _kwPreferred = {'ترجیحی', 'پسندیدہ', 'ٹارگٹ', 'ہدف'}.map(normalizeVoiceText).toSet();
final _kwCounter = {'کاؤنٹر', 'جوابی'}.map(normalizeVoiceText).toSet();
final _kwScore = {'سکور', 'اسکور', 'ریٹنگ'}.map(normalizeVoiceText).toSet();
final _kwLess = {'کم', 'گھٹ', 'گہٹ'}.map(normalizeVoiceText).toSet();
final _kwPrice = {'قیمت', 'ریٹ', 'بھاؤ', 'بھاو', 'بھاء', 'کاؤنٹر', 'ترجیحی'}.map(normalizeVoiceText).toSet();
final _days = {'دن', 'دنے', 'دناں', 'دنوں'}.map(normalizeVoiceText).toSet();
final _weeks = {'ہفتہ', 'ہفتے', 'ہفتوں'}.map(normalizeVoiceText).toSet();
final _per = {'فی', 'ہر'}.map(normalizeVoiceText).toSet();
final _unitName = {
  for (final e in {'من': 'maund', 'کلو': 'kg', 'کلوگرام': 'kg', 'ٹن': 'ton'}.entries)
    normalizeVoiceText(e.key): e.value,
};

// ── STT repair: merged words and one-letter misspellings ────────────────
// Whisper output for this vocabulary is often "فیمن" (فی من), "پنجامن" (پنجاہ من),
// "پاچ" (پانچ), "گندوم" (گندم), "سقور" (سکور). Repairs only touch words the
// parser does not already know.

bool _isNum(String w) => _nw.containsKey(w) || _sc.containsKey(w) || double.tryParse(w) != null;

final _otherWords = <String, Object>{
  for (final e in _cr.entries) e.key: 'crop:${e.value}',
  for (final w in _kwCounter) w: 'counter',
  for (final w in _kwPreferred) w: 'preferred',
  for (final w in _kwScore) w: 'score',
  for (final w in {..._kwPrice}.difference({..._kwCounter, ..._kwPreferred})) w: 'price',
  for (final w in _mo) w: 'money',
};

bool _isKnown(String w) =>
    _isNum(w) || _un.containsKey(w) || _per.contains(w) || _days.contains(w) ||
    _weeks.contains(w) || _otherWords.containsKey(w) || _kwReserve.contains(w);

/// The single meaning one edit away from [t] in [vocab], as one of its spellings.
String? _near(String t, Map<String, Object> vocab) {
  if (t.length < 3) return null;
  final hits = [
    for (final e in vocab.entries)
      if (e.key.length >= 4 && isWithinOneEdit(t, e.key)) e,
  ];
  return hits.isNotEmpty && hits.every((h) => h.value == hits.first.value) ? hits.first.key : null;
}

/// A misspelled number is only trusted next to something numeric
/// ("پچی سو", "پاچ دن"), so "تیرا" (yours) never turns into تیرہ (13).
bool _numberContext(List<String> t, int i) {
  final next = i + 1 < t.length ? t[i + 1] : '';
  return (i > 0 && _isNum(t[i - 1])) ||
      _sc.containsKey(next) || _un.containsKey(next) || _mo.contains(next) ||
      _days.contains(next) || _weeks.contains(next);
}

List<String> _repair(List<String> raw) {
  final t = <String>[];
  for (final w in raw) {
    if (_isKnown(w)) {
      t.add(w);
      continue;
    }
    var done = false;
    for (final u in _un.keys) {
      if (w.length <= u.length) continue;
      if (w.endsWith(u)) {
        // "فیمن" -> فی من, "پنجامن" -> پنجاہ من
        final head = w.substring(0, w.length - u.length);
        final h = _per.contains(head) || _isNum(head) ? head : _near(head, _nw);
        if (h != null) {
          t..add(h)..add(u);
          done = true;
          break;
        }
      }
      // "پچاس منفروخت" -> پچاس من فروخت (rest >= 4 letters, so "منٹوں" stays minutes)
      if (w.startsWith(u) && t.isNotEmpty && _isNum(t.last) && w.length - u.length >= 4) {
        t..add(u)..add(w.substring(u.length));
        done = true;
        break;
      }
    }
    if (!done) t.add(w);
  }
  for (var i = 0; i < t.length; i++) {
    if (_isKnown(t[i])) continue;
    final fixed = _near(t[i], _otherWords) ?? (_numberContext(t, i) ? _near(t[i], _nw) : null);
    if (fixed != null) t[i] = fixed;
  }
  return t;
}

MandateDraft parseMandate(String transcript) {
  final t = _repair(_tokens(transcript));
  final d = MandateDraft();
  for (final w in t) {
    final c = _cr[w];
    if (c != null) d.crop = c;
  }
  for (final n in _findNumbers(t)) {
    final next = n.end < t.length ? t[n.end] : '';
    final after = n.end + 1 < t.length ? t[n.end + 1] : '';
    // money: "<n> روپے [فی من]"
    if (_mo.contains(next)) {
      final p = _per.contains(after) ? (n.end + 2 < t.length ? t[n.end + 2] : '') : after;
      d.priceUnit ??= _unitName[p];
      _assignPrice(d, t, n);
      continue;
    }
    if (_un.containsKey(next)) {
      if (n.start > 0 && _per.contains(t[n.start - 1])) continue; // "فی من" fragment
      final kg = n.value * _un[next]!;
      // "<n> من سے کم کا آرڈر" = minimum order ("<n> من کنک، گھٹ توں گھٹ" is not)
      if (_any(t, n.end + 1, n.end + 2, _from) && _any(t, n.end + 2, n.end + 4, _kwLess)) {
        d.minOrderKg = kg;
      } else {
        d.quantityKg ??= kg;
      }
      continue;
    }
    if (_days.contains(next)) {
      d.deadlineDays = n.value.round();
    } else if (_weeks.contains(next)) {
      d.deadlineDays = (n.value * 7).round();
    } else if (_any(t, n.start - 5, n.start, _kwScore) || _any(t, n.end, n.end + 2, _kwScore)) {
      d.minBuyerScore = n.value;
    } else if (_notLessThan(t, n.end) && (n.value >= 100 || _any(t, n.start - 6, n.start, _kwPrice))) {
      // "تن ہزار توں گھٹ نئیں لینا": a price-sized number needs no price keyword
      d.reservationPrice = n.value;
    } else if (_any(t, n.start - 6, n.start, _kwPrice)) {
      _assignPrice(d, t, n); // STT often drops "روپے"; the price keyword is enough
    }
  }
  return d;
}

void _assignPrice(MandateDraft d, List<String> t, _Num n) {
  final before = n.start - 6;
  if (_any(t, before, n.start, _kwCounter)) {
    d.counterPrice = n.value;
  } else if (_any(t, before, n.start, _kwPreferred)) {
    d.preferredPrice = n.value;
  } else if (_any(t, before, n.start, _kwReserve)) {
    d.reservationPrice = n.value;
  } else {
    d.preferredPrice = n.value; // a plain "قیمت / ریٹ" is the asking price
  }
}

final _from = {'سے', 'توں'}.map(normalizeVoiceText).toSet();
final _not = {'نہیں', 'نئیں', 'نہ'}.map(normalizeVoiceText).toSet();

/// `<price> سے کم نہیں` / `<price> توں گھٹ نئیں`: not less than = the minimum price.
bool _notLessThan(List<String> t, int after) =>
    _any(t, after, after + 2, _from) && _any(t, after, after + 3, _kwLess) && _any(t, after, after + 5, _not);

const _cropUrdu = {
  'wheat': 'گندم', 'maize': 'مکئی', 'rice': 'چاول', 'cotton': 'کپاس', 'potato': 'آلو',
  'tomato': 'ٹماٹر', 'onion': 'پیاز', 'sugarcane': 'گنا',
};

String _num(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

/// Urdu read-back of what was understood (SDS FR11.3), e.g.
/// "50 من گندم، کم از کم قیمت 3000 روپے فی من۔" Empty when nothing was parsed.
String mandateSummaryUrdu(MandateDraft d) {
  final unit = switch (d.priceUnit) { 'kg' => 'فی کلو', 'ton' => 'فی ٹن', _ => 'فی من' };
  final crop = _cropUrdu[d.crop];
  final parts = <String>[
    if (d.quantityKg != null) '${_num(d.quantityKg! / 40)} من${crop != null ? ' $crop' : ''}'
    else ?crop,
    if (d.reservationPrice != null) 'کم از کم قیمت ${_num(d.reservationPrice!)} روپے $unit',
    if (d.preferredPrice != null) 'ترجیحی قیمت ${_num(d.preferredPrice!)} روپے $unit',
    if (d.counterPrice != null) 'جوابی پیشکش ${_num(d.counterPrice!)} روپے $unit',
    if (d.minOrderKg != null) 'کم از کم آرڈر ${_num(d.minOrderKg! / 40)} من',
    if (d.deadlineDays != null) 'آخری تاریخ ${d.deadlineDays} دن',
    if (d.minBuyerScore != null) 'خریدار کا کم از کم سکور ${_num(d.minBuyerScore!)}',
  ];
  return parts.isEmpty ? '' : '${parts.join('، ')}۔';
}
