"""Builds voice_eval/prompts_pa.csv: Punjabi (Shahmukhi) sentences for recording a
training dataset, in the same format as test_statements.csv (id,lang,feature,text,expect).

    python voice_eval/make_prompts.py

Every prompt carries the outcome the app should produce, so
`dart run voice_eval/statements_eval.dart --statements voice_eval/prompts_pa.csv` checks
the app understands each one as written before anyone records it.

DRAFT: written by a non-native author. Have a Punjabi speaker fix spellings and
wording before the recording sessions (keep the expect column in sync).

Once anyone has recorded: ids are frozen. A recording is tied to its prompt by the id in
its file name (pa045_sai01_quiet.wav), and ids are simply the row order. Fix wording in
place; never add, remove or reorder rows above the last one. New prompts go at the very end.
"""
import csv
import itertools
import random
from pathlib import Path

random.seed(7)  # same prompts every run

# Common Punjabi number words only (the ones farmers use for maunds and rupees).
QTY = {  # maunds -> words
    10: 'دس', 15: 'پندراں', 20: 'ویہہ', 25: 'پچی', 30: 'تیہہ', 40: 'چالی', 50: 'پنجاہ', 60: 'سٹھ',
    70: 'ستر', 80: 'اسی', 100: 'سو', 120: 'اک سو ویہہ', 150: 'ڈیڑھ سو', 200: 'دو سو', 250: 'ڈھائی سو',
    300: 'تن سو', 500: 'پنج سو',
}
DIGIT = {1: 'اک', 2: 'دو', 3: 'تن', 4: 'چار', 5: 'پنج', 6: 'چھے', 7: 'ست', 8: 'اٹھ', 9: 'نو'}
DAYS = {3: 'تن', 5: 'پنج', 7: 'ست', 10: 'دس', 15: 'پندراں', 20: 'ویہہ'}
CROPS = {'wheat': 'کنک', 'rice': 'چول', 'maize': 'مکئی', 'cotton': 'کپاہ', 'potato': 'آلو',
         'onion': 'پیاز', 'tomato': 'ٹماٹر'}


def price_words(rupees: int) -> str:
    """2500 -> 'دو ہزار پنج سو' (thousands and hundreds only)."""
    th, hu = divmod(rupees, 1000)
    words = [f'{DIGIT[th]} ہزار'] if th else []
    if hu:
        words.append('سو' if hu == 100 else f'{DIGIT[hu // 100]} سو')
    return ' '.join(words)


PRICES = [1500, 2000, 2500, 2800, 3000, 3200, 3500, 3800, 4000, 4200, 4500, 5000, 6000, 7500, 8000, 9000]

rows = []


def add(feature, text, expect):
    rows.append((feature, text, expect))


# ── listing / mandate sentences (templated: numbers are the hard part) ────────
for crop, (qty, word) in zip(itertools.cycle(CROPS), random.sample(sorted(QTY.items()), len(QTY)) * 3):
    name = CROPS[crop]
    add('listing', f'{word} من {name} ویچنی اے', f'qtyKg={qty * 40};crop={crop}')
for p in PRICES:
    w = price_words(p)
    add('listing', f'میری گھٹ توں گھٹ قیمت {w} روپئے فی من اے', f'reserve={p};unit=maund')
    add('listing', f'ریٹ {w} روپئے من رکھو', f'preferred={p};unit=maund')
    add('listing', f'کاؤنٹر آفر {w} روپئے فی من', f'counter={p};unit=maund')
    add('listing', f'{w} توں گھٹ نئیں لینا', f'reserve={p}')
for d, w in DAYS.items():
    add('listing', f'آخری تاریخ {w} دن اے', f'days={d}')
    add('listing', f'{w} دناں وچ ویچنی اے', f'days={d}')
for (qty, qw), p, (crop, name) in zip(random.sample(sorted(QTY.items()), 12), random.sample(PRICES, 12),
                                      itertools.cycle(CROPS.items())):
    add('listing', f'{qw} من {name}، گھٹ توں گھٹ {price_words(p)} روپئے فی من',
        f'qtyKg={qty * 40};crop={crop};reserve={p};unit=maund')
for qty in (10, 20, 50):
    add('listing', f'{QTY[qty]} من توں گھٹ دا آرڈر نئیں لینا', f'minOrderKg={qty * 40}')
for s, w in ((3, 'تن'), (4, 'چار')):
    add('listing', f'خریدار دا سکور گھٹ توں گھٹ {w} ہووے', f'score={s}')

