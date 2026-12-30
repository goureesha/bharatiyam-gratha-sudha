/// Domain model and parser for full-screen printed-book style scripture & Grantha reading.

bool isGranthaChapterId(String id) => id.startsWith('grantha_');

bool isScriptureChapterId(String id) =>
    id.startsWith('grantha_') ||
    id.startsWith('purana_') ||
    id.startsWith('gita_') ||
    id.startsWith('smriti_') ||
    id.startsWith('upanishad_') ||
    id.startsWith('uddhava_gita_') ||
    id.startsWith('kartika_purana_') ||
    id.startsWith('magha_purana_') ||
    id.startsWith('narayaneeyam_') ||
    id.startsWith('devi_narayaneeyam_') ||
    id.startsWith('guru_charitra_') ||
    id.startsWith('harikathamrutasara_');

enum GranthaBlockKind {
  pageMarker,
  heading,
  moola,
  shabdartha,
  bhavartha,
  vyakhyana,
  prose,
  table,
  image,
  divider,
}

class GranthaBlock {
  final GranthaBlockKind kind;
  final String label;
  final String text;
  final List<List<String>> tableRows;
  final String imagePath;
  final String imageCaption;

  /// Associated meaning/commentary text attached to moola blocks for saving favorites.
  final String attachedMeaning;

  const GranthaBlock({
    required this.kind,
    this.label = '',
    this.text = '',
    this.tableRows = const [],
    this.imagePath = '',
    this.imageCaption = '',
    this.attachedMeaning = '',
  });

  GranthaBlock copyWith({
    GranthaBlockKind? kind,
    String? label,
    String? text,
    List<List<String>>? tableRows,
    String? imagePath,
    String? imageCaption,
    String? attachedMeaning,
  }) {
    return GranthaBlock(
      kind: kind ?? this.kind,
      label: label ?? this.label,
      text: text ?? this.text,
      tableRows: tableRows ?? this.tableRows,
      imagePath: imagePath ?? this.imagePath,
      imageCaption: imageCaption ?? this.imageCaption,
      attachedMeaning: attachedMeaning ?? this.attachedMeaning,
    );
  }
}

class _SectionHeaderMatch {
  final GranthaBlockKind kind;
  final String label;
  final String trailingText;

  const _SectionHeaderMatch({
    required this.kind,
    required this.label,
    required this.trailingText,
  });
}

class GranthaContentParser {
  static final RegExp _doubleBarNumberRegex =
      RegExp(r'\|\|\s*[0-9೦-೯]+\s*\|\|');
  static final RegExp _shlokaMarkerRegex = RegExp(
    r'^(?:ಶ್ಲೋಕ\s*(?:ಸಂಖ್ಯೆ)?\s*[:.\-–—]?\s*[0-9೦-೯\-–—,\s]*|ಮೂಲ\s*ಶ್ಲೋಕ\s*[0-9೦-೯\-–—]*)\s*[:\-–—]*\s*(.*)$',
  );
  static final RegExp _pageMarkerRegex = RegExp(
    r'^(?:\[ಪುಟ\s*:[^\]]*\](?:\s*\((?:ಮುದ್ರಿತ\s*(?:ಪುಟ|ಪತ್ರ)|ಪುಸ್ತಕ\s*ಪುಟ|ಮೂಲ\s*ಪುಟ)[^)]*\))?|\((?:ಮುದ್ರಿತ\s*(?:ಪುಟ|ಪತ್ರ)|ಪುಸ್ತಕ\s*ಪುಟ|ಮೂಲ\s*ಪುಟ)[^)]*\))$',
  );
  static final RegExp _dividerRegex = RegExp(r'^[-_=~•*]{4,}$');
  static final RegExp _tableDividerRowRegex = RegExp(r'^[\|\s:\-]+$');
  static final RegExp _headingBoundaryRegex =
      RegExp(r'^॥\s*[^0-9೦-೯\n।॥]{2,72}॥$');
  static final RegExp _sutraStartRegex =
      RegExp(r'^[॥\|]{1,2}\s*[0-9೦-೯]+\s*[॥\|]{1,2}');
  static final RegExp _sutraEndRegex =
      RegExp(r'(?:॥|\|\|)\s*[0-9೦-೯]+\s*(?:॥|\|\|)\s*$');
  static final RegExp _numberedVerseCloseRegex = RegExp(
    r'(?:॥|\|\|)\s*(?:[0-9೦-೯]+(?:[\-–—,\.।][0-9೦-೯]+)*)\s*(?:॥|\|\|)\s*$',
  );
  static final RegExp _endsWithVerseDandaRegex =
      RegExp(r'(?:॥|\|\||[।|]\s*[0-9೦-೯]*\s*॥?)\s*$');
  static final RegExp _speakerLineRegex = RegExp(
    r'(?:ಉವಾಚ|ಊಚುಃ|ಉವಾಚ\s*[-–—]*)\s*[।॥\.\-–—]*\s*$',
  );
  static final RegExp _imageTagRegex =
      RegExp(r'^\[(?:CHITRA|IMAGE|ಚಿತ್ರ)\s*:\s*([^\]]+)\]$');
  static final RegExp _escapedPunctRegex = RegExp(r'\\([।,\;\:\-\|\*\?])');

