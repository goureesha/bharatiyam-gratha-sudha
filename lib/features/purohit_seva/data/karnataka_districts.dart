class DistrictInfo {
  final String code;
  final Map<String, String> names;
  final List<String> neighbours;

  const DistrictInfo({
    required this.code,
    required this.names,
    required this.neighbours,
  });

  String label(String lang) => names[lang] ?? names['kn'] ?? names['en'] ?? code;
}

class KarnatakaDistricts {
  static const int defaultMaxWorkDistricts = 5;

  static const List<DistrictInfo> all = [
    DistrictInfo(
      code: 'BAGALKOT',
      names: {
        'en': 'Bagalkot',
        'kn': 'ಬಾಗಲಕೋಟೆ',
        'sa': 'बागलकोटः',
        'hi': 'बागलकोट',
        'te': 'బాగల్‌కోట్',
        'ta': 'பாகல்கோட்',
      },
      neighbours: ['BELAGAVI', 'VIJAYAPURA', 'RAICHUR', 'KOPPAL', 'GADAG'],
    ),
    DistrictInfo(
      code: 'BALLARI',
      names: {
        'en': 'Ballari',
        'kn': 'ಬಳ್ಳಾರಿ',
        'sa': 'बल्लारी',
        'hi': 'बल्लारी',
        'te': 'బళ్ళారి',
        'ta': 'பல்லாரி',
      },
      neighbours: ['VIJAYANAGARA', 'KOPPAL', 'RAICHUR', 'CHITRADURGA'],
    ),
    DistrictInfo(
      code: 'BELAGAVI',
      names: {
        'en': 'Belagavi',
        'kn': 'ಬೆಳಗಾವಿ',
        'sa': 'बेलगावी',
        'hi': 'बेलगावी',
        'te': 'బెలగావి',
        'ta': 'பெலகாவி',
      },
      neighbours: [
        'VIJAYAPURA',
        'BAGALKOT',
        'GADAG',
        'DHARWAD',
        'UTTARA_KANNADA',
      ],
    ),
    DistrictInfo(
      code: 'BENGALURU_RURAL',
      names: {
        'en': 'Bengaluru Rural',
        'kn': 'ಬೆಂಗಳೂರು ಗ್ರಾಮಾಂತರ',
        'sa': 'बेङ्गलूरुग्रामीणः',
        'hi': 'बेंगलुरु ग्रामीण',
        'te': 'బెంగళూరు గ్రామీణ',
        'ta': 'பெங்களூரு ஊரகம்',
      },
      neighbours: [
        'BENGALURU_URBAN',
        'CHIKKABALLAPUR',
        'KOLAR',
        'RAMANAGARA',
        'TUMAKURU',
      ],
    ),
    DistrictInfo(
      code: 'BENGALURU_URBAN',
      names: {
        'en': 'Bengaluru Urban',
        'kn': 'ಬೆಂಗಳೂರು ನಗರ',
        'sa': 'बेङ्गलूरुनगरम्',
        'hi': 'बेंगलुरु शहरी',
        'te': 'బెంగళూరు నగరం',
        'ta': 'பெங்களூரு நகரம்',
      },
      neighbours: ['BENGALURU_RURAL', 'RAMANAGARA', 'KOLAR', 'TUMAKURU'],
    ),
    DistrictInfo(
      code: 'BIDAR',
      names: {
        'en': 'Bidar',
        'kn': 'ಬೀದರ್',
        'sa': 'बीदर्',
        'hi': 'बीदर',
        'te': 'బీదర్',
        'ta': 'பீதர்',
      },
      neighbours: ['KALABURAGI'],
    ),
    DistrictInfo(
      code: 'CHAMARAJANAGAR',
      names: {
        'en': 'Chamarajanagar',
        'kn': 'ಚಾಮರಾಜನಗರ',
        'sa': 'चामराजनगरम्',
        'hi': 'चामराजनगर',
        'te': 'చామరాజనగర్',
        'ta': 'சாமராஜநகர்',
      },
      neighbours: ['MYSURU', 'MANDYA', 'RAMANAGARA'],
    ),
    DistrictInfo(
      code: 'CHIKKABALLAPUR',
      names: {
        'en': 'Chikkaballapur',
        'kn': 'ಚಿಕ್ಕಬಳ್ಳಾಪುರ',
        'sa': 'चिक्कबल्लापुरम्',
        'hi': 'चिक्कबल्लापुर',
        'te': 'చిక్కబళ్ళాపూర్',
        'ta': 'சிக்கபள்ளாப்பூர்',
      },
      neighbours: ['BENGALURU_RURAL', 'KOLAR', 'TUMAKURU'],
    ),
    DistrictInfo(
      code: 'CHIKKAMAGALURU',
      names: {
        'en': 'Chikkamagaluru',
        'kn': 'ಚಿಕ್ಕಮಗಳೂರು',
        'sa': 'चिक्कमगलूरु',
        'hi': 'चिक्कमगलुरु',
        'te': 'చిక్కమగళూరు',
        'ta': 'சிக்கமகளூரு',
      },
      neighbours: [
        'SHIVAMOGGA',
        'DAVANAGERE',
        'CHITRADURGA',
        'TUMAKURU',
        'HASSAN',
        'DAKSHINA_KANNADA',
        'UDUPI',
      ],
    ),
    DistrictInfo(
      code: 'CHITRADURGA',
      names: {
        'en': 'Chitradurga',
        'kn': 'ಚಿತ್ರದುರ್ಗ',
        'sa': 'चित्रदुर्गः',
        'hi': 'चित्रदुर्ग',
        'te': 'చిత్రదుర్గ',
        'ta': 'சித்ரதுர்கா',
      },
      neighbours: [
        'BALLARI',
        'VIJAYANAGARA',
        'DAVANAGERE',
        'CHIKKAMAGALURU',
        'TUMAKURU',
      ],
    ),
    DistrictInfo(
      code: 'DAKSHINA_KANNADA',
      names: {
        'en': 'Dakshina Kannada',
        'kn': 'ದಕ್ಷಿಣ ಕನ್ನಡ',
        'sa': 'दक्षिणकन्नडः',
        'hi': 'दक्षिण कन्नड़',
        'te': 'దక్షిణ కన్నడ',
        'ta': 'தட்சிண கன்னடா',
      },
      neighbours: ['UDUPI', 'CHIKKAMAGALURU', 'HASSAN', 'KODAGU'],
    ),
    DistrictInfo(
      code: 'DAVANAGERE',
      names: {
        'en': 'Davanagere',
        'kn': 'ದಾವಣಗೆರೆ',
        'sa': 'दावणगेरे',
        'hi': 'दावणगेरे',
        'te': 'దావణగెరె',
        'ta': 'தாவணகெரே',
      },
      neighbours: [
        'HAVERI',
        'VIJAYANAGARA',
        'CHITRADURGA',
        'CHIKKAMAGALURU',
        'SHIVAMOGGA',
      ],
    ),
    DistrictInfo(
      code: 'DHARWAD',
      names: {
        'en': 'Dharwad',
        'kn': 'ಧಾರವಾಡ',
        'sa': 'धारवाडः',
        'hi': 'धारवाड़',
        'te': 'ధార్వాడ్',
        'ta': 'தார்வாட்',
      },
      neighbours: ['BELAGAVI', 'GADAG', 'HAVERI', 'UTTARA_KANNADA'],
    ),
    DistrictInfo(
      code: 'GADAG',
      names: {
        'en': 'Gadag',
        'kn': 'ಗದಗ',
        'sa': 'गदगः',
        'hi': 'गदग',
        'te': 'గదగ్',
        'ta': 'கதக்',
      },
      neighbours: [
        'BAGALKOT',
        'KOPPAL',
        'VIJAYANAGARA',
        'HAVERI',
        'DHARWAD',
        'BELAGAVI',
      ],
    ),
    DistrictInfo(
      code: 'HASSAN',
      names: {
        'en': 'Hassan',
        'kn': 'ಹಾಸನ',
        'sa': 'हासनम्',
        'hi': 'हासन',
        'te': 'హాసన్',
        'ta': 'ஹாசன்',
      },
      neighbours: [
        'CHIKKAMAGALURU',
        'TUMAKURU',
        'MANDYA',
        'MYSURU',
        'KODAGU',
        'DAKSHINA_KANNADA',
      ],
    ),
    DistrictInfo(
      code: 'HAVERI',
      names: {
        'en': 'Haveri',
        'kn': 'ಹಾವೇರಿ',
        'sa': 'हावेरी',
        'hi': 'हावेरी',
        'te': 'హావేరి',
        'ta': 'ஹாவேரி',
      },
      neighbours: [
        'DHARWAD',
        'GADAG',
        'VIJAYANAGARA',
        'DAVANAGERE',
        'SHIVAMOGGA',
        'UTTARA_KANNADA',
      ],
    ),
    DistrictInfo(
      code: 'KALABURAGI',
      names: {
        'en': 'Kalaburagi',
        'kn': 'ಕಲಬುರಗಿ',
        'sa': 'कलबुरगी',
        'hi': 'कलबुरगी',
        'te': 'కలబురగి',
        'ta': 'கலபுரகி',
      },
      neighbours: ['BIDAR', 'YADGIR', 'VIJAYAPURA'],
    ),
    DistrictInfo(
      code: 'KODAGU',
      names: {
        'en': 'Kodagu',
        'kn': 'ಕೊಡಗು',
        'sa': 'कोडगुः',
        'hi': 'कोडगु',
        'te': 'కొడగు',
        'ta': 'கொடகு',
      },
      neighbours: ['DAKSHINA_KANNADA', 'HASSAN', 'MYSURU'],
    ),
    DistrictInfo(
      code: 'KOLAR',
      names: {
        'en': 'Kolar',
        'kn': 'ಕೋಲಾರ',
        'sa': 'कोलारः',
        'hi': 'कोलार',
        'te': 'కోలార్',
        'ta': 'கோலார்',
      },
      neighbours: ['CHIKKABALLAPUR', 'BENGALURU_RURAL', 'BENGALURU_URBAN'],
    ),
    DistrictInfo(
      code: 'KOPPAL',
      names: {
        'en': 'Koppal',
        'kn': 'ಕೊಪ್ಪಳ',
        'sa': 'कोप्पलः',
        'hi': 'कोप्पल',
        'te': 'కొప్పల్',
        'ta': 'கொப்பள்',
      },
      neighbours: ['BAGALKOT', 'RAICHUR', 'BALLARI', 'VIJAYANAGARA', 'GADAG'],
    ),
    DistrictInfo(
      code: 'MANDYA',
      names: {
        'en': 'Mandya',
        'kn': 'ಮಂಡ್ಯ',
        'sa': 'मण्ड्या',
        'hi': 'मंड्या',
        'te': 'మండ్య',
        'ta': 'மண்டியா',
      },
      neighbours: [
        'HASSAN',
        'TUMAKURU',
        'RAMANAGARA',
        'CHAMARAJANAGAR',
        'MYSURU',
      ],
    ),
    DistrictInfo(
      code: 'MYSURU',
      names: {
        'en': 'Mysuru',
        'kn': 'ಮೈಸೂರು',
        'sa': 'मैसूरु',
        'hi': 'मैसूरु',
        'te': 'మైసూరు',
        'ta': 'மைசூரு',
      },
      neighbours: ['KODAGU', 'HASSAN', 'MANDYA', 'CHAMARAJANAGAR'],
    ),
    DistrictInfo(
      code: 'RAICHUR',
      names: {
        'en': 'Raichur',
        'kn': 'ರಾಯಚೂರು',
        'sa': 'रायचूरु',
        'hi': 'रायचूर',
        'te': 'రాయచూరు',
        'ta': 'ராய்ச்சூர்',
      },
      neighbours: ['YADGIR', 'VIJAYAPURA', 'BAGALKOT', 'KOPPAL', 'BALLARI'],
    ),
    DistrictInfo(
      code: 'RAMANAGARA',
      names: {
        'en': 'Ramanagara',
        'kn': 'ರಾಮನಗರ',
        'sa': 'रामनगरम्',
        'hi': 'रामनगर',
        'te': 'రామనగర',
        'ta': 'ராமநகரா',
      },
      neighbours: [
        'BENGALURU_URBAN',
        'BENGALURU_RURAL',
        'TUMAKURU',
        'MANDYA',
        'CHAMARAJANAGAR',
      ],
    ),
    DistrictInfo(
      code: 'SHIVAMOGGA',
      names: {
        'en': 'Shivamogga',
        'kn': 'ಶಿವಮೊಗ್ಗ',
        'sa': 'शिवमोग्गा',
        'hi': 'शिवमोग्गा',
        'te': 'శివమొగ్గ',
        'ta': 'சிவமொக்கா',
      },
      neighbours: [
        'UTTARA_KANNADA',
        'HAVERI',
        'DAVANAGERE',
        'CHIKKAMAGALURU',
        'UDUPI',
      ],
    ),
    DistrictInfo(
      code: 'TUMAKURU',
      names: {
        'en': 'Tumakuru',
        'kn': 'ತುಮಕೂರು',
        'sa': 'तुमकूरु',
        'hi': 'तुमकुरु',
        'te': 'తుమకూరు',
        'ta': 'தும்கூரு',
      },
      neighbours: [
        'CHITRADURGA',
        'CHIKKAMAGALURU',
        'HASSAN',
        'MANDYA',
        'RAMANAGARA',
        'BENGALURU_RURAL',
        'CHIKKABALLAPUR',
      ],
    ),
    DistrictInfo(
      code: 'UDUPI',
      names: {
        'en': 'Udupi',
        'kn': 'ಉಡುಪಿ',
        'sa': 'उडुपिः',
        'hi': 'उडुपी',
        'te': 'ఉడుపి',
        'ta': 'உடுப்பி',
      },
      neighbours: [
        'UTTARA_KANNADA',
        'SHIVAMOGGA',
        'CHIKKAMAGALURU',
        'DAKSHINA_KANNADA',
      ],
    ),
    DistrictInfo(
      code: 'UTTARA_KANNADA',
      names: {
        'en': 'Uttara Kannada',
        'kn': 'ಉತ್ತರ ಕನ್ನಡ',
        'sa': 'उत्तरकन्नडः',
        'hi': 'उत्तर कन्नड़',
        'te': 'ఉత్తర కన్నడ',
        'ta': 'உத்தர கன்னடா',
      },
      neighbours: ['BELAGAVI', 'DHARWAD', 'HAVERI', 'SHIVAMOGGA', 'UDUPI'],
    ),
    DistrictInfo(
      code: 'VIJAYANAGARA',
      names: {
        'en': 'Vijayanagara',
        'kn': 'ವಿಜಯನಗರ',
        'sa': 'विजयनगरम्',
        'hi': 'विजयनगर',
        'te': 'విజయనగర',
        'ta': 'விஜயநகரா',
      },
      neighbours: [
        'KOPPAL',
        'BALLARI',
        'CHITRADURGA',
        'DAVANAGERE',
        'HAVERI',
        'GADAG',
      ],
    ),
    DistrictInfo(
      code: 'VIJAYAPURA',
      names: {
        'en': 'Vijayapura',
        'kn': 'ವಿಜಯಪುರ',
        'sa': 'विजयपुरम्',
        'hi': 'विजयपुरा',
        'te': 'విజయపుర',
        'ta': 'விஜயபுரா',
      },
      neighbours: ['KALABURAGI', 'YADGIR', 'RAICHUR', 'BAGALKOT', 'BELAGAVI'],
    ),
    DistrictInfo(
      code: 'YADGIR',
      names: {
        'en': 'Yadgir',
        'kn': 'ಯಾದಗಿರಿ',
        'sa': 'यादगिरिः',
        'hi': 'यादगीर',
        'te': 'యాద్గిర్',
        'ta': 'யாத்கிர்',
      },
      neighbours: ['KALABURAGI', 'VIJAYAPURA', 'RAICHUR'],
    ),
  ];

  static final Map<String, DistrictInfo> _byCode = {
    for (final d in all) d.code: d,
  };

  static DistrictInfo? byCode(String code) => _byCode[code];

  static String labelFor(String code, String lang) =>
      _byCode[code]?.label(lang) ?? code;

  static List<DistrictInfo> neighboursOf(String code) {
    final d = _byCode[code];
    if (d == null) return const [];
    return d.neighbours
        .map((c) => _byCode[c])
        .whereType<DistrictInfo>()
        .toList();
  }
}
