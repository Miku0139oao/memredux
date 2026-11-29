#!/usr/bin/env python3
# Mem Redux
# Copyright (c) 2026 Mem Redux contributors
#
# Compile bin/i18n/*.ini into the runtime locale file bin/<app>.lng.
#
# The runtime (routine's _r_locale_initialize) parses the compiled file as an
# INI whose keys are zero-padded string ids ("001" ...) looked up as
# "<section>\\<id:03d>". Omitted keys fall back to the English strings
# embedded in the binary (resource.rc), which is the expected behaviour for
# incomplete translations.
#
# Usage:
#   python3 tools/build_locale.py            # write bin/memreduct.lng
#   python3 tools/build_locale.py --check    # verify the committed file is current
#
# New languages: add an ini file under bin/i18n/ and the native display name
# to tools/languages.json.

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
I18N_DIR = ROOT / 'bin' / 'i18n'
RESOURCE_H = ROOT / 'src' / 'resource.h'
LANGUAGES_JSON = ROOT / 'tools' / 'languages.json'
REPO_URL = 'https://github.com/Miku0139oao/memredux'


def parse_resource_ids():
    text = RESOURCE_H.read_text(encoding='utf-8', errors='replace')
    ids = {}
    for match in re.finditer(r'^\s*#define\s+(IDS_[A-Za-z0-9_]+)\s+(\d+)\s*$', text, re.MULTILINE):
        ids[match.group(1)] = int(match.group(2))
    return ids


def parse_language(path):
    text = path.read_text(encoding='utf-8-sig')
    comments = []
    section = None
    entries = []
    for raw in text.splitlines():
        line = raw.strip()
        if not line:
            continue
        if line.startswith(';'):
            if section is None:
                comments.append(line[1:].strip())
        elif line.startswith('[') and line.endswith(']'):
            section = line[1:-1].strip()
        elif section is not None and '=' in line:
            key, value = line.split('=', 1)
            entries.append((key.strip(), value.rstrip()))
    return comments, section, entries


def compile_locale(app):
    ids = parse_resource_ids()
    languages = json.loads(LANGUAGES_JSON.read_text(encoding='utf-8'))

    header = [
        '; %s' % app,
        ';',
        '; DO NOT MODIFY THIS FILE -- YOUR CHANGES WILL BE ERASED!',
        '',
        '; Locales: %s/tree/master/bin/i18n' % REPO_URL,
        '; Src: %s/tree/master/tools' % REPO_URL,
    ]

    blocks = []
    errors = []
    for path in sorted(I18N_DIR.glob('*.ini'), key=lambda p: p.name):
        comments, section, entries = parse_language(path)

        if not section:
            errors.append('%s: missing [section] header' % path.name)
            continue

        native = languages.get(section)
        if not native:
            errors.append('%s: no display name for [%s] in tools/languages.json' % (path.name, section))
            continue

        block = ['; %s' % section]
        block.extend('; %s' % c for c in comments[1:] if c)
        block.append('')
        block.append('[%s]' % native)

        known = []
        for key, value in entries:
            if key not in ids:
                errors.append('%s: unknown string id %s' % (path.name, key))
                continue
            known.append((ids[key], value))

        for id_value, value in sorted(known):
            block.append('%03d=%s' % (id_value, value))

        blocks.append('\r\n'.join(block))

    if errors:
        for error in errors:
            print('error: ' + error, file=sys.stderr)
        return None, 0, 0

    text = '\r\n'.join(header) + '\r\n' + '\r\n\r\n'.join(blocks) + '\r\n'
    data = b'\xff\xfe' + text.encode('utf-16-le')
    return data, len(blocks), sum(1 for block in blocks for line in block.split('\r\n') if re.match(r'^\d{3}=', line))


def main():
    parser = argparse.ArgumentParser(description='Compile the runtime locale file.')
    parser.add_argument('--app', default='memreduct', help='application short name (default: memreduct)')
    parser.add_argument('--output', default=None, help='output path (default: bin/<app>.lng)')
    parser.add_argument('--check', action='store_true', help='verify the output file is up to date and exit non-zero otherwise')
    args = parser.parse_args()

    output = Path(args.output) if args.output else ROOT / 'bin' / ('%s.lng' % args.app)

    data, language_count, string_count = compile_locale(args.app)
    if data is None:
        return 1

    if args.check:
        try:
            current = output.read_bytes()
        except FileNotFoundError:
            print('error: %s does not exist' % output, file=sys.stderr)
            return 1
        if current != data:
            print('error: %s is out of date; run python3 tools/build_locale.py' % output, file=sys.stderr)
            return 1
        print('%s is up to date (%d languages, %d strings)' % (output.name, language_count, string_count))
        return 0

    output.write_bytes(data)
    print('wrote %s (%d languages, %d strings)' % (output, language_count, string_count))
    return 0


if __name__ == '__main__':
    sys.exit(main())
