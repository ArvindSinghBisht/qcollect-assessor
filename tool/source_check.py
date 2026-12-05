#!/usr/bin/env python3
"""Lightweight checks for environments where Flutter SDK is unavailable."""
from __future__ import annotations

import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
errors: list[str] = []

# All internal package imports must resolve to a local Dart file.
for file in [*ROOT.glob('lib/**/*.dart'), *ROOT.glob('test/**/*.dart')]:
    text = file.read_text(encoding='utf-8')
    for match in re.finditer(r"import\s+'package:qcollect_assessor/([^']+)'", text):
        target = ROOT / 'lib' / match.group(1)
        if not target.exists():
            errors.append(f'{file.relative_to(ROOT)}: missing import {target.relative_to(ROOT)}')

    # Basic delimiter scan, ignoring strings and comments well enough for source mistakes.
    clean = re.sub(r"//.*?$|/\*.*?\*/|'(?:\\.|[^'\\])*'|\"(?:\\.|[^\"\\])*\"", '', text, flags=re.M | re.S)
    pairs = {'(': ')', '[': ']', '{': '}'}
    stack: list[tuple[str, int]] = []
    for index, char in enumerate(clean):
        if char in pairs:
            stack.append((char, index))
        elif char in pairs.values():
            if not stack or pairs[stack[-1][0]] != char:
                errors.append(f'{file.relative_to(ROOT)}: unmatched {char} near offset {index}')
                break
            stack.pop()
    if stack:
        errors.append(f'{file.relative_to(ROOT)}: unclosed delimiter {stack[-1][0]}')

for xml in [
    ROOT / 'android/app/src/main/AndroidManifest.xml',
    ROOT / 'android/app/src/main/res/values/styles.xml',
    ROOT / 'android/app/src/main/res/values-night/styles.xml',
    ROOT / 'ios/Runner/Info.plist',
]:
    try:
        ET.parse(xml)
    except Exception as exc:
        errors.append(f'{xml.relative_to(ROOT)}: invalid XML: {exc}')

required = [
    'lib/main.dart',
    'lib/src/screens/forms_screen.dart',
    'lib/src/screens/form_fill_screen.dart',
    'lib/src/screens/drafts_screen.dart',
    'lib/src/screens/submissions_screen.dart',
    'lib/src/screens/notifications_screen.dart',
    'lib/src/screens/settings_screen.dart',
    'android/app/src/main/AndroidManifest.xml',
]
for relative in required:
    if not (ROOT / relative).exists():
        errors.append(f'missing required file: {relative}')

known_bad_patterns = {
    'FilePicker.platform': 'file_picker 11 uses FilePicker.pickFiles()',
    'MyApp(': 'default Flutter widget test was not replaced',
}
for pattern, message in known_bad_patterns.items():
    for file in [*ROOT.glob('lib/**/*.dart'), *ROOT.glob('test/**/*.dart')]:
        if pattern in file.read_text(encoding='utf-8'):
            errors.append(f'{file.relative_to(ROOT)}: {message}')

if errors:
    print('\n'.join(f'ERROR: {item}' for item in errors))
    sys.exit(1)

files = [*ROOT.glob('lib/**/*.dart'), *ROOT.glob('test/**/*.dart')]
print(
    f'PASS: checked {len(files)} Dart source/test files, internal imports, '
    'delimiters, known analyzer regressions and platform XML.'
)
