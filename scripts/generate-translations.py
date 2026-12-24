#!/usr/bin/env python3
"""Render reviewed translation rows to Apple's .strings catalogs.
Row numbers refer to the sorted English keys recorded in keys.json.
"""
import json
from pathlib import Path
root = Path(__file__).resolve().parents[1]
keys = json.loads((root / 'scripts/translations/keys.json').read_text())
rows = {}
for line in (root / 'scripts/translations/catalog.tsv').read_text().splitlines():
    fields = line.split('\t')
    assert len(fields) == 6, (len(fields), fields[0])
    index = int(fields[0])
    assert index not in rows
    rows[index] = [v.replace('\\n', '\n').replace('\\s', ' ') for v in fields[1:]]
units = {9, 10, 48, 55, 66, 91, 146}
assert set(rows) | units == set(range(len(keys))), 'Missing translation row'
for col, code in enumerate(['zh-Hans', 'hi', 'es', 'ar', 'fr']):
    target = root / f'Sources/Spacer/Resources/{code}.lproj/Localizable.strings'
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(''.join(json.dumps(k, ensure_ascii=False) + ' = ' + json.dumps(k if i in units else rows[i][col], ensure_ascii=False) + ';\n' for i, k in enumerate(keys)))
