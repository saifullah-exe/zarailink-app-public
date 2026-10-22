"""Turn mnfsr_2022_23.csv (from extract_mnfsr.py) into the app's
lib/core/constants/crop_regions_data.dart.

    python tool/crop_regions/gen_dart.py

District names are cleaned up to the spelling shown on the listing form, and
sub-divisions are folded into their district. Every name in the CSV must be
mapped below, so a new edition with a new district fails loudly instead of
silently dropping data.
"""

import csv
import sys
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
CSV = HERE / 'mnfsr_2022_23.csv'
OUT = HERE.parent.parent / 'lib' / 'core' / 'constants' / 'crop_regions_data.dart'

# Source table -> name used in the app (crop_regions.dart maps app crops onto these).
TABLES = {
    1: 'Wheat', 2: 'Rice', 3: 'Maize', 4: 'Millet', 5: 'Sorghum', 6: 'Barley',
    7: 'Sugarcane', 8: 'Cotton', 13: 'Gram', 16: 'Lentil',
    20: 'Mustard', 28: 'Onion', 29: 'Garlic', 31: 'Chilli', 34: 'Potato',
    35: 'Tomato', 36: 'All vegetables', 38: 'Citrus', 39: 'Mango', 40: 'Banana',
    41: 'Apple', 42: 'Guava', 47: 'Grapes', 48: 'Pomegranate', 49: 'Dates',
}

# (source province, name as printed) -> (form province, district). Names not
# listed keep their spelling and province.
RENAME = {
    ('PUNJAB', 'D.G. Khan'): 'Dera Ghazi Khan',
    ('PUNJAB', 'M. Garh'): 'Muzaffargarh',
    ('PUNJAB', 'M.B. Din'): 'Mandi Bahauddin',
    ('PUNJAB', 'Mure'): 'Murree',
    ('PUNJAB', 'Muree'): 'Murree',
    ('PUNJAB', 'Rahimyar Khan'): 'Rahim Yar Khan',
    ('SINDH', 'Kambar Shahdat Kot'): 'Qambar Shahdadkot',
    ('SINDH', 'Mirpurkhas'): 'Mirpur Khas',
    ('SINDH', 'N. Feroze'): 'Naushahro Feroze',
    ('SINDH', 'Shaheed Benazir Abad'): 'Shaheed Benazirabad',
    ('SINDH', 'T.M.Khan'): 'Tando Muhammad Khan',
    ('SINDH', 'Umarkot'): 'Umerkot',
    ('KPK', 'Bajour'): 'Bajaur',
    ('KPK', 'Bunir'): 'Buner',
    ('KPK', 'Charsada'): 'Charsadda',
    ('KPK', 'D.Ikhan'): 'Dera Ismail Khan',
    ('KPK', 'Dir Lower'): 'Lower Dir',
    ('KPK', 'Dir Upper'): 'Upper Dir',
    ('KPK', 'Muhmand'): 'Mohmand',
    ('KPK', 'N. Waziristan'): 'North Waziristan',
    ('KPK', 'Oriakzai'): 'Orakzai',
    ('KPK', 'S. Waziristan'): 'South Waziristan',
    ('KPK', 'Sawabi'): 'Swabi',
    ('KPK', 'Torgar'): 'Torghar',
    # Sub-divisions (former frontier regions) belong to these districts.
    ('KPK', 'SD Bannu'): 'Bannu',
    ('KPK', 'SD D.I. Khan'): 'Dera Ismail Khan',
    ('KPK', 'SD Hassan Khel'): 'Peshawar',
    ('KPK', 'SD Kohat'): 'Kohat',
    ('BALOCHISTAN', 'Bolan'): 'Kachhi',  # Bolan was renamed Kachhi
    ('BALOCHISTAN', 'Dera Bughti'): 'Dera Bugti',
    ('BALOCHISTAN', 'Harani'): 'Harnai',
    ('BALOCHISTAN', 'K. Abdullah'): 'Killa Abdullah',
    ('BALOCHISTAN', 'Musa Khail'): 'Musakhel',
    ('BALOCHISTAN', 'Naushki'): 'Nushki',
    ('BALOCHISTAN', 'Noushki'): 'Nushki',
    ('BALOCHISTAN', 'Panjgoor'): 'Panjgur',
    ('BALOCHISTAN', 'Turbat'): 'Kech',
}
PROVINCE = {'PUNJAB': 'Punjab', 'SINDH': 'Sindh', 'KPK': 'KPK', 'BALOCHISTAN': 'Balochistan'}
# Islamabad is printed under Punjab; on the form it is the Federal territory.
MOVE = {'Islamabad': 'Federal'}
# Newer districts carved out of an older one. Where a table has no row for the
# new district, its area is still inside the parent's figure, so the app looks
# at the parent instead. Sujawal has no row at all.
PARENT = {
    'Murree': 'Rawalpindi', 'Talagang': 'Chakwal', 'Wazirabad': 'Gujranwala',
    'Kot Addu': 'Muzaffargarh', 'Sujawal': 'Thatta',
}
EXTRA = {'Sujawal': 'Sindh'}


