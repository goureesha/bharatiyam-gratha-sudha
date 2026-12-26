# -*- coding: utf-8 -*-
"""
Assembler & Chapter Validator for Muhurta Chintamani
====================================================
Combines verified per-page transcription files:
  scratch/muhurta_chintamani/transcriptions/cXX_pNNN.txt
into:
  assets/data/chapters/grantha_muhurta_chintamani_cXX.txt
with Windows CRLF (\r\n), strips [ಪುಟ: NNN] page markers cleanly,
re-runs all strict quality checks, and verifies GranthaContentParser header compatibility.

Usage:
  python scripts/assemble_muhurta_chapter.py 01
  python scripts/assemble_muhurta_chapter.py 00 --frontmatter
"""

import glob
import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__)))
from validate_muhurta_page import validate_file

sys.stdout.reconfigure(encoding='utf-8')

KNOWN_HEADERS = (
    'ಮೂಲ ಪಠ್ಯ:',
    'ಭಾವಾರ್ಥ:',
    'ವ್ಯಾಖ್ಯಾನ:',
    'ಮೂಲ ಪೀಯೂಷಧಾರಾ (ಸಂಸ್ಕೃತ) ವ್ಯಾಖ್ಯಾನ:',
    'ಪೀಯೂಷಧಾರಾ ವ್ಯಾಖ್ಯಾನದ ಕನ್ನಡ ಅನುವಾದ:',
    'ಮೂಲ ಗ್ರಂಥ ಭಾಗದ ಕನ್ನಡ ಅನುವಾದ:',
)


def strip_page_marker(text: str) -> str:
    lines = [l.rstrip('\r\n') for l in text.split('\n')]
    if lines and re.match(r'^\[ಪುಟ:\s*[೦-೯]+\]\s*$', lines[0]):
        lines = lines[1:]
    # Trim leading/trailing blank lines per page
    while lines and not lines[0].strip():
        lines.pop(0)
    while lines and not lines[-1].strip():
        lines.pop()
    return '\n'.join(lines)


def main():
    args = sys.argv[1:]
    if not args:
        print('Usage: python scripts/assemble_muhurta_chapter.py <chapter_num_2digits> [--frontmatter]')
        sys.exit(2)

    chap_arg = args[0].zfill(2)
    is_fm = '--frontmatter' in args

    pattern = os.path.join(
        'scratch', 'muhurta_chintamani', 'transcriptions', f'c{chap_arg}_p*.txt'
    )
    page_files = sorted(glob.glob(pattern))
    if not page_files:
        print(f'ERROR: No page files found matching {pattern}')
        sys.exit(1)

    print(f'Validating {len(page_files)} per-page files for c{chap_arg}...')
    all_pages_ok = True
    stripped_chunks = []

    for pf in page_files:
        ok, errs, warns = validate_file(pf, is_chapter_file=False)
        for w in warns:
            print(f'  WARN [{os.path.basename(pf)}]: {w}')
        if not ok:
            all_pages_ok = False
            print(f'  FAILED [{os.path.basename(pf)}]:')
            for e in errs:
                print(f'    - {e}')
        else:
            with open(pf, 'r', encoding='utf-8') as f:
                chunk = strip_page_marker(f.read())
            if chunk:
                stripped_chunks.append(chunk)

    if not all_pages_ok:
        print('ABORTED: Fix all per-page validation failures before assembling.')
        sys.exit(1)

    assembled = '\n\n'.join(stripped_chunks)
    # Collapse 3+ consecutive blank lines down to 2 newlines (\n\n)
    assembled = re.sub(r'\n{3,}', '\n\n', assembled).strip() + '\n'

    out_path = os.path.join(
        'assets', 'data', 'chapters', f'grantha_muhurta_chintamani_c{chap_arg}.txt'
    )
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    # Write explicitly with Windows CRLF (\r\n)
    with open(out_path, 'wb') as f:
        f.write(assembled.replace('\r\n', '\n').replace('\n', '\r\n').encode('utf-8'))

    ok, errs, warns = validate_file(out_path, is_chapter_file=True)
    for w in warns:
        print(f'  CHAPTER WARN: {w}')
    if not ok:
        print(f'CHAPTER VALIDATION FAILED for {out_path}:')
        for e in errs:
            print(f'  - {e}')
        sys.exit(1)

    line_count = assembled.count('\n')
    print(f'SUCCESS: Assembled {out_path} ({len(page_files)} pages, {line_count} lines, {len(assembled)} chars).')


if __name__ == '__main__':
    main()
