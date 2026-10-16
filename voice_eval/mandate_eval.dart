// dart run voice_eval/mandate_eval.dart   -> checks the spoken price/quantity parser
import '../lib/core/voice/mandate_parser.dart';

void main() {
  // phrase -> expected "field=value" pairs (maund = 40 kg)
  final cases = <String, Map<String, Object?>>{
    // commands.csv mandate rows
    'میری کم از کم قیمت تین ہزار روپے فی من ہے': {'reserve': 3000, 'unit': 'maund'},
    'گندم کی پچاس من فروخت کرنی ہے': {'qtyKg': 2000, 'crop': 'wheat'},
    'ترجیحی قیمت تین ہزار دو سو روپے رکھو': {'preferred': 3200},
    'ڈیڈ لائن پانچ دن ہے': {'days': 5},
    'بیس من سے کم کا آرڈر قبول نہیں': {'minOrderKg': 800},
    'خریدار کا سکور کم از کم چار ہو': {'score': 4},
    'کاؤنٹر آفر پچیس سو روپے فی من': {'counter': 2500, 'unit': 'maund'},
    'میری گھٹ توں گھٹ قیمت تِن ہزار روپئے فی من اے': {'reserve': 3000, 'unit': 'maund'},
    'پنجاہ من کنک ویچݨی اے': {'qtyKg': 2000, 'crop': 'wheat'},
    'ترجیحی قیمت تِن ہزار دو سو رکھو': {'preferred': 3200}, // STT dropped "روپے"
    'آخری تاریخ پنج دن اے': {'days': 5},
    'ویہہ من توں گھٹ دا آرڈر منظور نہیں': {'minOrderKg': 800},
    'کاؤنٹر آفر پچیہاں سو روپئے فی من': {'counter': 2500},
    // digits, fractions, other units
    'کم از کم قیمت 3,500 روپے فی من': {'reserve': 3500},
    'ترجیحی قیمت ۳۲۰۰ روپے فی من': {'preferred': 3200},
    'ڈیڑھ ہزار روپے فی کلو کم از کم': {'reserve': null}, // keyword after the number: not guessed
    'خریدار کا سکور چار ہو': {'score': 4},
    'کم از کم ساڑھے تین ہزار روپے فی من': {'reserve': 3500},
    'ڈھائی سو من آلو بیچنے ہیں': {'qtyKg': 10000, 'crop': 'potato'},
    'ایک ٹن چاول': {'qtyKg': 1000, 'crop': 'rice'},
    'ڈیڈ لائن دو ہفتے': {'days': 14},
    'کم از کم قیمت دو سو روپے فی کلو': {'reserve': 200, 'unit': 'kg'},
    'کم از کم قیمت تین ہزار روپے من': {'reserve': 3000, 'unit': 'maund'},
    // STT spellings seen in the synthetic baseline
    'میری کم از کم قیمت 3000 روپی فیمن ہے': {'reserve': 3000, 'unit': 'maund'},
    'گندوم کی پچاس منفروخت کرنی ہے': {'qtyKg': 2000, 'crop': 'wheat'},
    'پنجامن کنک': {'qtyKg': 2000, 'crop': 'wheat'},
    'دیڈ لائن پاچ دن ہے': {'days': 5},
    'آخری تاریخ پنج دنے': {'days': 5},
    'خریدار کا سقور کم از کم چار ہو': {'score': 4},
    'کونٹر آفر پچی سو روپے فیمن': {'counter': 2500, 'unit': 'maund'},
    'دو ایکر کی مکائی کاشت ہوئی ہے': {'crop': 'maize'},
    'ایک ٹن چاول، قیمت دس ہزار روپے فی ٹن': {'qtyKg': 1000, 'unit': 'ton'},
    // traps: must NOT be read as numbers / maunds
    'پچاس منٹوں میں آؤں گا': {'qtyKg': null},
    'تیرا کھیت بڑا ہے': {},
    'دو لاکھ روپے': {},
    'السلام علیکم': {},
  };
  var bad = 0;
  cases.forEach((text, want) {
    final d = parseMandate(text);
    final got = <String, Object?>{
      'reserve': d.reservationPrice, 'preferred': d.preferredPrice, 'counter': d.counterPrice,
      'unit': d.priceUnit, 'qtyKg': d.quantityKg, 'minOrderKg': d.minOrderKg,
      'days': d.deadlineDays, 'score': d.minBuyerScore, 'crop': d.crop,
    };
    final wrong = want.entries.where((e) {
      final g = got[e.key];
      return g is num && e.value is num ? (g - (e.value as num)).abs() > 1e-6 : g != e.value;
    }).toList();
    if (wrong.isNotEmpty) {
      bad++;
      print('FAIL  $text\n      want $want\n      got  $d');
    }
  });
  print(bad == 0 ? 'all ${cases.length} ok' : '$bad of ${cases.length} failed');
}