def main():
    rows = list(csv.DictReader(CSV.open(encoding='utf-8')))
    known = {d for _, d in RENAME} | {
        'Attock', 'Bahawalnagar', 'Bahawalpur', 'Bhakkar', 'Chakwal', 'Chiniot', 'Faisalabad',
        'Gujranwala', 'Gujrat', 'Hafizabad', 'Islamabad', 'Jhang', 'Jhelum', 'Kasur', 'Khanewal',
        'Khushab', 'Kot Addu', 'Lahore', 'Layyah', 'Lodhran', 'Mianwali', 'Multan', 'Nankana Sahib',
        'Narowal', 'Okara', 'Pakpattan', 'Rajanpur', 'Rawalpindi', 'Sahiwal', 'Sargodha',
        'Sheikhupura', 'Sialkot', 'Talagang', 'Toba Tek Singh', 'Vehari', 'Wazirabad',
        'Badin', 'Dadu', 'Ghotki', 'Hyderabad', 'Jacobabad', 'Jamshoro', 'Karachi', 'Kashmore',
        'Khairpur', 'Larkana', 'Matiari', 'Sanghar', 'Shikarpur', 'Sukkur', 'Tando Allahyar',
        'Tharparkar', 'Thatta',
        'Abbottabad', 'Bannu', 'Battagram', 'Chitral', 'Hangu', 'Haripur', 'Karak', 'Khyber',
        'Kohat', 'Kohistan', 'Kurram', 'Lakki Marwat', 'Malakand', 'Mansehra', 'Mardan',
        'Nowshera', 'Peshawar', 'Shangla', 'Swat', 'Tank',
        'Awaran', 'Barkhan', 'Chagai', 'Gwadar', 'Jaffarabad', 'Jhal Magsi', 'Kachhi', 'Kalat',
        'Harnai', 'Kharan', 'Khuzdar', 'Killa Saifullah', 'Kohlu', 'Lasbela', 'Loralai', 'Mastung',
        'Nasirabad', 'Nushki', 'Pishin', 'Quetta', 'Sherani', 'Sibi', 'Washuk', 'Zhob', 'Ziarat',
    }
    unknown = sorted({r['district'] for r in rows if r['district'] not in known})
    if unknown:
        sys.exit(f'Map these districts in gen_dart.py first: {unknown}')

    cities = defaultdict(set)
    # crop -> district -> [area 2021-22, area 2022-23], summed over merged rows
    area = defaultdict(lambda: defaultdict(lambda: [0, 0]))
    for r in rows:
        name = RENAME.get((r['province'], r['district']), r['district'])
        province = MOVE.get(name, PROVINCE[r['province']])
        cities[province].add(name)
        crop = TABLES.get(int(r['table']))
        if crop:
            a = area[crop][name]
            a[0] += int(r['area_ha_2021_22'])
            a[1] += int(r['area_ha_2022_23'])
    for d, p in EXTRA.items():
        cities[p].add(d)

    out = [
        '// GENERATED by tool/crop_regions/gen_dart.py from the official',
        '// "Crops Area & Production (District Wise) 2022-23", Ministry of National',
        '// Food Security & Research (Economic Wing). Do not edit by hand: change the',
        '// script and run it again.',
        '',
        '/// Province -> districts on the create-listing form, A to Z.',
        'const listingCities = <String, List<String>>{',
    ]
    for p in ['Punjab', 'Sindh', 'KPK', 'Balochistan', 'Federal']:
        out.append(f"  '{p}': [")
        out += _wrap([f"'{d}'," for d in sorted(cities[p])], '    ')
        out.append('  ],')
    out += [
        '};',
        '',
        '/// Crop -> district -> hectares sown (the larger of 2021-22 and 2022-23),',
        '/// biggest first. 0 means none recorded; a district missing from a crop',
        '/// has no figure in the source.',
        'const officialCropAreaHa = <String, Map<String, int>>{',
    ]
    for crop in TABLES.values():
        values = {d: max(a) for d, a in area[crop].items()}
        out.append(f"  '{crop}': {{")
        ranked = sorted(values.items(), key=lambda kv: (-kv[1], kv[0]))
        out += _wrap([f"'{d}': {v}," for d, v in ranked], '    ')
        out.append('  },')
    out += [
        '};',
        '',
        '/// Newer districts whose area is still counted in the older district they',
        '/// were carved from, wherever a crop has no row of their own.',
        'const districtParent = <String, String>{',
        *[f"  '{c}': '{p}'," for c, p in PARENT.items()],
        '};',
    ]
    OUT.write_text('\n'.join(out) + '\n', encoding='utf-8', newline='\n')
    print(f'{sum(len(c) for c in cities.values())} districts, {len(TABLES)} crops -> {OUT}')


def _wrap(items, indent, width=100):
    lines, line = [], indent
    for it in items:
        if len(line) + len(it) + 1 > width and line.strip():
            lines.append(line.rstrip())
            line = indent
        line += it + ' '
    if line.strip():
        lines.append(line.rstrip())
    return lines


if __name__ == '__main__':
    main()
