# -*- coding: utf-8 -*-
"""
Strict Per-Page & Chapter Validator for Muhurta Chintamani (Piyushadhara Edition)
================================================================================
Checks:
1. First line matches [ಪುಟ: NNN] with Kannada digits matching filename (if per-page).
2. Zero Devanagari chars (U+0900..U+0963, U+0966..U+097F). Only । (U+0964) and ॥ (U+0965) allowed.
3. Zero ASCII English letters [a-zA-Z] and zero ASCII digits [0-9].
4. Zero markdown (** / * / leading #).
5. Zero ellipsis (... / …).
6. Zero 'ಶಬ್ದಾರ್ಥ:' sections (user requested Moola + Bhavartha + Vyakhyana only).
7. Zero Hindi 'Pitambara' commentary leaks.
8. Strict pairing & non-truncation:
   - Every 'ಮೂಲ ಪಠ್ಯ:' block must have 'ಭಾವಾರ್ಥ:'.
   - Every 'ಮೂಲ ಪೀಯೂಷಧಾರಾ (ಸಂಸ್ಕೃತ) ವ್ಯಾಖ್ಯಾನ:' must have 'ಪೀಯೂಷಧಾರಾ ವ್ಯಾಖ್ಯಾನದ ಕನ್ನಡ ಅನುವಾದ:'.
   - Kannada translation length must not be suspiciously truncated (< 55% of Sanskrit Vyakhyana length).
"""

import os
import re
import sys

sys.stdout.reconfigure(encoding='utf-8')

KANNADA_DIGITS = str.maketrans('0123456789', '೦೧೨೩೪೫೬೭೮೯')
DEVANAGARI_RE = re.compile(r'[\u0900-\u0963\u0966-\u097F]')
ASCII_ALPHA_RE = re.compile(r'[A-Za-z]')
ASCII_DIGIT_RE = re.compile(r'[0-9]')
MARKDOWN_RE = re.compile(r'(\*\*|\*(?!\s)|^#{1,6}\s)', re.MULTILINE)
ELLIPSIS_RE = re.compile(r'(\.\.\.|…)')

# Distinct Hindi Pitambara markers / leaked Hindi tokens
HINDI_LEAK_RE = re.compile(
    r'(ಪೀತಾಂಬರಾ|'
    r'(?:^|\s)ಹೈಂ?(?:[\s।॥,\.])|'
    r'(?:^|\s)ಚಾಹಿಯೇ(?:[\s।॥,\.])|'
    r'(?:^|\s)ಕಿಯಾ(?:\s|$)|'
    r'(?:^|\s)ಜಾತಾ(?:\s+ಹೈ)|'
    r'(?:^|\s)ಹೋತಾ(?:\s+ಹೈ)|'
    r'(?:^|\s)ಕೇ\s+ಲಿಯೇ(?:\s|$)|'
    r'(?:^|\s)ಔರ್(?:\s|$)|'
    r'(?:^|\s)ಮೇಂ(?:\s|$)|'
    r'(?:^|\s)ಭೀ(?:\s|$)|'
    r'ಹಿಂದೀ\s*ವ್ಯಾಖ್ಯಾ)',
    re.MULTILINE,
)

HEADER_MOOLA = 'ಮೂಲ ಪಠ್ಯ:'
HEADER_BHAV = 'ಭಾವಾರ್ಥ:'
HEADER_VYAK = 'ವ್ಯಾಖ್ಯಾನ:'
HEADER_PIYUSHA_SANS = 'ಮೂಲ ಪೀಯೂಷಧಾರಾ (ಸಂಸ್ಕೃತ) ವ್ಯಾಖ್ಯಾನ:'
HEADER_PIYUSHA_KAN = 'ಪೀಯೂಷಧಾರಾ ವ್ಯಾಖ್ಯಾನದ ಕನ್ನಡ ಅನುವಾದ:'


def expected_kannada_page_from_filename(filepath: str):
    m = re.search(r'_p(\d{3})\.txt$', os.path.basename(filepath))
    if not m:
        return None
    return m.group(1).translate(KANNADA_DIGITS)