  static const List<String> _moolaExactPrefixes = [
    'ಮೂಲ ಪಠ್ಯ',
    'ಮೂಲ ಶ್ಲೋಕದ ಪಠ್ಯ',
    'ಮೂಲ ಶ್ಲೋಕಃ',
    'ಮೂಲ ಶ್ಲೋಕ',
    'ಮೂಲಪಾಠ',
    'ಮೂಲ ಭಾಗ',
    'ಮೂಲಮಂತ್ರ ಸ್ವರೂಪ',
    'ಮೂಲಃ',
    'ಮೂಲ',
  ];

  static const List<String> _shabdarthaPrefixes = [
    'ಶಬ್ದಾರ್ಥಃ',
    'ಶಬ್ದಾರ್ಥ',
    'ಪ್ರತಿಪದಾರ್ಥಃ',
    'ಪ್ರತಿಪದಾರ್ಥ',
  ];

  static const List<String> _bhavarthaPrefixes = [
    'ಮೂಲ ಶ್ಲೋಕದ ಅರ್ಥ',
    'ಟಿಪ್ಪಣಿಯ ಭಾವಾರ್ಥ',
    'ಮೂಲ ಗ್ರಂಥ ಭಾಗದ ಕನ್ನಡ ಅನುವಾದ',
    'ಮೂಲ ಭೂಮಿಕಾ ಭಾಗದ ಕನ್ನಡ ಅನುವಾದ',
    'ಕನ್ನಡ ಅನುವಾದ',
    'ಅರ್ಥ ವಿವರಣೆ',
    'ಭಾವಾರ್ಥಃ',
    'ಭಾವಾರ್ಥ',
    'ತಾತ್ಪರ್ಯಃ',
    'ತಾತ್ಪರ್ಯ',
    'ಅರ್ಥಃ',
    'ಅರ್ಥ',
  ];

  static const List<String> _vyakhyanaPrefixes = [
    'ವಿಶೇಷ ವಿವರಣೆ / ವ್ಯಾಖ್ಯಾನ',
    'ವಿಶೇಷ ವಿವರಣೆ',
    'ಮೂಲ ಸುಧಾಶಾಲಿನೀ (ಸಂಸ್ಕೃತ) ವ್ಯಾಖ್ಯಾನ',
    'ಮೂಲ ಪೀಯೂಷಧಾರಾ (ಸಂಸ್ಕೃತ) ವ್ಯಾಖ್ಯಾನ',
    'ಪೀಯೂಷಧಾರಾ ವ್ಯಾಖ್ಯಾನದ ಕನ್ನಡ ಅನುವಾದ',
    'ಮೂಲ ವಿಮಲಾ (ಹಿಂದೀ) ಟೀಕಾ',
    'ವಿಮಲಾ ಟೀಕೆಯ ಕನ್ನಡ ಅನುವಾದ',
    'ವ್ಯಾಖ್ಯಾನದ ಪೂರ್ಣ ಅನುವಾದ',
    'ವ್ಯಾಖ್ಯಾನದ ಅರ್ಥ',
    'ವ್ಯಾಖ್ಯಾನಕಾರರು ಹೀಗೆ ವಿವರಿಸುತ್ತಾರೆ',
    'ವ್ಯಾಖ್ಯಾನಃ',
    'ವ್ಯಾಖ್ಯಾನಮ್',
    'ವ್ಯಾಖ್ಯಾನ',
    'ವಿವರಣೆ',
    'ಅಡಿಟಿಪ್ಪಣಿಯ ಅನುವಾದ',
    'ಅಡಿಟಿಪ್ಪಣಿಗಳು',
    'ಅಡಿಟಿಪ್ಪಣಿ',
    'ಟಿಪ್ಪಣಿಯ ಅನುವಾದ',
    'ಟಿಪ್ಪಣಿ',
    'ಪ್ರಯೋಗಾನ್ತರಮ್',
    'ಪ್ರಯೋಗಾಂತರಮ್',
    'ಪ್ರಯೋಗಾಂತರಂ',
    'ಪ್ರಯೋಗಪಾರಿಜಾತೇ',
    'ಪ್ರಯೋಗಸಾರೇ',
    'ಪಾದಟಿಪ್ಪಣಿ',
  ];

