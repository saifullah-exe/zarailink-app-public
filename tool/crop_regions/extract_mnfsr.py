"""Extract district-wise crop area from the official MNFSR publication.

Source: Ministry of National Food Security & Research (Economic Wing),
"Crops Area & Production (District Wise) 2022-23"
https://mnfsr.gov.pk/SiteImage/Downloads/Crops%20Area%20AND%20Production%20by%202022-23.pdf

Writes mnfsr_2022_23.csv next to this script: one row per table, province and
district exactly as printed, with area in hectares for 2021-22 and 2022-23.
gen_dart.py turns that CSV into the app's crop_regions_data.dart.

    pip install pdfplumber
    python tool/crop_regions/extract_mnfsr.py [path/to/downloaded.pdf]
"""

import csv
import re
import sys
import urllib.request
from pathlib import Path

import pdfplumber

URL = 'https://mnfsr.gov.pk/SiteImage/Downloads/Crops%20Area%20AND%20Production%20by%202022-23.pdf'
HERE = Path(__file__).resolve().parent
OUT = HERE / 'mnfsr_2022_23.csv'

PROVINCES = ('PUNJAB', 'SINDH', 'KPK', 'BALOCHISTAN')
# '-' and '*' (nominal) stand for nothing / next to nothing.
NUM = r'(?:-?\d[\d,]*(?:\.\d+)?|-|\*)'
ROW = re.compile(rf'^(.*?[A-Za-z.)])\s+((?:{NUM}\s*)+)$')
NUMS_ONLY = re.compile(rf'^(?:{NUM}\s*)+$')
# Header / footer lines that are neither districts nor name fragments.
SKIP = re.compile(r"^\*|Province|District|Area|Production|hectares|Hectares|Tons|Tonnes|Share|'000'|TOTAL|Total|PAKISTAN|Table|CROP|FRUIT|^e$|^\d+$", re.I)


def nums(s):
    return [0.0 if x in '-*' else float(x.replace(',', '')) for x in s.split()]


def parse(text):
    """Yields (table, crop title, province, district, area 2021-22 ha, area 2022-23 ha)."""
    table = title = province = None
    major = False  # '000' hectares with % share columns (8 numbers per row)
    prefix = None  # first half of a district name split over two lines
    last: list | None = None  # [row] built from a prefix, waiting for a possible suffix
    lines = [l.strip() for l in text.splitlines()]
    for i, line in enumerate(lines):
        if not line or line.startswith('#####'):
            continue
        m = re.match(r'Table No\.\s*(\d+)', line)
        if m:
            table, title, province, prefix, last, major = int(m.group(1)), None, None, None, None, False
            continue
        if line.startswith('Top Five'):
            break  # charts and maps follow the last table
        if table is None:
            continue
        if line.startswith('DISTRICT-WISE'):
            t = re.sub(r'DISTRICT-WISE AREA,? (AND )?PRODUCTION (& PERCENTAGE )?(OF )?', '', line).strip()
            title = title or (t if t not in ('', 'OF') else lines[i + 1])
            continue
        if "'000'" in line:
            major = True
        if '(Area in Hectares)' in line:
            major = False
        word = line.split()[0]
        if word in PROVINCES:
            province, prefix, last = word, None, None
            continue
        if province is None:
            continue
        row = ROW.match(line)
        if row and not SKIP.search(row.group(1)):
            name, values = row.group(1), nums(row.group(2))
            last = None
        elif NUMS_ONLY.match(line) and prefix:
            name, values = prefix, nums(line)
            last = [None]
        else:
            # Text-only line: the second half of a split name, or the first half of the next.
            if SKIP.search(line):
                prefix = None
                continue
            nxt = lines[i + 1] if i + 1 < len(lines) else ''
            if last and last[0] is not None and not NUMS_ONLY.match(nxt):
                last[0][3] = f'{last[0][3]} {line}'
                last = None
            else:
                prefix = line
            continue
        prefix = None
        # Major tables: area, %, area, %, production, %, production, %
        # (a share is sometimes left blank). Minor: area, area, production, production.
        # Sesame has share columns in plain hectares, hence the count, not the units, decides.
        scale = 1000 if major else 1
        if 5 <= len(values) <= 8:
            a1, a2 = values[0] * scale, values[2] * scale
        elif 2 <= len(values) <= 4:
            a1, a2 = values[0] * scale, values[1] * scale
        else:
            print(f'skipped (table {table}, {len(values)} numbers): {line}', file=sys.stderr)
            continue
        rec = [table, title, province, name, round(a1), round(a2)]
        if last is not None:
            last[0] = rec
        yield rec


def main():
    pdf = Path(sys.argv[1]) if len(sys.argv) > 1 else HERE / 'mnfsr_2022_23.pdf'
    if not pdf.exists():
        print(f'downloading {URL}')
        urllib.request.urlretrieve(URL, pdf)
    with pdfplumber.open(pdf) as doc:
        text = '\n'.join(f'##### PAGE {i + 1}\n{p.extract_text() or ""}' for i, p in enumerate(doc.pages))
    rows = list(parse(text))
    with OUT.open('w', newline='', encoding='utf-8') as f:
        w = csv.writer(f)
        w.writerow(['table', 'crop', 'province', 'district', 'area_ha_2021_22', 'area_ha_2022_23'])
        w.writerows(rows)
    print(f'{len(rows)} rows -> {OUT}')


if __name__ == '__main__':
    main()