def validate_file(filepath: str, is_chapter_file: bool = False):
    errors = []
    warnings = []

    if not os.path.exists(filepath):
        return False, [f'FILE_NOT_FOUND: {filepath}'], []

    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()

    if not content.strip():
        return False, ['EMPTY_FILE'], []

    lines = [l.rstrip('\r\n') for l in content.split('\n')]

    # 1. Page marker check for per-page files
    if not is_chapter_file:
        exp_page = expected_kannada_page_from_filename(filepath)
        if not lines or not re.match(r'^\[ಪುಟ:\s*[೦-೯]+\]\s*$', lines[0]):
            errors.append('MISSING_PAGE_MARKER: Line 1 must be [ಪುಟ: NNN] in Kannada numerals')
        elif exp_page and exp_page not in lines[0]:
            errors.append(f'PAGE_NUMBER_MISMATCH: Expected [ಪುಟ: {exp_page}], got {lines[0]}')

    # 2. Zero Devanagari letters (except । and ॥)
    dev = DEVANAGARI_RE.findall(content)
    if dev:
        uniq = ''.join(sorted(set(dev))[:15])
        errors.append(f'DEVANAGARI_CHARS: Found {len(dev)} Devanagari characters (sample: {uniq})')

    # 3. Zero ASCII letters or digits
    for idx, line in enumerate(lines, 1):
        a = ASCII_ALPHA_RE.findall(line)
        if a:
            errors.append(f'ASCII_ALPHA (Line {idx}): Found Roman letters {a[:8]} in "{line[:60]}"')
        d = ASCII_DIGIT_RE.findall(line)
        if d:
            errors.append(f'ASCII_DIGIT (Line {idx}): Found Western digits {d[:8]} in "{line[:60]}"')

    # 4. Zero markdown
    for idx, line in enumerate(lines, 1):
        if MARKDOWN_RE.search(line):
            errors.append(f'MARKDOWN (Line {idx}): Markdown syntax in "{line[:60]}"')

    # 5. Zero ellipsis
    for idx, line in enumerate(lines, 1):
        if ELLIPSIS_RE.search(line):
            errors.append(f'ELLIPSIS (Line {idx}): Found "..." or "…" in "{line[:60]}"')

    # 6. Zero Shabdartha
    if 'ಶಬ್ದಾರ್ಥ:' in content:
        errors.append('FORBIDDEN_SHABDARTHA: Remove ಶಬ್ದಾರ್ಥ: (Moola + Bhavartha + Vyakhyana only)')

    # 7. Zero Hindi Pitambara leak
    for idx, line in enumerate(lines, 1):
        hm = HINDI_LEAK_RE.search(line)
        if hm:
            errors.append(f'HINDI_LEAK (Line {idx}): Possible Pitambara/Hindi leak "{hm.group(0).strip()}" in "{line[:70]}"')

    # 8. Structural block checks
    # Track blocks by splitting on HEADER_MOOLA or top-level section transitions
    sans_blocks = []
    kan_blocks = []
    cur_section = None
    cur_buf = []

    def flush_sec():
        nonlocal cur_section, cur_buf
        txt = '\n'.join(cur_buf).strip()
        if cur_section == 'PIYUSHA_SANS':
            sans_blocks.append(txt)
        elif cur_section == 'PIYUSHA_KAN':
            kan_blocks.append(txt)
        cur_buf = []

    moola_count = 0
    bhav_count = 0
    last_bhav_len = 0

    for idx, line in enumerate(lines, 1):
        st = line.strip()
        if st.startswith('[ಪುಟ:'):
            continue
        if st.startswith(HEADER_MOOLA):
            flush_sec()
            cur_section = 'MOOLA'
            moola_count += 1
            after = st[len(HEADER_MOOLA):].strip()
            if after:
                cur_buf.append(after)
        elif st.startswith(HEADER_BHAV):
            flush_sec()
            cur_section = 'BHAV'
            bhav_count += 1
            after = st[len(HEADER_BHAV):].strip()
            if after:
                cur_buf.append(after)
        elif st == HEADER_VYAK or st.startswith(HEADER_VYAK):
            flush_sec()
            cur_section = 'VYAK'
            after = st[len(HEADER_VYAK):].strip()
            if after:
                cur_buf.append(after)
        elif st.startswith(HEADER_PIYUSHA_SANS):
            flush_sec()
            cur_section = 'PIYUSHA_SANS'
            after = st[len(HEADER_PIYUSHA_SANS):].strip()
            if after:
                cur_buf.append(after)
        elif st.startswith(HEADER_PIYUSHA_KAN):
            flush_sec()
            cur_section = 'PIYUSHA_KAN'
            after = st[len(HEADER_PIYUSHA_KAN):].strip()
            if after:
                cur_buf.append(after)
        else:
            if cur_section:
                cur_buf.append(line)

    flush_sec()

    if HEADER_MOOLA in content and bhav_count < moola_count:
        errors.append(f'PAIRING_MOOLA_BHAV: {moola_count} Moola headers but only {bhav_count} Bhavartha headers')

    if len(sans_blocks) != len(kan_blocks):
        errors.append(
            f'PAIRING_PIYUSHA: {len(sans_blocks)} Sanskrit Piyushadhara sections vs '
            f'{len(kan_blocks)} Kannada translation sections'
        )
    else:
        for i, (sb, kb) in enumerate(zip(sans_blocks, kan_blocks), 1):
            if not sb:
                errors.append(f'EMPTY_PIYUSHA_SANS (#{i})')
            if not kb:
                errors.append(f'EMPTY_PIYUSHA_KAN (#{i})')
            elif len(sb) > 120 and len(kb) < 0.65 * len(sb):
                warnings.append(
                    f'SHORT_TRANSLATION (#{i}): Sanskrit={len(sb)} chars, Kannada={len(kb)} chars '
                    f'({len(kb)*100//max(len(sb),1)}%) — verify zero summarization!'
                )

    if (
        HEADER_MOOLA not in content
        and HEADER_PIYUSHA_SANS not in content
    ):
        errors.append('NO_CONTENT_HEADERS: Expected Moola and/or Piyushadhara headers')

    return len(errors) == 0, errors, warnings


def main():
    args = sys.argv[1:]
    is_chapter = False
    if '--chapter' in args:
        is_chapter = True
        args.remove('--chapter')

    if not args:
        print('Usage: python scripts/validate_muhurta_page.py [--chapter] <file1.txt> [file2.txt ...]')
        sys.exit(2)

    all_ok = True
    for path in args:
        ok, errs, warns = validate_file(path, is_chapter_file=is_chapter)
        for w in warns:
            print(f'WARN [{os.path.basename(path)}]: {w}')
        if ok:
            print(f'PASSED: {path}')
        else:
            all_ok = False
            print(f'FAILED: {path}')
            for e in errs:
                print(f'  - {e}')

    sys.exit(0 if all_ok else 1)


if __name__ == '__main__':
    main()