  static String cleanText(String raw) {
    return raw
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAllMapped(
          _escapedPunctRegex,
          (m) => m.group(1) ?? '',
        )
        .replaceAll(_doubleBarNumberRegex, '||');
  }

  static _SectionHeaderMatch? _matchHeader(
    String line, {
    bool allowParenTippanHeader = true,
  }) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return null;

    // Check explicit shloka index marker first, e.g., "ಶ್ಲೋಕ ೧:", "ಶ್ಲೋಕ 1-2:"
    if (trimmed.startsWith('ಶ್ಲೋಕ') && trimmed.length <= 60) {
      final m = _shlokaMarkerRegex.firstMatch(trimmed);
      if (m != null) {
        final trailing = (m.group(1) ?? '').trim();
        final labelPart = trimmed
            .substring(0, trimmed.length - trailing.length)
            .replaceAll(RegExp(r'[:\-–—\s]+$'), '')
            .trim();
        return _SectionHeaderMatch(
          kind: GranthaBlockKind.moola,
          label: labelPart,
          trailingText: trailing,
        );
      }
    }

    // Match explicit "Label: body" or "Label (note): body" prefixes
    final colonIdx = trimmed.indexOf(':');
    final dashIdx = trimmed.indexOf('—');
    int splitIdx = -1;
    if (colonIdx > 0 && colonIdx <= 65) {
      splitIdx = colonIdx;
    } else if (dashIdx > 0 && dashIdx <= 30 && !trimmed.contains(':')) {
      splitIdx = dashIdx;
    }

    final candidateHead =
        splitIdx != -1 ? trimmed.substring(0, splitIdx).trim() : trimmed;
    final trailing =
        splitIdx != -1 ? trimmed.substring(splitIdx + 1).trim() : '';

    // Only treat unpunctuated line as section header if it cleanly starts with known section prefix
    final bool hasExplicitSeparator = splitIdx != -1;

    GranthaBlockKind? matchedKind;
    if (_matchesAnyPrefix(candidateHead, _moolaExactPrefixes,
        strictUnlessShort: !hasExplicitSeparator)) {
      // Guard against "ಮೂಲ ಸುಧಾಶಾಲಿನೀ..." or "ಮೂಲ ಶ್ಲೋಕದ ಅರ್ಥ" matching as moola
      if (!_matchesAnyPrefix(candidateHead, _bhavarthaPrefixes) &&
          !_matchesAnyPrefix(candidateHead, _vyakhyanaPrefixes)) {
        matchedKind = GranthaBlockKind.moola;
      }
    }
    matchedKind ??= _matchesAnyPrefix(candidateHead, _shabdarthaPrefixes,
            strictUnlessShort: !hasExplicitSeparator)
        ? GranthaBlockKind.shabdartha
        : null;
    matchedKind ??= _matchesAnyPrefix(candidateHead, _bhavarthaPrefixes,
            strictUnlessShort: !hasExplicitSeparator)
        ? GranthaBlockKind.bhavartha
        : null;
    matchedKind ??= _matchesAnyPrefix(candidateHead, _vyakhyanaPrefixes,
            strictUnlessShort: !hasExplicitSeparator)
        ? GranthaBlockKind.vyakhyana
        : null;

    // Catch parenthesis-prefixed vyakhyana e.g. "(ಅಡಿಟಿಪ್ಪಣಿ:", "(ಗ್ರಂಥಕಾರರ ವಿವರಣೆ:"
    if (allowParenTippanHeader &&
        matchedKind == null &&
        hasExplicitSeparator &&
        candidateHead.startsWith('(') &&
        (candidateHead.contains('ಟಿಪ್ಪಣಿ') ||
            candidateHead.contains('ವಿವರಣೆ') ||
            candidateHead.contains('ಪಾಠ'))) {
      matchedKind = GranthaBlockKind.vyakhyana;
    }