# ── commands (home mic) ───────────────────────────────────────────────────────
for text, expect in [
    ('منڈی کھولو', 'action=marketplace'), ('منڈی کھول دیو', 'action=marketplace'),
    ('مینوں منڈی لے چلو', 'action=marketplace'), ('بازار وکھاؤ', 'action=marketplace'),
    ('مینوں کنک ویچنی اے', 'action=marketplace'), ('خریدار ویکھنے نیں', 'action=marketplace'),
    ('مٹی دی جانچ کرنی اے', 'action=soil'), ('زمین ٹیسٹ کرو', 'action=soil'), ('میری مٹی کیسی اے', 'action=soil'),
    ('فصل نوں بیماری لگ گئی اے', 'action=disease'), ('پتیاں تے داغ پے گئے نیں', 'action=disease'),
    ('کنک نوں کنگی لگ گئی اے', 'action=disease'), ('کپاہ تے سنڈی آ گئی اے', 'action=disease'),
    ('میریاں فصلاں وکھاؤ', 'action=crop'), ('میرا پروفائل کھولو', 'action=profile'),
    ('ہوم تے چلو', 'action=home'), ('مینوں مدد چاہیدی اے', 'action=aiHelp'), ('اک سوال پچھنا اے', 'action=aiHelp'),
    ('سلام', 'action=none'), ('میرا ناں اکرم اے', 'action=none'),
]:
    add('command', text, expect)
for crop, name in CROPS.items():
    add('command', f'{name} دا ریٹ کی اے', f'action=insights;crop={crop}')
    add('command', f'اج {name} دا بھاء دسو', f'action=insights;crop={crop}')

# ── replies to a buyer's offer ────────────────────────────────────────────────
for text, reply in [('آفر منظور اے', 'accept'), ('ٹھیک اے، منظور', 'accept'), ('ہاں جی منظور اے', 'accept'),
                    ('ایہہ آفر نہ منو', 'reject'), ('نئیں جی، ایہہ گھٹ اے', 'reject'), ('منظور نئیں', 'reject'),
                    ('آفر رد کر دیو', 'reject')]:
    add('offer', text, f'reply={reply}')

# ── farming questions (Zarai Madad) ───────────────────────────────────────────
for text, faq in [('کنک نوں پانی کدوں لانا اے', 'wheat_irrigation'), ('کنک نوں پہلا پانی کدوں دینا اے', 'wheat_irrigation'),
                  ('کنک دی بوائی کدوں کرئیے', 'wheat_sowing'), ('یوریا کنی پانی اے', 'wheat_fertilizer'),
                  ('کھاد کدوں پانی اے', 'wheat_fertilizer'), ('سست تیلا آ گیا اے کی کرئیے', 'aphids'),
                  ('ایس ہفتے مینہ پوے گا', 'weather'), ('کل بارش ہووے گی', 'weather')]:
    add('faq', text, f'action=faq;faq={faq}')

# ── free speech: the speaker answers in their own words (about 20% of the audio) ──
# Nothing to check here; the answer is transcribed afterwards (dataset/punjabi/transcripts.csv).
for q in ['اپنے لفظاں وچ دسو: تسیں اپنی کنک کنج ویچنی چاہندے او؟ کنی، کس ریٹ تے، کدوں تک؟',
          'اپنے لفظاں وچ دسو: ایس واری تہاڈی فصل کیسی رہی؟',
          'اپنے لفظاں وچ دسو: فصل نوں کیہڑی بیماری لگی سی تے تسیں کی کیتا؟',
          'اپنے لفظاں وچ دسو: منڈی وچ ریٹ دا کی حال اے؟',
          'اپنے لفظاں وچ دسو: خریدار نے گھٹ ریٹ دتا تے تسیں اوہنوں کی آکھو گے؟',
          'اپنے لفظاں وچ دسو: کھاد تے پانی دا کی حساب رکھدے او؟',
          'ایپ نوں آکھو کہ تہاڈے لئی کیہڑی سکرین کھولے، جیویں تسیں عام بولدے او',
          'اپنے لفظاں وچ دسو: اپنی زمین تے مٹی بارے کجھ دسو']:
    add('free', q, '')

out = Path(__file__).with_name('prompts_pa.csv')
with open(out, 'w', encoding='utf-8-sig', newline='') as f:
    w = csv.writer(f)
    w.writerow(['id', 'lang', 'feature', 'text', 'expect'])
    for i, (feature, text, expect) in enumerate(rows, 1):
        w.writerow([f'pa{i:03d}', 'pa', feature, text, expect])
print(f'wrote {len(rows)} prompts to {out.name}')
