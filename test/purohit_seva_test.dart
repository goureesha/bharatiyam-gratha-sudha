import 'package:flutter_test/flutter_test.dart';
import 'package:bharatiyam_gratha_sudha/features/purohit_seva/data/karnataka_districts.dart';
import 'package:bharatiyam_gratha_sudha/features/purohit_seva/data/pooja_master_data.dart';
import 'package:bharatiyam_gratha_sudha/features/purohit_seva/l10n/purohit_l10n.dart';
import 'package:bharatiyam_gratha_sudha/features/purohit_seva/models/purohit_models.dart';
import 'package:bharatiyam_gratha_sudha/features/purohit_seva/utils/contact_launcher.dart';
import 'package:bharatiyam_gratha_sudha/services/scripture_service.dart';

void main() {
  const langs = ['kn', 'en', 'sa', 'hi', 'te', 'ta'];

  group('PoojaMasterData', () {
    test('contains 50 poojas plus OTHER with all 6 languages', () {
      expect(PoojaMasterData.all.length, 51);
      final codes = <String>{};
      for (final p in PoojaMasterData.all) {
        expect(codes.add(p.code), isTrue, reason: 'Duplicate code ${p.code}');
        for (final lang in langs) {
          expect(
            p.names[lang]?.trim().isNotEmpty,
            isTrue,
            reason: 'Missing $lang translation for ${p.code}',
          );
        }
      }
      expect(PoojaMasterData.byCode(PoojaMasterData.otherCode), isNotNull);
    });

    test('labelFor uses custom otherText when code is OTHER', () {
      expect(
        PoojaMasterData.labelFor('OTHER', 'en', otherText: 'Special Vrata'),
        'Special Vrata',
      );
      expect(
        PoojaMasterData.labelFor('GANAPATI_HOMA', 'kn'),
        'ಗಣಪತಿ ಹೋಮ',
      );
    });
  });

  group('KarnatakaDistricts', () {
    test('contains all 31 districts with valid neighbours and 6 languages', () {
      expect(KarnatakaDistricts.all.length, 31);
      for (final d in KarnatakaDistricts.all) {
        for (final lang in langs) {
          expect(
            d.names[lang]?.trim().isNotEmpty,
            isTrue,
            reason: 'Missing $lang for district ${d.code}',
          );
        }
        expect(d.neighbours, isNotEmpty, reason: '${d.code} has no neighbours');
        for (final n in d.neighbours) {
          expect(
            KarnatakaDistricts.byCode(n),
            isNotNull,
            reason: 'Unknown neighbour $n on ${d.code}',
          );
          expect(n, isNot(d.code));
        }
      }
    });
  });

  group('PurohitL10n', () {
    test('supports all 6 languages and resolves shakha and flag labels', () {
      expect(PurohitL10n.supportedLanguages.length, 6);
      for (final lang in langs) {
        expect(PurohitL10n.t('app_title', lang), isNot('app_title'));
        for (final s in PurohitL10n.vedaShakhaCodes) {
          expect(PurohitL10n.shakhaLabel(s, lang), isNot('shakha_$s'));
        }
        for (final f in PurohitL10n.flagReasonCodes) {
          expect(PurohitL10n.flagReasonLabel(f, lang), isNot('flag_$f'));
        }
      }
    });
  });

  group('PurohitProfile work-area & ranking', () {
    final profile = PurohitProfile(
      uid: 'p1',
      email: 'p@gmail.com',
      name: 'Pandit Sharma',
      phone: '9876543210',
      homeDistrict: 'MYSURU',
      workDistricts: const ['MYSURU', 'MANDYA', 'KODAGU'],
      online: true,
      ratingSum: 48,
      ratingCount: 10,
      jobsDone: 20,
      cancellations: 1,
    );

    test('coversJob checks district and online mode accurately', () {
      final localJob = ClientJob(
        id: 'j1',
        clientUid: 'c1',
        clientName: 'Client',
        poojaCode: 'GANAPATI_HOMA',
        mode: 'in_person',
        poojaDate: DateTime.now().add(const Duration(days: 5)),
        district: 'MANDYA',
      );
      final farJob = ClientJob(
        id: 'j2',
        clientUid: 'c1',
        clientName: 'Client',
        poojaCode: 'GANAPATI_HOMA',
        mode: 'in_person',
        poojaDate: DateTime.now().add(const Duration(days: 5)),
        district: 'BIDAR',
      );
      final onlineJob = ClientJob(
        id: 'j3',
        clientUid: 'c1',
        clientName: 'Client',
        poojaCode: 'RUDRABHISHEKA',
        mode: 'online',
        poojaDate: DateTime.now().add(const Duration(days: 5)),
        district: 'BIDAR',
      );

      expect(profile.coversJob(localJob), isTrue);
      expect(profile.coversJob(farJob), isFalse);
      expect(profile.coversJob(onlineJob), isTrue);
    });

    test('cancellations lower rankingScore', () {
      final reliable = PurohitProfile(
        uid: 'p2',
        email: 'p2@gmail.com',
        name: 'Reliable',
        phone: '9876543210',
        homeDistrict: 'MYSURU',
        workDistricts: const ['MYSURU'],
        ratingSum: 48,
        ratingCount: 10,
        jobsDone: 20,
        cancellations: 0,
      );
      expect(reliable.rankingScore, greaterThan(profile.rankingScore));
    });
  });

  group('ContactLauncher', () {
    test('normalizes 10-digit Indian phone numbers', () {
      expect(ContactLauncher.normalizeDigits('98450 12345'), '919845012345');
      expect(ContactLauncher.normalizeDigits('+91 98450-12345'), '919845012345');
    });
  });

  group('ScriptureService hidden Granthas', () {
    test('hides Prashna Marga and Prashna Sangraha parts from public', () {
      expect(
        ScriptureService.isHiddenFromPublic('grantha_prashna_marga_part1'),
        isTrue,
      );
      expect(
        ScriptureService.isHiddenFromPublic('grantha_prashna_marga_part2'),
        isTrue,
      );
      expect(
        ScriptureService.isHiddenFromPublic('grantha_prashna_sangraha_part1'),
        isTrue,
      );
      expect(
        ScriptureService.isHiddenFromPublic('grantha_prashna_sangraha_part2'),
        isTrue,
      );
      expect(
        ScriptureService.isHiddenChapterId('grantha_prashna_marga_part1_a01'),
        isTrue,
      );
      expect(
        ScriptureService.isHiddenChapterId('grantha_prashna_sangraha_part2_a17'),
        isTrue,
      );
      // Prashna Upanishad and other Granthas remain public
      expect(ScriptureService.isHiddenFromPublic('upanishad_prashna'), isFalse);
      expect(ScriptureService.isHiddenChapterId('upanishad_prashna_ch_1'), isFalse);
      expect(ScriptureService.isHiddenFromPublic('grantha_meru_tantram_vol1'), isFalse);
    });
  });
}