    if (matchedKind == null) return null;

    // Ignore exact single-line sentence mentions without colon when long
    if (!hasExplicitSeparator && trimmed.length > 52) return null;

    return _SectionHeaderMatch(
      kind: matchedKind,
      label: candidateHead,
      trailingText: trailing,
    );
  }

  static bool _matchesAnyPrefix(
    String head,
    List<String> prefixes, {
    bool strictUnlessShort = false,
  }) {
    for (final p in prefixes) {
      if (head == p) return true;
      if (!strictUnlessShort && head.startsWith(p)) {
        final rest = head.substring(p.length);
        if (rest.isEmpty ||
            rest.startsWith(' ') ||
            rest.startsWith('(') ||
            rest.startsWith('—') ||
            rest.startsWith('-') ||
            rest.startsWith('ಃ') ||
            rest.startsWith('[')) {
          return true;
        }
      }
    }
    return false;
  }

  static bool _isTableLine(String trimmed) {
    return trimmed.startsWith('|') && '|'.allMatches(trimmed).length >= 2;
  }

  static List<String> _parseTableRow(String trimmed) {
    var rowText = trimmed;
    if (rowText.startsWith('|')) rowText = rowText.substring(1);
    if (rowText.endsWith('|')) rowText = rowText.substring(0, rowText.length - 1);
    return rowText.split('|').map((c) => c.trim()).toList();
  }

  static bool _looksLikeHeading(
    String line, {
    bool surroundedByBlanks = false,
    bool isPrayogaRatnaMala = false,
  }) {
    final t = line.trim();
    if (t.isEmpty || t.length > 140) return false;
    if (t.startsWith('•') || t.startsWith('-') && t.startsWith('- ')) return false;
    if (_headingBoundaryRegex.hasMatch(t)) return true;
    if (!isPrayogaRatnaMala && t.startsWith('ಅಥ ') && !t.contains('॥')) {
      return true;
    }
    final strippedEnd = t.replaceAll(RegExp(r'''["'”’\s]+$'''), '');
    if (isPrayogaRatnaMala) {
      if (t.endsWith('-') ||
          t.contains('॥') ||
          t.contains('।') ||
          t.contains('‘') ||
          t.contains('“') ||
          t.contains("'")) {
        return false;
      }
    }
    if (surroundedByBlanks &&
        t.length <= 125 &&
        !strippedEnd.endsWith('।') &&
        !strippedEnd.endsWith('॥') &&
        !strippedEnd.endsWith('.')) {
      return true;
    }
    return false;
  }

  static ({List<String> lines, _SectionHeaderMatch? nextHeader}) _peekParagraph(
    List<String> rawLines,
    int startIndex,
  ) {
    final lines = <String>[];
    int j = startIndex;
    while (j < rawLines.length) {
      final s = rawLines[j].trim();
      if (s.isEmpty ||
          _dividerRegex.hasMatch(s) ||
          _pageMarkerRegex.hasMatch(s) ||
          _isTableLine(s) ||
          _matchHeader(s) != null) {
        break;
      }
      lines.add(s);
      j++;
    }
    int k = j;
    while (k < rawLines.length && rawLines[k].trim().isEmpty) {
      k++;
    }
    final nextHdr = k < rawLines.length ? _matchHeader(rawLines[k]) : null;
    return (lines: lines, nextHeader: nextHdr);
  }

  static bool _looksLikeUnlabeledVerseParagraph(
    List<String> lines,
    bool nextLineIsSectionCommentary,
  ) {
    if (lines.isEmpty) return false;
    // Bullet lists or long pure-commentary notes without dandas are not moola verses
    if (lines.any((l) => l.startsWith('•'))) return false;

    final joined = lines.join('\n');

    // Numbered Bodhayana sutras / shlokas ("॥ 1 ॥ ...", "॥ ೧ ॥ ...", "... ॥ ೨ ॥")
    // can be long single lines and are always centered moola text regardless of length.
    if (_sutraStartRegex.hasMatch(lines.first) ||
        _sutraEndRegex.hasMatch(lines.last)) {
      return true;
    }

    final hasAnyDanda = joined.contains('॥') ||
        joined.contains('।') ||
        _endsWithVerseDandaRegex.hasMatch(lines.last);
    if (nextLineIsSectionCommentary && hasAnyDanda) {
      return true;
    }

    final totalLen = lines.fold<int>(0, (sum, l) => sum + l.length);
    final avgLen = totalLen / lines.length;
    if (avgLen > 125) return false;

    if (nextLineIsSectionCommentary && avgLen <= 115) return true;

    return hasAnyDanda && avgLen <= 100;
  }

  static List<GranthaBlock> parse(
    String rawContent, {
    String? chapterId,
  }) {
    final bool isMuhurtaChintamani =
        chapterId != null && chapterId.startsWith('grantha_muhurta_chintamani');
    final bool isPrayogaRatnaMala = chapterId != null &&
        chapterId.startsWith('grantha_baudhayana_prayoga_ratna_mala');
    final cleaned = cleanText(rawContent);
    final rawLines = cleaned.split('\n');
    final List<GranthaBlock> rawBlocks = [];

    GranthaBlockKind? activeKind;
    String activeLabel = '';
    List<String> buffer = [];

    void flushBuffer({
      bool nextIsCommentary = false,
      bool keepMoolaActive = false,
      bool allowHeadingInference = true,
    }) {
      if (buffer.isEmpty && activeLabel.isEmpty) {
        if (!keepMoolaActive) {
          activeKind = null;
          activeLabel = '';
        }
        return;
      }

      final lines = buffer.map((l) => l.trimRight()).where((l) => l.isNotEmpty).toList();
      final String combined = buffer.map((l) => l.trimRight()).join('\n').trim();

      if (activeKind != null) {
        if (activeKind == GranthaBlockKind.moola && lines.isNotEmpty) {
          // Separate leading title lines if mixed before actual verse/sutra lines.
          final splitMoola = _splitLeadingHeadingsFromMoola(activeLabel, lines);
          rawBlocks.addAll(splitMoola);
        } else if (combined.isNotEmpty || activeLabel.isNotEmpty) {
          rawBlocks.add(GranthaBlock(
            kind: activeKind!,
            label: activeLabel,
            text: combined,
          ));
        }
      } else if (lines.isNotEmpty) {
        // Infer unlabeled paragraph: bullet glossary vs heading vs verse/sutra vs prose
        if (!isPrayogaRatnaMala &&
            lines.every((l) => l.trimLeft().startsWith('•'))) {
          rawBlocks.add(GranthaBlock(
            kind: GranthaBlockKind.shabdartha,
            label: 'ಶಬ್ದಾರ್ಥ',
            text: lines.join('\n'),
          ));
        } else if (allowHeadingInference &&
            lines.length == 1 &&
            _looksLikeHeading(
              lines.first,
              surroundedByBlanks: true,
              isPrayogaRatnaMala: isPrayogaRatnaMala,
            )) {
          rawBlocks.add(GranthaBlock(
            kind: GranthaBlockKind.heading,
            text: lines.first,
          ));
        } else if (allowHeadingInference &&
            lines.length <= 3 &&
            lines.every((l) => _looksLikeHeading(
                  l,
                  surroundedByBlanks: true,
                  isPrayogaRatnaMala: isPrayogaRatnaMala,
                )) &&
            !lines.any((l) => _endsWithVerseDandaRegex.hasMatch(l)) &&
            !lines.any((l) => _sutraStartRegex.hasMatch(l))) {
          rawBlocks.add(GranthaBlock(
            kind: GranthaBlockKind.heading,
            text: lines.join('\n'),
          ));
        } else if (!isMuhurtaChintamani &&
            !isPrayogaRatnaMala &&
            _looksLikeUnlabeledVerseParagraph(lines, nextIsCommentary)) {
          rawBlocks.addAll(_splitLeadingHeadingsFromMoola('', lines));
        } else {
          rawBlocks.add(GranthaBlock(
            kind: GranthaBlockKind.prose,
            text: combined,
          ));
        }
      }

      if (keepMoolaActive && activeKind == GranthaBlockKind.moola) {
        activeLabel = '';
        buffer = [];
      } else {
        activeKind = null;
        activeLabel = '';
        buffer = [];
      }
    }

    int i = 0;
    while (i < rawLines.length) {
      final line = rawLines[i];
      final trimmed = line.trim();

      // Blank line ends unlabeled paragraph or separates distinct shlokas inside moola
      if (trimmed.isEmpty) {
        if (activeKind == null && buffer.isNotEmpty) {
          // Peek ahead to see if next non-empty line is Shabdartha/Bhavartha/Vyakhyana
          int k = i + 1;
          while (k < rawLines.length && rawLines[k].trim().isEmpty) {
            k++;
          }
          bool nextIsCommentary = false;
          if (k < rawLines.length) {
            final nextMatch = _matchHeader(
              rawLines[k],
              allowParenTippanHeader: !isMuhurtaChintamani,
            );
            if (nextMatch != null && nextMatch.kind != GranthaBlockKind.moola) {
              nextIsCommentary = true;
            }
          }
          flushBuffer(nextIsCommentary: nextIsCommentary);
        } else if (activeKind == GranthaBlockKind.moola && buffer.isNotEmpty) {
          // Inside explicit moola section, split each completed sutra/shloka on blank lines
          // so each one can be highlighted and favorited independently while staying in moola mode.
          final lastLine = buffer.last.trim();
          final hasVerseEnd = _endsWithVerseDandaRegex.hasMatch(lastLine) ||
              _sutraStartRegex.hasMatch(buffer.first.trim());
          if (hasVerseEnd) {
            flushBuffer(keepMoolaActive: true);
          }
        } else if (activeKind != null &&
            activeKind != GranthaBlockKind.moola &&
            buffer.isNotEmpty) {
          if (isPrayogaRatnaMala) {
            flushBuffer();
            i++;
            continue;
          }
          // Muhurta Chintamani explicitly marks every Moola block with "ಮೂಲ ಪಠ್ಯ:";
          // multi-paragraph Bhavartha/Piyushadhara commentaries often end paragraphs
          // with "॥ <num> ॥" and must remain commentary rather than unlabeled sutras.
          if (!isMuhurtaChintamani) {
            // Check after blank line whether commentary ended and a fresh Sutra/Shloka begins.
            int k = i + 1;
            while (k < rawLines.length && rawLines[k].trim().isEmpty) {
              k++;
            }
            if (k < rawLines.length) {
              final nextTrimmed = rawLines[k].trim();
              if (_matchHeader(nextTrimmed) == null &&
                  !_dividerRegex.hasMatch(nextTrimmed) &&
                  !_pageMarkerRegex.hasMatch(nextTrimmed) &&
                  !_isTableLine(nextTrimmed)) {
                final peek = _peekParagraph(rawLines, k);
                final paraLines = peek.lines;
                final nextHdr = peek.nextHeader;
                bool isNewSutra = false;
                if (paraLines.isNotEmpty) {
                  if (_sutraStartRegex.hasMatch(paraLines.first) ||
                      _sutraEndRegex.hasMatch(paraLines.last)) {
                    isNewSutra = true;
                  } else if (nextHdr != null &&
                      (nextHdr.kind == GranthaBlockKind.shabdartha ||
                          nextHdr.kind == GranthaBlockKind.bhavartha)) {
                    if (activeKind == GranthaBlockKind.shabdartha &&
                        !paraLines.first.startsWith('•')) {
                      isNewSutra = _looksLikeUnlabeledVerseParagraph(paraLines, true);
                    } else if (activeKind == GranthaBlockKind.vyakhyana ||
                        activeKind == GranthaBlockKind.bhavartha) {
                      isNewSutra = _looksLikeUnlabeledVerseParagraph(paraLines, true);
                    }
                  }
                }
                if (isNewSutra) {
                  flushBuffer();
                  i = k;
                  continue;
                }
              }
            }
          }
          // Preserve paragraph spacing inside long prose commentary
          if (buffer.last.isNotEmpty) {
            buffer.add('');
          }
        }
        i++;
        continue;
      }

      if (_dividerRegex.hasMatch(trimmed)) {
        flushBuffer();
        rawBlocks.add(const GranthaBlock(kind: GranthaBlockKind.divider));
        i++;
        continue;
      }

      if (_pageMarkerRegex.hasMatch(trimmed)) {
        flushBuffer(allowHeadingInference: !isPrayogaRatnaMala);
        rawBlocks.add(GranthaBlock(
          kind: GranthaBlockKind.pageMarker,
          text: trimmed,
        ));
        i++;
        continue;
      }

      // [CHITRA:path | caption], [IMAGE:path | caption], or [ಚಿತ್ರ:path | caption]
      final imgMatch = _imageTagRegex.firstMatch(trimmed);
      if (imgMatch != null) {
        flushBuffer();
        final inner = (imgMatch.group(1) ?? '').trim();
        final sep = inner.indexOf('|');
        final targetPart =
            (sep == -1 ? inner : inner.substring(0, sep)).trim();
        final captionPart =
            (sep == -1 ? '' : inner.substring(sep + 1)).trim();
        final lowerTarget = targetPart.toLowerCase();
        final bool isAssetPath = targetPart.contains('/') ||
            lowerTarget.endsWith('.png') ||
            lowerTarget.endsWith('.jpg') ||
            lowerTarget.endsWith('.jpeg') ||
            lowerTarget.endsWith('.webp');
        if (isAssetPath) {
          final normalizedPath = targetPart.startsWith('assets/')
              ? targetPart
              : 'assets/$targetPart';
          rawBlocks.add(GranthaBlock(
            kind: GranthaBlockKind.image,
            imagePath: normalizedPath,
            imageCaption: captionPart,
          ));
        } else if (inner.isNotEmpty) {
          // Descriptive diagram note without an image binary (e.g. "[ಚಿತ್ರ: ಕೂರ್ಮಚಕ್ರಮ್]")
          rawBlocks.add(GranthaBlock(
            kind: GranthaBlockKind.image,
            imagePath: '',
            imageCaption: captionPart.isEmpty
                ? targetPart
                : '$targetPart — $captionPart',
          ));
        }
        i++;
        continue;
      }

      // Contiguous pipe-delimited table
      if (_isTableLine(trimmed)) {
        final GranthaBlockKind? interruptedKind =
            isMuhurtaChintamani ? activeKind : null;
        flushBuffer();
        final List<List<String>> rows = [];
        while (i < rawLines.length) {
          final tLine = rawLines[i].trim();
          if (!_isTableLine(tLine)) break;
          if (!_tableDividerRowRegex.hasMatch(tLine)) {
            rows.add(_parseTableRow(tLine));
          }
          i++;
        }
        if (rows.isNotEmpty) {
          rawBlocks.add(GranthaBlock(
            kind: GranthaBlockKind.table,
            tableRows: rows,
          ));
        }
        if (interruptedKind != null) {
          activeKind = interruptedKind;
          activeLabel = '';
          buffer = [];
        }
        continue;
      }

      // Section header line?
      final rawHeaderMatch = _matchHeader(
        trimmed,
        allowParenTippanHeader: !isMuhurtaChintamani,
      );
      final headerMatch = rawHeaderMatch == null
          ? null
          : (isPrayogaRatnaMala
              ? _SectionHeaderMatch(
                  kind: GranthaBlockKind.prose,
                  label: rawHeaderMatch.label,
                  trailingText: rawHeaderMatch.trailingText,
                )
              : rawHeaderMatch);
      if (headerMatch != null) {
        final bool nextIsCommentary =
            headerMatch.kind != GranthaBlockKind.moola;
        flushBuffer(nextIsCommentary: nextIsCommentary);
        activeKind = headerMatch.kind;
        activeLabel = headerMatch.label;
        if (headerMatch.trailingText.isNotEmpty) {
          buffer.add(headerMatch.trailingText);
        }
        i++;
        continue;
      }

      // If chapter title lines directly precede a numbered sutra without a blank line
      // (e.g. "ಅಧ್ಯಾಯ ೨: ...\n॥ ೧ ॥ ಅಥ ವೈ ..."), flush the headings first.
      if (!isPrayogaRatnaMala &&
          activeKind == null &&
          buffer.isNotEmpty &&
          _sutraStartRegex.hasMatch(trimmed) &&
          buffer.every((l) =>
              !_sutraStartRegex.hasMatch(l) &&
              !_endsWithVerseDandaRegex.hasMatch(l) &&
              l.length <= 120)) {
        rawBlocks.add(GranthaBlock(
          kind: GranthaBlockKind.heading,
          text: buffer.join('\n'),
        ));
        buffer = [];
      }

      // If unlabeled bullet glossary lines directly follow another block without blank line, separate them.
      if (!isPrayogaRatnaMala &&
          activeKind == null &&
          trimmed.startsWith('•') &&
          buffer.isNotEmpty &&
          !buffer.last.trimLeft().startsWith('•')) {
        flushBuffer(nextIsCommentary: true);
      }

      // Centered standalone heading inside/before content
      if (activeKind == null &&
          buffer.isEmpty &&
          !_sutraStartRegex.hasMatch(trimmed) &&
          _headingBoundaryRegex.hasMatch(trimmed)) {
        rawBlocks.add(GranthaBlock(
          kind: GranthaBlockKind.heading,
          text: trimmed,
        ));
        i++;
        continue;
      }

      // Normal content line
      buffer.add(trimmed);

      // Split consecutive Sanskrit shlokas / sutras when a numbered verse ends (e.g. "॥ ೧ ॥")
      // so raw Purana/Gita chapters without blank lines still highlight and favorite per-shloka.
      if ((activeKind == GranthaBlockKind.moola ||
              (!isMuhurtaChintamani &&
                  !isPrayogaRatnaMala &&
                  activeKind == null)) &&
          _numberedVerseCloseRegex.hasMatch(trimmed) &&
          !trimmed.startsWith('•') &&
          !_speakerLineRegex.hasMatch(trimmed) &&
          buffer.every((l) => !l.startsWith('•') && l.length <= 220)) {
        flushBuffer(
          nextIsCommentary: false,
          keepMoolaActive: activeKind == GranthaBlockKind.moola,
        );
      }

      i++;
    }

    flushBuffer();

    // Attach subsequent Bhavartha/Vyakhyana text to preceding Moola block
    // so tapping Favorite saves the meaning alongside the shloka.
    final List<GranthaBlock> enriched = [];
    for (int idx = 0; idx < rawBlocks.length; idx++) {
      final b = rawBlocks[idx];
      if (b.kind == GranthaBlockKind.moola) {
        final meaningParts = <String>[];
        for (int next = idx + 1; next < rawBlocks.length; next++) {
          final nb = rawBlocks[next];
          if (nb.kind == GranthaBlockKind.moola ||
              nb.kind == GranthaBlockKind.heading) {
            break;
          }
          if (nb.kind == GranthaBlockKind.bhavartha ||
              nb.kind == GranthaBlockKind.vyakhyana) {
            if (isMuhurtaChintamani && nb.text.trim().isEmpty) continue;
            final prefix = nb.label.isNotEmpty ? '${nb.label}: ' : '';
            meaningParts.add('$prefix${nb.text}');
            if (meaningParts.length >= 2) break;
          }
        }
        enriched.add(b.copyWith(attachedMeaning: meaningParts.join('\n\n')));
      } else {
        enriched.add(b);
      }
    }

    // Re-join any explicit paragraphs inside commentary while trimming empty dividers
    return enriched
        .map((b) => b.kind == GranthaBlockKind.bhavartha ||
                b.kind == GranthaBlockKind.vyakhyana ||
                b.kind == GranthaBlockKind.shabdartha
            ? b.copyWith(
                text: b.text.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim())
            : b)
        .toList();
  }

  static List<GranthaBlock> _splitLeadingHeadingsFromMoola(
    String label,
    List<String> lines,
  ) {
    // Check if leading lines are invocatory titles before actual verse lines
    int splitAt = 0;
    while (splitAt < lines.length - 1) {
      final cur = lines[splitAt];
      if (_sutraStartRegex.hasMatch(cur)) break;
      if (_headingBoundaryRegex.hasMatch(cur) ||
          (cur.startsWith('ಅಥ ') && cur.endsWith('।')) ||
          (cur.length <= 48 &&
              !cur.contains('।') &&
              !cur.contains('॥') &&
              !lines[splitAt + 1].endsWith('॥'))) {
        // Keep short speaker cues like "ಶ್ರೀದೇವ್ಯುವಾಚ" attached to shloka if followed by danda verse,
        // otherwise treat invocation banners like "॥ ಶ್ರೀ ... ನಮಃ ॥" as heading.
        if (_headingBoundaryRegex.hasMatch(cur) || cur.startsWith('ಅಥ ')) {
          splitAt++;
          continue;
        }
      }
      break;
    }

    final result = <GranthaBlock>[];
    if (splitAt > 0) {
      result.add(GranthaBlock(
        kind: GranthaBlockKind.heading,
        text: lines.sublist(0, splitAt).join('\n'),
      ));
    }
    final verseText = lines.sublist(splitAt).join('\n').trim();
    if (verseText.isNotEmpty) {
      result.add(GranthaBlock(
        kind: GranthaBlockKind.moola,
        label: label,
        text: verseText,
      ));
    }
    return result;
  }
}
