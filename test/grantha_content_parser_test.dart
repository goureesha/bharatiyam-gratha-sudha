import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:bharatiyam_gratha_sudha/utils/grantha_content_parser.dart';

void main() {
  group('GranthaContentParser - Muhurta Chintamani scoping', () {
    test(
      'keeps multi-paragraph Kannada anuvada ending in ॥ ೯೨ ॥ inside vyakhyana instead of highlighting as moola',
      () {
        const sample = '''
[ಪುಟ: ೫೭೯]
ಮೂಲ ಪಠ್ಯ:
ಅಥ ಗಮನಕಾಲೇ ಪ್ರಸ್ಥಾನವಸ್ತೂನಿ ಪ್ರಹರ್ಷಿಣೀಛನ್ದಸಾಹ—
ಕಾರ್ಯಾದ್ಯೈರಿಹ ಗಮನಸ್ಯ ಚೇದ್ವಿಲಮ್ಬೋ ಭೂದೇವಾದಿಭಿರುಪವೀತಮಾಯುಧಂ ಚ ।
ಕ್ಷೌರಂ ಚಾಮಲಫಲಮಾಶು ಚಾಲನೀಯಂ ಸರ್ವೇಷಾಂ ಭವತಿ ಯದೇವ ಹೃತ್ಪ್ರಿಯಂ ವಾ ॥ ೯೨ ॥
ಭಾವಾರ್ಥ: ಅವಶ್ಯಕ ಕಾರ್ಯಗಳಿಂದ ವಿಳಂಬವಾದರೆ ಪ್ರಸ್ಥಾನವಸ್ತುಗಳನ್ನು ಕಳುಹಿಸಬೇಕು ॥ ೯೨ ॥
ವ್ಯಾಖ್ಯಾನ:
ಮೂಲ ಪೀಯೂಷಧಾರಾ (ಸಂಸ್ಕೃತ) ವ್ಯಾಖ್ಯಾನ:
ಪೀಯೂಷಧಾರಾ—ಕಾರ್ಯಾದ್ಯೈರಿಹೇತಿ । ಯಥಾ ಬ್ರಾಹ್ಮಣೇನೋಪವೀತಮ್ ।

ಸರ್ವವರ್ಣಾನಾಮಪ್ಯೇಕಮಭೀಷ್ಟಂ ವಸ್ತು ಪ್ರಸ್ಥಾಪನೀಯಮಿತಿ ಪ್ರಕಾರಾನ್ತರಮ್—
ವಾ ಅಥವಾ ಸರ್ವೇಷಾಂ ವರ್ಣಾನಾಂ ಹೃತ್ಪ್ರಿಯಮ್ ॥ ೯೨ ॥
ಪೀಯೂಷಧಾರಾ ವ್ಯಾಖ್ಯಾನದ ಕನ್ನಡ ಅನುವಾದ:
‘ಕಾರ್ಯಾದ್ಯೈರಿಹ’ ಇತ್ಯಾದಿ (೯೨ನೆಯ ಶ್ಲೋಕದ ವ್ಯಾಖ್ಯಾನ). ಯಾತ್ರಾಲಗ್ನದಲ್ಲೇ ಬ್ರಾಹ್ಮಣ ಮೊದಲಾದವರು ಪ್ರಸ್ಥಾಪಿಸಬೇಕು!

ಎಲ್ಲ ವರ್ಣದವರೂ ಒಂದೇ ಅಭೀಷ್ಟ ವಸ್ತುವನ್ನು ಪ್ರಸ್ಥಾಪಿಸಬಹುದೆಂಬ ಪ್ರಕಾರಾಂತರ —
‘ವಾ’ ಅಂದರೆ ಅಥವಾ ಎಲ್ಲ ವರ್ಣದವರಿಗೂ ಯಾವುದು ಹೃದಯಪ್ರಿಯವೋ ಅದನ್ನೇ ಪ್ರಸ್ಥಾಪಿಸಬೇಕು! ನಾರದರೂ ಹೇಳುತ್ತಾರೆ:— “ಕೊಡೆ, ಧ್ವಜ, ವಾಹನಗಳಿಂದ ಕೂಡಿದ ನಿರ್ಗಮನವನ್ನು (ಪ್ರಸ್ಥಾನವನ್ನು) ಮಾಡಿಸಬೇಕು” ಎಂದು ॥ ೯೨ ॥

ಮೂಲ ಪಠ್ಯ:
ಅಥ ಸ್ವಯಂ ಗಮನೇ ಕಿಯದ್ದೂರಂ ಪ್ರಸ್ಥಾನಂ ಕಾರ್ಯಮಿತ್ಯೇತದಾಶಂಕ್ಯ ಪ್ರಾಚ್ಯಮತೇನ ಪ್ರಸ್ಥಾನಪರಿಮಾಣಂ ಮನ್ದಾಕ್ರಾನ್ತಾಛನ್ದಸಾಹ—
ಗೇಹಾದ್ಗೇಹಾನ್ತರಮಪಿ ಗಮಸ್ತರ್ಹಿ ಯಾತ್ರೇತಿ ಗರ್ಗಃ
ಸೀಮ್ನಃ ಸೀಮಾನ್ತರಮಪಿ ಭೃಗುರ್ವಾಣವಿಕ್ಷೇಪಮಾತ್ರಮ್ ।
ಪ್ರಸ್ಥಾನಂ ಸ್ಯಾದಿತಿ ಕಥಯತೇಽಥೋ ಭರದ್ವಾಜ ಏವಂ
ಯಾತ್ರಾ ಕಾರ್ಯಾ ಬಹಿರಿಹ ಪುರಾತ್ಸ್ಯಾದ್ವಸಿಷ್ಠೋ ಬ್ರವೀತಿ ॥ ೯೩ ॥
ಭಾವಾರ್ಥ: ಪ್ರಸ್ಥಾನಪರಿಮಾಣವನ್ನು ಹೇಳುತ್ತಾರೆ ॥ ೯೩ ॥
''';

        final blocks = GranthaContentParser.parse(
          sample,
          chapterId: 'grantha_muhurta_chintamani_c11',
        );

        final moolaBlocks =
            blocks.where((b) => b.kind == GranthaBlockKind.moola).toList();
        expect(moolaBlocks.length, 2);
        expect(moolaBlocks[0].text, contains('ಕಾರ್ಯಾದ್ಯೈರಿಹ'));
        expect(moolaBlocks[1].text, contains('ಗೇಹಾದ್ಗೇಹಾನ್ತರಮಪಿ'));
        expect(
          moolaBlocks.any((b) => b.text.contains('ಎಲ್ಲ ವರ್ಣದವರೂ ಒಂದೇ ಅಭೀಷ್ಟ')),
          isFalse,
        );

        final kannadaVyak = blocks.firstWhere(
          (b) =>
              b.kind == GranthaBlockKind.vyakhyana &&
              b.label.contains('ಕನ್ನಡ ಅನುವಾದ'),
        );
        expect(kannadaVyak.text, contains('‘ಕಾರ್ಯಾದ್ಯೈರಿಹ’'));
        expect(kannadaVyak.text, contains('ಎಲ್ಲ ವರ್ಣದವರೂ ಒಂದೇ ಅಭೀಷ್ಟ'));
        expect(kannadaVyak.text, contains('ಮಾಡಿಸಬೇಕು” ಎಂದು ॥ ೯೨ ॥'));

        // Empty 'ವ್ಯಾಖ್ಯಾನ:' wrapper should not swallow the attached Piyushadhara meaning.
        expect(moolaBlocks[0].attachedMeaning, contains('ಭಾವಾರ್ಥ:'));
        expect(moolaBlocks[0].attachedMeaning, contains('ಪೀಯೂಷಧಾರಾ'));
      },
    );

    test(
      'preserves vyakhyana context after tables and keeps inline (ಟಿಪ್ಪಣಿ: ...) notes intact',
      () {
        const sample = '''
[ಪುಟ: ೫೧೨]
ವ್ಯಾಖ್ಯಾನ:
ಮೂಲ ಪೀಯೂಷಧಾರಾ (ಸಂಸ್ಕೃತ) ವ್ಯಾಖ್ಯಾನ:
| ಸೂ. | ಚಂ. |
|---|---|
| ೫೮ | ೧೮೦ |

ಉಕ್ತಂ ಚ ಕೇಶವಾರ್ಕೇಣ—‘ಕುಜಾದಿಕಾನಾಮಪಿ ಬಿಮ್ಬಲಿಪ್ತಾಃ ಷಷ್ಟ್ಯಾ ಗುಣಾಃ ॥’ ಇತಿ ।
ಪೀಯೂಷಧಾರಾ ವ್ಯಾಖ್ಯಾನದ ಕನ್ನಡ ಅನುವಾದ:
| ಮೋಕ್ಷ | ರೋಹಿಣಿ |
|---|---|
| ಕಾಮ | ಕೃತ್ತಿಕಾ |
(ಟಿಪ್ಪಣಿ: ಮುದ್ರಿತ ಚಕ್ರದ ಕ್ರಮವಿದು.)
''';

        final blocks = GranthaContentParser.parse(
          sample,
          chapterId: 'grantha_muhurta_chintamani_c11',
        );

        expect(
          blocks.where((b) => b.kind == GranthaBlockKind.moola),
          isEmpty,
        );
        expect(
          blocks.where((b) => b.kind == GranthaBlockKind.prose),
          isEmpty,
        );
        expect(
          blocks.where((b) => b.label == '(ಟಿಪ್ಪಣಿ'),
          isEmpty,
        );

        final vyakBlocks =
            blocks.where((b) => b.kind == GranthaBlockKind.vyakhyana).toList();
        expect(
          vyakBlocks.any((b) => b.text.contains('ಉಕ್ತಂ ಚ ಕೇಶವಾರ್ಕೇಣ')),
          isTrue,
        );
        expect(
          vyakBlocks.any((b) => b.text.contains('(ಟಿಪ್ಪಣಿ: ಮುದ್ರಿತ ಚಕ್ರದ ಕ್ರಮವಿದು.)')),
          isTrue,
        );
      },
    );

    test(
      'preserves existing Bodhayana sutra detection when chapterId is not Muhurta Chintamani',
      () {
        const bodhayanaSample = '''
॥ ೧ ॥ ಅಥಾತಃ ಪಞ್ಚಮೀಶ್ರಾದ್ಧಂ ವ್ಯಾಖ್ಯಾಸ್ಯಾಮಃ ॥
ಶಬ್ದಾರ್ಥ:
• ಅಥ - ಇನ್ನು ಮುಂದೆ
ಭಾವಾರ್ಥ: ಪಂಚಮೀಶ್ರಾದ್ಧ ವಿಧಿಯನ್ನು ವಿವರಿಸುತ್ತೇವೆ.
ವ್ಯಾಖ್ಯಾನ (ಬೌಧಾಯನ ಶೇಷವಿವರಣ):
ಶ್ರೌತ-ಗೃಹ್ಯ ಸಂಪ್ರದಾಯದ ಕ್ರಮವಾಗಿದೆ.

॥ ೨ ॥ ಮನಸಾ ಸಙ್ಕಲ್ಪೇ ಕೃತೇ ಸಾಯಮನಶನಃ ॥
ಶಬ್ದಾರ್ಥ:
• ಮನಸಾ - ಮನಸ್ಸಿನಿಂದ
ಭಾವಾರ್ಥ: ಉಪವಾಸವ್ರತವನ್ನು ಆಚರಿಸಬೇಕು.
''';

        for (final id in [null, 'grantha_bodhayana_shesha_p2_a1']) {
          final blocks = GranthaContentParser.parse(
            bodhayanaSample,
            chapterId: id,
          );
          final moolas =
              blocks.where((b) => b.kind == GranthaBlockKind.moola).toList();
          expect(moolas.length, 2, reason: 'Failed for chapterId=$id');
          expect(moolas[1].text, contains('॥ ೨ ॥'));
        }
      },
    );

    test(
      'parses all 14 real Muhurta Chintamani chapters with zero false prose or commentary shlokas',
      () {
        for (int idx = 0; idx <= 13; idx++) {
          final chap = idx.toString().padLeft(2, '0');
          final chapterId = 'grantha_muhurta_chintamani_c$chap';
          final file = File('assets/data/chapters/$chapterId.txt');
          expect(file.existsSync(), isTrue, reason: 'Missing ${file.path}');

          final blocks = GranthaContentParser.parse(
            file.readAsStringSync(),
            chapterId: chapterId,
          );

          final moolas =
              blocks.where((b) => b.kind == GranthaBlockKind.moola).toList();
          expect(moolas, isNotEmpty, reason: 'No moola blocks in $chapterId');
          expect(
            blocks.where((b) => b.kind == GranthaBlockKind.prose),
            isEmpty,
            reason: 'Unexpected prose block in $chapterId',
          );
          for (final m in moolas) {
            expect(
              m.text.contains('ಇತ್ಯಾದಿ ('),
              isFalse,
              reason: 'Commentary leaked into moola in $chapterId: ${m.text}',
            );
            expect(
              m.text.startsWith('ಪೀಯೂಷಧಾರಾ—'),
              isFalse,
              reason: 'Sanskrit commentary leaked into moola in $chapterId',
            );
          }
        }
      },
    );
  });

  group('GranthaContentParser - Baudhayana Prayoga Ratna Mala (no-highlight)', () {
    test(
      'keeps all prayoga prose, Kannada mantras with dandas/numbers, and footnotes unhighlighted as prose/heading',
      () {
        const sample = '''
[ಪುಟ: ೧೯೯]
(ಮುದ್ರಿತ ಪತ್ರ: ೯೪)
॥ ಜಾತಕರ್ಮಪ್ರಯೋಗಃ ॥

ಅನಂತರ ಮೃತ್ಯುದೇವತಾ ಆಜ್ಯಾಹುತಿಗಳನ್ನು ಹೋಮ ಮಾಡಬೇಕು.

ಓಂ ಸದ್ಯಶ್ಚಕಮಾನಾಯ । ಪ್ರವೇಪಾನಾಯ ಮೃತ್ಯವೇ । ಪ್ರಾಸ್ಮಾ ಆಶಾ ಅಶೃಣ್ವನ್ । ಕಾಮೇನಾಜನಯನ್ಪುನಃ ಸ್ವಾಹಾ ॥ ಮೃತ್ಯವ ಇದಮ್ ॥ ೧ ॥

ಓಂ ಹರಿಗ್ಂ ಹರನ್ತಮನುಯನ್ತಿ ದೇವಾ ವಿಶ್ವಸ್ಯಾಶಾನಂ ವೃಷಭಂ ಮತೀನಾಮ್ । ಬ್ರಹ್ಮ ಸರ್ರೂಪಮನುಮೇದಮಾಗಾದಯನಂ ಮಾ ವಿವಧೀರ್ವಿಕ್ರಮಸ್ವೋಶಂ ಮಾ ಛಿದೋ ಮೃತ್ಯೋ ಮಾ ವಧೀರ್ಮಾ ಮೇ ಬಲಂ ವಿವೃಹೋ ಮಾ ಪ್ರಮೋಷೀಃ । ಪ್ರಜಾಂ ಮಾ ಮೇ ರೀರಿಷ ಆಯುರುಗ್ರ ನೃಚಕ್ಷಸಂ ಸಾ ಹವಿಷಾ ವಿಧೇಮ ಸ್ವಾಹಾ ॥ ಮೃತ್ಯವ ಇದಮ್ ॥

ಟಿಪ್ಪಣಿ: ಇಲ್ಲಿ 'ವಿವಾಹಮ್' ಎಂಬುದಕ್ಕೆ 'ರಂಭೆಯ ವಿವಾಹ' ಎಂಬುದು ಶೇಷಾರ್ಥವು.

ತದನಂತರ ವ್ಯಾಹೃತಿಹೋಮವನ್ನು ಮಾಡಿ ಪಕ್ವಹೋಮವನ್ನು ಆಚರಿಸಬೇಕು.
''';

        final blocks = GranthaContentParser.parse(
          sample,
          chapterId: 'grantha_baudhayana_prayoga_ratna_mala_c07',
        );

        expect(blocks.where((b) => b.kind == GranthaBlockKind.moola), isEmpty);
        expect(blocks.where((b) => b.kind == GranthaBlockKind.shabdartha), isEmpty);
        expect(blocks.where((b) => b.kind == GranthaBlockKind.bhavartha), isEmpty);
        expect(blocks.where((b) => b.kind == GranthaBlockKind.vyakhyana), isEmpty);

        expect(
          blocks.where((b) => b.kind == GranthaBlockKind.heading).map((b) => b.text),
          contains('॥ ಜಾತಕರ್ಮಪ್ರಯೋಗಃ ॥'),
        );

        final proseBlocks =
            blocks.where((b) => b.kind == GranthaBlockKind.prose).toList();
        expect(proseBlocks.length, 5);
        expect(proseBlocks[1].text, contains('ಮೃತ್ಯವ ಇದಮ್ ॥ ೧ ॥'));
        expect(proseBlocks[3].label, 'ಟಿಪ್ಪಣಿ');
        expect(proseBlocks[3].text, contains('ರಂಭೆಯ ವಿವಾಹ'));
        expect(proseBlocks[4].label, isEmpty);
        expect(proseBlocks[4].text, contains('ತದನಂತರ ವ್ಯಾಹೃತಿಹೋಮವನ್ನು'));
      },
    );

    test(
      'parses all 16 real Baudhayana Prayoga Ratna Mala chapters with zero moola highlighting and no misparsed mantra headings',
      () {
        for (int idx = 0; idx <= 15; idx++) {
          final chap = idx.toString().padLeft(2, '0');
          final chapterId = 'grantha_baudhayana_prayoga_ratna_mala_c$chap';
          final file = File('assets/data/chapters/$chapterId.txt');
          expect(file.existsSync(), isTrue, reason: 'Missing ${file.path}');

          final blocks = GranthaContentParser.parse(
            file.readAsStringSync(),
            chapterId: chapterId,
          );

          expect(
            blocks.where((b) => b.kind == GranthaBlockKind.moola),
            isEmpty,
            reason: 'Unexpected moola highlight in $chapterId',
          );
          expect(
            blocks.where((b) => b.kind == GranthaBlockKind.shabdartha),
            isEmpty,
            reason: 'Unexpected shabdartha block in $chapterId',
          );
          expect(
            blocks.where((b) => b.kind == GranthaBlockKind.bhavartha),
            isEmpty,
            reason: 'Unexpected bhavartha block in $chapterId',
          );
          expect(
            blocks.where((b) => b.kind == GranthaBlockKind.vyakhyana),
            isEmpty,
            reason: 'Unexpected vyakhyana block in $chapterId',
          );
          expect(
            blocks.where((b) => b.kind == GranthaBlockKind.prose),
            isNotEmpty,
            reason: 'No prose blocks parsed in $chapterId',
          );
          for (final h in blocks.where((b) => b.kind == GranthaBlockKind.heading)) {
            expect(
              h.text.contains('ಸ್ವಾಹಾ'),
              isFalse,
              reason: 'Mantra misparsed as heading in $chapterId: ${h.text}',
            );
            expect(
              h.text.contains('ಇದಮ್'),
              isFalse,
              reason: 'Devata-tyaga misparsed as heading in $chapterId: ${h.text}',
            );
          }
        }
      },
    );

    test(
      'keeps mid-paragraph page-break prose fragments unhighlighted and not promoted to centered headings',
      () {
        const sample = '''
ಅಧ್ಯಾಯ ೯ — ಉಪನಯನ

[ಪುಟ: ೨೧೩] (ಮುದ್ರಿತ ಪತ್ರ: ೧೦೧)
ಪಾರಿಜಾತೇ
[ಪುಟ: ೨೧೪] (ಮುದ್ರಿತ ಪತ್ರ: ೧೦೧ರ ಹಿಂಬದಿ)
‘ಕುಮಾರಸ್ಯ ದ್ವಿತೀಯೇಽಬ್ದೇ...’ ಇತಿ ॥
''';
        final blocks = GranthaContentParser.parse(
          sample,
          chapterId: 'grantha_baudhayana_prayoga_ratna_mala_moola_c09',
        );
        expect(
          blocks.where((b) => b.kind == GranthaBlockKind.heading).map((b) => b.text),
          equals(['ಅಧ್ಯಾಯ ೯ — ಉಪನಯನ']),
        );
        expect(
          blocks.where((b) => b.kind == GranthaBlockKind.prose).map((b) => b.text),
          contains('ಪಾರಿಜಾತೇ'),
        );
      },
    );

    test(
      'parses all 16 real Baudhayana Prayoga Ratna Mala Moola chapters with zero moola highlighting and no misparsed fragments',
      () {
        for (int idx = 0; idx <= 15; idx++) {
          final chap = idx.toString().padLeft(2, '0');
          final chapterId = 'grantha_baudhayana_prayoga_ratna_mala_moola_c$chap';
          final file = File('assets/data/chapters/$chapterId.txt');
          expect(file.existsSync(), isTrue, reason: 'Missing ${file.path}');

          final blocks = GranthaContentParser.parse(
            file.readAsStringSync(),
            chapterId: chapterId,
          );

          expect(
            blocks.where((b) => b.kind == GranthaBlockKind.moola),
            isEmpty,
            reason: 'Unexpected moola highlight in $chapterId',
          );
          expect(
            blocks.where((b) => b.kind == GranthaBlockKind.shabdartha),
            isEmpty,
            reason: 'Unexpected shabdartha block in $chapterId',
          );
          expect(
            blocks.where((b) => b.kind == GranthaBlockKind.bhavartha),
            isEmpty,
            reason: 'Unexpected bhavartha block in $chapterId',
          );
          expect(
            blocks.where((b) => b.kind == GranthaBlockKind.vyakhyana),
            isEmpty,
            reason: 'Unexpected vyakhyana block in $chapterId',
          );
          expect(
            blocks.where((b) => b.kind == GranthaBlockKind.prose),
            isNotEmpty,
            reason: 'No prose blocks parsed in $chapterId',
          );
          for (final h in blocks.where((b) => b.kind == GranthaBlockKind.heading)) {
            expect(
              h.text.contains('ಸ್ವಾಹಾ'),
              isFalse,
              reason: 'Mantra misparsed as heading in $chapterId: ${h.text}',
            );
            expect(
              h.text.contains('ಪಾರಿಜಾತೇ'),
              isFalse,
              reason: 'Mid-page fragment misparsed as heading in $chapterId: ${h.text}',
            );
            expect(
              h.text.contains('॥'),
              isFalse,
              reason: 'Sanskrit danda text misparsed as heading in $chapterId: ${h.text}',
            );
          }
        }
      },
    );
  });
}
