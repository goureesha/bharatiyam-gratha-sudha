enum PoojaCategory {
  homa,
  shanti,
  vrata,
  parayana,
  samskara,
  homeBusiness,
  apara,
  other,
}

enum OnlineSuitability {
  remote,
  guided,
  inPersonOnly,
}

class PoojaItem {
  final String code;
  final PoojaCategory category;
  final OnlineSuitability onlineSuitability;
  final Map<String, String> names;

  const PoojaItem({
    required this.code,
    required this.category,
    required this.onlineSuitability,
    required this.names,
  });

  String label(String lang) => names[lang] ?? names['kn'] ?? names['en'] ?? code;

  bool get supportsOnline => onlineSuitability != OnlineSuitability.inPersonOnly;

  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (code.toLowerCase().contains(q)) return true;
    for (final v in names.values) {
      if (v.toLowerCase().contains(q)) return true;
    }
    return false;
  }
}

class PoojaMasterData {
  static const String otherCode = 'OTHER';

  static const List<PoojaItem> all = [
    // A. Homas
    PoojaItem(
      code: 'GANAPATI_HOMA',
      category: PoojaCategory.homa,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Ganapati Homa',
        'kn': 'ಗಣಪತಿ ಹೋಮ',
        'sa': 'गणपतिहोमः',
        'hi': 'गणपति होम',
        'te': 'గణపతి హోమం',
        'ta': 'கணபதி ஹோமம்',
      },
    ),
    PoojaItem(
      code: 'NAVAGRAHA_HOMA',
      category: PoojaCategory.homa,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Navagraha Homa',
        'kn': 'ನವಗ್ರಹ ಹೋಮ',
        'sa': 'नवग्रहहोमः',
        'hi': 'नवग्रह होम',
        'te': 'నవగ్రహ హోమం',
        'ta': 'நவக்கிரக ஹோமம்',
      },
    ),
    PoojaItem(
      code: 'MRITYUNJAYA_HOMA',
      category: PoojaCategory.homa,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Mrityunjaya Homa',
        'kn': 'ಮೃತ್ಯುಂಜಯ ಹೋಮ',
        'sa': 'मृत्युञ्जयहोमः',
        'hi': 'महामृत्युंजय होम',
        'te': 'మృత్యుంజయ హోమం',
        'ta': 'மிருத்யுஞ்ஜய ஹோமம்',
      },
    ),
    PoojaItem(
      code: 'SUDARSHANA_HOMA',
      category: PoojaCategory.homa,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Sudarshana Homa',
        'kn': 'ಸುದರ್ಶನ ಹೋಮ',
        'sa': 'सुदर्शनहोमः',
        'hi': 'सुदर्शन होम',
        'te': 'సుదర్శన హోమం',
        'ta': 'சுதர்சன ஹோமம்',
      },
    ),
    PoojaItem(
      code: 'CHANDI_HOMA',
      category: PoojaCategory.homa,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Chandi Homa',
        'kn': 'ಚಂಡೀ ಹೋಮ',
        'sa': 'चण्डीहोमः',
        'hi': 'चंडी होम',
        'te': 'చండీ హోమం',
        'ta': 'சண்டி ஹோமம்',
      },
    ),
    PoojaItem(
      code: 'DHANVANTARI_HOMA',
      category: PoojaCategory.homa,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Dhanvantari Homa',
        'kn': 'ಧನ್ವಂತರಿ ಹೋಮ',
        'sa': 'धन्वन्तरिहोमः',
        'hi': 'धन्वंतरि होम',
        'te': 'ధన్వంతరి హోమం',
        'ta': 'தன்வந்திரி ஹோமம்',
      },
    ),
    PoojaItem(
      code: 'AYUSHYA_HOMA',
      category: PoojaCategory.homa,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Ayushya Homa',
        'kn': 'ಆಯುಷ್ಯ ಹೋಮ',
        'sa': 'आयुष्यहोमः',
        'hi': 'आयुष्य होम',
        'te': 'ఆయుష్య హోమం',
        'ta': 'ஆயுஷ்ய ஹோமம்',
      },
    ),
    PoojaItem(
      code: 'LAKSHMI_KUBERA_HOMA',
      category: PoojaCategory.homa,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Lakshmi Kubera Homa',
        'kn': 'ಲಕ್ಷ್ಮೀ ಕುಬೇರ ಹೋಮ',
        'sa': 'लक्ष्मीकुबेरहोमः',
        'hi': 'लक्ष्मी कुबेर होम',
        'te': 'లక్ష్మీ కుబేర హోమం',
        'ta': 'லட்சுமி குபேர ஹோமம்',
      },
    ),
    PoojaItem(
      code: 'RUDRA_HOMA',
      category: PoojaCategory.homa,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Rudra Homa',
        'kn': 'ರುದ್ರ ಹೋಮ',
        'sa': 'रुद्रहोमः',
        'hi': 'रुद्र होम',
        'te': 'రుద్ర హోమం',
        'ta': 'ருத்ர ஹோமம்',
      },
    ),
    PoojaItem(
      code: 'VASTU_SHANTI',
      category: PoojaCategory.homa,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Vastu Shanti',
        'kn': 'ವಾಸ್ತು ಶಾಂತಿ',
        'sa': 'वास्तुशान्तिः',
        'hi': 'वास्तु शांति',
        'te': 'వాస్తు శాంతి',
        'ta': 'வாஸ்து சாந்தி',
      },
    ),

    // B. Dosha Shanti & Pratishtha
    PoojaItem(
      code: 'SARPA_SAMSKARA',
      category: PoojaCategory.shanti,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Sarpa Samskara',
        'kn': 'ಸರ್ಪ ಸಂಸ್ಕಾರ',
        'sa': 'सर्पसंस्कारः',
        'hi': 'सर्प संस्कार',
        'te': 'సర్ప సంస్కారం',
        'ta': 'சர்ப்ப சம்ஸ்காரம்',
      },
    ),
    PoojaItem(
      code: 'KALASARPA_SHANTI',
      category: PoojaCategory.shanti,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Kalasarpa Dosha Shanti',
        'kn': 'ಕಾಲಸರ್ಪ ದೋಷ ಶಾಂತಿ',
        'sa': 'कालसर्पदोषशान्तिः',
        'hi': 'कालसर्प दोष शांति',
        'te': 'కాలసర్ప దోష శాంతి',
        'ta': 'காலசர்ப்ப தோஷ சாந்தி',
      },
    ),
    PoojaItem(
      code: 'SHANI_SHANTI',
      category: PoojaCategory.shanti,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Shani Shanti',
        'kn': 'ಶನಿ ಶಾಂತಿ',
        'sa': 'शनिशान्तिः',
        'hi': 'शनि शांति पूजा',
        'te': 'శని శాంతి',
        'ta': 'சனி சாந்தி',
      },
    ),
    PoojaItem(
      code: 'NAGA_PRATISHTHA',
      category: PoojaCategory.shanti,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Naga Pratishtha',
        'kn': 'ನಾಗ ಪ್ರತಿಷ್ಠೆ',
        'sa': 'नागप्रतिष्ठा',
        'hi': 'नाग प्रतिष्ठा',
        'te': 'నాగ ప్రతిష్ఠ',
        'ta': 'நாக பிரதிஷ்டை',
      },
    ),

    // C. Poojas & Vratas
    PoojaItem(
      code: 'SATYANARAYANA',
      category: PoojaCategory.vrata,
      onlineSuitability: OnlineSuitability.guided,
      names: {
        'en': 'Satyanarayana Pooja',
        'kn': 'ಸತ್ಯನಾರಾಯಣ ಪೂಜೆ',
        'sa': 'सत्यनारायणपूजा',
        'hi': 'सत्यनारायण पूजा',
        'te': 'సత్యనారాయణ వ్రతం',
        'ta': 'சத்யநாராயண பூஜை',
      },
    ),
    PoojaItem(
      code: 'GANESHA_CHATURTHI',
      category: PoojaCategory.vrata,
      onlineSuitability: OnlineSuitability.guided,
      names: {
        'en': 'Ganesha Chaturthi Pooja',
        'kn': 'ಗಣೇಶ ಚತುರ್ಥಿ ಪೂಜೆ',
        'sa': 'गणेशचतुर्थीपूजा',
        'hi': 'गणेश चतुर्थी पूजा',
        'te': 'వినాయక చవితి పూజ',
        'ta': 'விநாயகர் சதுர்த்தி பூஜை',
      },
    ),
    PoojaItem(
      code: 'VARAMAHALAKSHMI',
      category: PoojaCategory.vrata,
      onlineSuitability: OnlineSuitability.guided,
      names: {
        'en': 'Varamahalakshmi Vrata',
        'kn': 'ವರಮಹಾಲಕ್ಷ್ಮೀ ವ್ರತ',
        'sa': 'वरमहालक्ष्मीव्रतम्',
        'hi': 'वरलक्ष्मी व्रत',
        'te': 'వరలక్ష్మీ వ్రతం',
        'ta': 'வரலட்சுமி விரதம்',
      },
    ),
    PoojaItem(
      code: 'DEEPAVALI_LAKSHMI',
      category: PoojaCategory.vrata,
      onlineSuitability: OnlineSuitability.guided,
      names: {
        'en': 'Deepavali Lakshmi Pooja',
        'kn': 'ದೀಪಾವಳಿ ಲಕ್ಷ್ಮೀ ಪೂಜೆ',
        'sa': 'दीपावलीलक्ष्मीपूजा',
        'hi': 'दीपावली लक्ष्मी पूजा',
        'te': 'దీపావళి లక్ష్మీ పూజ',
        'ta': 'தீபாவளி லட்சுமி பூஜை',
      },
    ),
    PoojaItem(
      code: 'SWARNA_GAURI',
      category: PoojaCategory.vrata,
      onlineSuitability: OnlineSuitability.guided,
      names: {
        'en': 'Swarna Gauri Vrata',
        'kn': 'ಸ್ವರ್ಣಗೌರೀ ವ್ರತ',
        'sa': 'स्वर्णगौरीव्रतम्',
        'hi': 'स्वर्ण गौरी व्रत',
        'te': 'స్వర్ణ గౌరీ వ్రతం',
        'ta': 'ஸ்வர்ண கௌரி விரதம்',
      },
    ),
    PoojaItem(
      code: 'SARASWATI_POOJA',
      category: PoojaCategory.vrata,
      onlineSuitability: OnlineSuitability.guided,
      names: {
        'en': 'Saraswati Pooja',
        'kn': 'ಸರಸ್ವತೀ ಪೂಜೆ',
        'sa': 'सरस्वतीपूजा',
        'hi': 'सरस्वती पूजा',
        'te': 'సరస్వతీ పూజ',
        'ta': 'சரஸ்வதி பூஜை',
      },
    ),
    PoojaItem(
      code: 'NAVARATRI_DURGA',
      category: PoojaCategory.vrata,
      onlineSuitability: OnlineSuitability.guided,
      names: {
        'en': 'Navaratri Durga Pooja',
        'kn': 'ನವರಾತ್ರಿ ದುರ್ಗಾ ಪೂಜೆ',
        'sa': 'नवरात्रदुर्गापूजा',
        'hi': 'नवरात्रि दुर्गा पूजा',
        'te': 'నవరాత్రి దుర్గా పూజ',
        'ta': 'நவராத்திரி துர்கா பூஜை',
      },
    ),
    PoojaItem(
      code: 'RUDRABHISHEKA',
      category: PoojaCategory.vrata,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Rudrabhisheka',
        'kn': 'ರುದ್ರಾಭಿಷೇಕ',
        'sa': 'रुद्राभिषेकः',
        'hi': 'रुद्राभिषेक',
        'te': 'రుద్రాభిషేకం',
        'ta': 'ருத்ராபிஷேகம்',
      },
    ),
    PoojaItem(
      code: 'ANANTA_VRATA',
      category: PoojaCategory.vrata,
      onlineSuitability: OnlineSuitability.guided,
      names: {
        'en': 'Ananta Padmanabha Vrata',
        'kn': 'ಅನಂತ ಪದ್ಮನಾಭ ವ್ರತ',
        'sa': 'अनन्तपद्मनाभव्रतम्',
        'hi': 'अनंत चतुर्दशी व्रत',
        'te': 'అనంత పద్మనాభ వ్రతం',
        'ta': 'அனந்த பத்மநாப விரதம்',
      },
    ),
    PoojaItem(
      code: 'TULASI_VIVAHA',
      category: PoojaCategory.vrata,
      onlineSuitability: OnlineSuitability.guided,
      names: {
        'en': 'Tulasi Vivaha',
        'kn': 'ತುಳಸೀ ವಿವಾಹ',
        'sa': 'तुलसीविवाहः',
        'hi': 'तुलसी विवाह',
        'te': 'తులసీ కళ్యాణం',
        'ta': 'துளசி கல்யாணம்',
      },
    ),
    PoojaItem(
      code: 'SHIVARATRI_POOJA',
      category: PoojaCategory.vrata,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Maha Shivaratri Pooja',
        'kn': 'ಮಹಾಶಿವರಾತ್ರಿ ಪೂಜೆ',
        'sa': 'महाशिवरात्रिपूजा',
        'hi': 'महाशिवरात्रि पूजा',
        'te': 'మహాశివరాత్రి పూజ',
        'ta': 'மகா சிவராத்திரி பூஜை',
      },
    ),
    PoojaItem(
      code: 'KUMKUMARCHANA',
      category: PoojaCategory.vrata,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Lalita Sahasranama Kumkumarchana',
        'kn': 'ಲಲಿತಾ ಸಹಸ್ರನಾಮ ಕುಂಕುಮಾರ್ಚನೆ',
        'sa': 'ललितासहस्रनामकुङ्कुमार्चनम्',
        'hi': 'ललिता सहस्रनाम कुंकुमार्चन',
        'te': 'లలితా సహస్రనామ కుంకుమార్చన',
        'ta': 'லலிதா சஹஸ்ரநாம குங்குமார்ச்சனை',
      },
    ),
    PoojaItem(
      code: 'SRINIVASA_KALYANA',
      category: PoojaCategory.vrata,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Srinivasa Kalyana',
        'kn': 'ಶ್ರೀನಿವಾಸ ಕಲ್ಯಾಣ',
        'sa': 'श्रीनिवासकल्याणम्',
        'hi': 'श्रीनिवास कल्याणम्',
        'te': 'శ్రీనివాస కళ్యాణం',
        'ta': 'ஸ்ரீநிவாச கல்யாணம்',
      },
    ),

    // D. Parayana
    PoojaItem(
      code: 'VISHNU_SAHASRANAMA',
      category: PoojaCategory.parayana,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Vishnu Sahasranama Parayana',
        'kn': 'ವಿಷ್ಣು ಸಹಸ್ರನಾಮ ಪಾರಾಯಣ',
        'sa': 'विष्णुसहस्रनामपारायणम्',
        'hi': 'विष्णु सहस्रनाम पाठ',
        'te': 'విష్ణు సహస్రనామ పారాయణ',
        'ta': 'விஷ்ணு சஹஸ்ரநாம பாராயணம்',
      },
    ),
    PoojaItem(
      code: 'SUNDARAKANDA',
      category: PoojaCategory.parayana,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Sundarakanda Parayana',
        'kn': 'ಸುಂದರಕಾಂಡ ಪಾರಾಯಣ',
        'sa': 'सुन्दरकाण्डपारायणम्',
        'hi': 'सुंदरकांड पाठ',
        'te': 'సుందరకాండ పారాయణ',
        'ta': 'சுந்தரகாண்ட பாராயணம்',
      },
    ),
    PoojaItem(
      code: 'BHAGAVATA_SAPTAHA',
      category: PoojaCategory.parayana,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Bhagavata Saptaha',
        'kn': 'ಭಾಗವತ ಸಪ್ತಾಹ',
        'sa': 'भागवतसप्ताहः',
        'hi': 'भागवत सप्ताह कथा',
        'te': 'భాగవత సప్తాహం',
        'ta': 'பாகவத சப்தாகம்',
      },
    ),
    PoojaItem(
      code: 'VEDA_PARAYANA',
      category: PoojaCategory.parayana,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Veda Parayana',
        'kn': 'ವೇದ ಪಾರಾಯಣ',
        'sa': 'वेदपारायणम्',
        'hi': 'वेद पारायण',
        'te': 'వేద పారాయణ',
        'ta': 'வேத பாராயணம்',
      },
    ),
    PoojaItem(
      code: 'DURGA_SAPTASHATI',
      category: PoojaCategory.parayana,
      onlineSuitability: OnlineSuitability.remote,
      names: {
        'en': 'Durga Saptashati Parayana',
        'kn': 'ದುರ್ಗಾ ಸಪ್ತಶತೀ ಪಾರಾಯಣ',
        'sa': 'दुर्गासप्तशतीपारायणम्',
        'hi': 'दुर्गा सप्तशती पाठ',
        'te': 'దుర్గా సప్తశతి పారాయణ',
        'ta': 'துர்கா சப்தசதி பாராயணம்',
      },
    ),

    // E. Samskaras
    PoojaItem(
      code: 'NAMAKARANA',
      category: PoojaCategory.samskara,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Namakarana',
        'kn': 'ನಾಮಕರಣ',
        'sa': 'नामकरणम्',
        'hi': 'नामकरण संस्कार',
        'te': 'నామకరణం',
        'ta': 'நாமகரணம்',
      },
    ),
    PoojaItem(
      code: 'ANNAPRASHANA',
      category: PoojaCategory.samskara,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Annaprashana',
        'kn': 'ಅನ್ನಪ್ರಾಶನ',
        'sa': 'अन्नप्राशनम्',
        'hi': 'अन्नप्राशन',
        'te': 'అన్నప్రాశన',
        'ta': 'அன்னப்பிராசனம்',
      },
    ),
    PoojaItem(
      code: 'CHAULA',
      category: PoojaCategory.samskara,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Chaula / Chudakarma',
        'kn': 'ಚೌಲ',
        'sa': 'चूडाकर्म',
        'hi': 'मुंडन संस्कार',
        'te': 'చౌలం',
        'ta': 'சௌளம்',
      },
    ),
    PoojaItem(
      code: 'AKSHARABHYASA',
      category: PoojaCategory.samskara,
      onlineSuitability: OnlineSuitability.guided,
      names: {
        'en': 'Aksharabhyasa / Vidyarambha',
        'kn': 'ಅಕ್ಷರಾಭ್ಯಾಸ',
        'sa': 'विद्यारम्भः',
        'hi': 'विद्यारंभ संस्कार',
        'te': 'అక్షరాభ్యాసం',
        'ta': 'வித்யாரம்பம்',
      },
    ),
    PoojaItem(
      code: 'UPANAYANA',
      category: PoojaCategory.samskara,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Upanayana',
        'kn': 'ಉಪನಯನ',
        'sa': 'उपनयनम्',
        'hi': 'उपनयन (जनेऊ) संस्कार',
        'te': 'ఉపనయనం',
        'ta': 'உபநயனம்',
      },
    ),
    PoojaItem(
      code: 'NISCHITARTHA',
      category: PoojaCategory.samskara,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Engagement (Nischitartha)',
        'kn': 'ನಿಶ್ಚಿತಾರ್ಥ',
        'sa': 'वाग्दानम्',
        'hi': 'सगाई (वाग्दान)',
        'te': 'నిశ్చితార్థం',
        'ta': 'நிச்சயதார்த்தம்',
      },
    ),
    PoojaItem(
      code: 'VIVAHA',
      category: PoojaCategory.samskara,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Vivaha',
        'kn': 'ವಿವಾಹ',
        'sa': 'विवाहः',
        'hi': 'विवाह संस्कार',
        'te': 'వివాహం',
        'ta': 'விவாகம் (திருமணம்)',
      },
    ),
    PoojaItem(
      code: 'SEEMANTHA',
      category: PoojaCategory.samskara,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Seemantha',
        'kn': 'ಸೀಮಂತ',
        'sa': 'सीमन्तोन्नयनम्',
        'hi': 'सीमंतोन्नयन (गोद भराई)',
        'te': 'సీమంతం',
        'ta': 'சீமந்தம்',
      },
    ),
    PoojaItem(
      code: 'SHASHTYABDAPOORTI',
      category: PoojaCategory.samskara,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Shashtyabdapoorti (60 years)',
        'kn': 'ಷಷ್ಟ್ಯಬ್ದಪೂರ್ತಿ',
        'sa': 'षष्ट्यब्दपूर्तिः',
        'hi': 'षष्ठिपूर्ति',
        'te': 'షష్టిపూర్తి',
        'ta': 'சஷ்டியப்தபூர்த்தி',
      },
    ),
    PoojaItem(
      code: 'BHIMARATHA_SHANTI',
      category: PoojaCategory.samskara,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Bhimaratha Shanti (70 years)',
        'kn': 'ಭೀಮರಥ ಶಾಂತಿ',
        'sa': 'भीमरथशान्तिः',
        'hi': 'भीमरथ शांति',
        'te': 'భీమరథ శాంతి',
        'ta': 'பீமரத சாந்தி',
      },
    ),
    PoojaItem(
      code: 'SAHASRA_CHANDRA',
      category: PoojaCategory.samskara,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Sahasra Chandra Darshana Shanti (80 years)',
        'kn': 'ಸಹಸ್ರಚಂದ್ರ ದರ್ಶನ ಶಾಂತಿ',
        'sa': 'सहस्रचन्द्रदर्शनशान्तिः',
        'hi': 'सहस्र चंद्र दर्शन शांति',
        'te': 'సహస్ర చంద్ర దర్శన శాంతి',
        'ta': 'சதாபிஷேகம்',
      },
    ),

    // F. Home, Land & Business
    PoojaItem(
      code: 'GRIHA_PRAVESHA',
      category: PoojaCategory.homeBusiness,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Griha Pravesha',
        'kn': 'ಗೃಹಪ್ರವೇಶ',
        'sa': 'गृहप्रवेशः',
        'hi': 'गृह प्रवेश',
        'te': 'గృహప్రవేశం',
        'ta': 'கிரகப்பிரவேசம்',
      },
    ),
    PoojaItem(
      code: 'BHOOMI_POOJA',
      category: PoojaCategory.homeBusiness,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Bhoomi Pooja',
        'kn': 'ಭೂಮಿ ಪೂಜೆ',
        'sa': 'भूमिपूजनम्',
        'hi': 'भूमि पूजन',
        'te': 'భూమి పూజ',
        'ta': 'பூமி பூஜை',
      },
    ),
    PoojaItem(
      code: 'VAHANA_POOJA',
      category: PoojaCategory.homeBusiness,
      onlineSuitability: OnlineSuitability.guided,
      names: {
        'en': 'Vahana Pooja',
        'kn': 'ವಾಹನ ಪೂಜೆ',
        'sa': 'वाहनपूजा',
        'hi': 'वाहन पूजा',
        'te': 'వాహన పూజ',
        'ta': 'வாகன பூஜை',
      },
    ),
    PoojaItem(
      code: 'BUSINESS_OPENING',
      category: PoojaCategory.homeBusiness,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Shop / Office Opening Pooja',
        'kn': 'ಅಂಗಡಿ / ಕಚೇರಿ ಉದ್ಘಾಟನಾ ಪೂಜೆ',
        'sa': 'व्यापारारम्भपूजा',
        'hi': 'दुकान / कार्यालय उद्घाटन पूजा',
        'te': 'షాపు / కార్యాలయ ప్రారంభ పూజ',
        'ta': 'கடை / அலுவலக திறப்பு பூஜை',
      },
    ),

    // G. Apara Karma
    PoojaItem(
      code: 'ANTYESHTI',
      category: PoojaCategory.apara,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Antyeshti (Last Rites)',
        'kn': 'ಅಂತ್ಯೇಷ್ಟಿ',
        'sa': 'अन्त्येष्टिः',
        'hi': 'अंत्येष्टि संस्कार',
        'te': 'అంత్యేష్టి',
        'ta': 'அந்த்யேஷ்டி',
      },
    ),
    PoojaItem(
      code: 'SHRADDHA',
      category: PoojaCategory.apara,
      onlineSuitability: OnlineSuitability.guided,
      names: {
        'en': 'Shraddha (Annual)',
        'kn': 'ಶ್ರಾದ್ಧ',
        'sa': 'श्राद्धम्',
        'hi': 'श्राद्ध',
        'te': 'శ్రాద్ధం (ఆబ్దికం)',
        'ta': 'சிராத்தம் (திவசம்)',
      },
    ),
    PoojaItem(
      code: 'NARAYANA_BALI',
      category: PoojaCategory.apara,
      onlineSuitability: OnlineSuitability.inPersonOnly,
      names: {
        'en': 'Narayana Bali',
        'kn': 'ನಾರಾಯಣ ಬಲಿ',
        'sa': 'नारायणबलिः',
        'hi': 'नारायण बलि',
        'te': 'నారాయణ బలి',
        'ta': 'நாராயண பலி',
      },
    ),

    // Other
    PoojaItem(
      code: otherCode,
      category: PoojaCategory.other,
      onlineSuitability: OnlineSuitability.guided,
      names: {
        'en': 'Other Pooja',
        'kn': 'ಇತರ ಪೂಜೆ',
        'sa': 'अन्यपूजा',
        'hi': 'अन्य पूजा',
        'te': 'ఇతర పూజ',
        'ta': 'பிற பூஜை',
      },
    ),
  ];

  static final Map<String, PoojaItem> _byCode = {
    for (final p in all) p.code: p,
  };

  static PoojaItem? byCode(String code) => _byCode[code];

  static String labelFor(String code, String lang, {String? otherText}) {
    if (code == otherCode && otherText != null && otherText.trim().isNotEmpty) {
      return otherText.trim();
    }
    return _byCode[code]?.label(lang) ?? code;
  }

  static String categoryLabel(PoojaCategory cat, String lang) {
    const map = {
      PoojaCategory.homa: {
        'en': 'Homas',
        'kn': 'ಹೋಮಗಳು',
        'sa': 'होमाः',
        'hi': 'होम',
        'te': 'హోమాలు',
        'ta': 'ஹோமங்கள்',
      },
      PoojaCategory.shanti: {
        'en': 'Dosha Shanti & Pratishtha',
        'kn': 'ದೋಷ ಶಾಂತಿ ಮತ್ತು ಪ್ರತಿಷ್ಠೆ',
        'sa': 'दोषशान्तिः प्रतिष्ठा च',
        'hi': 'दोष शांति एवं प्रतिष्ठा',
        'te': 'దోష శాంతి & ప్రతిష్ఠ',
        'ta': 'தோஷ சாந்தி & பிரதிஷ்டை',
      },
      PoojaCategory.vrata: {
        'en': 'Poojas & Vratas',
        'kn': 'ಪೂಜೆಗಳು ಮತ್ತು ವ್ರತಗಳು',
        'sa': 'पूजाः व्रतानि च',
        'hi': 'पूजा एवं व्रत',
        'te': 'పూజలు & వ్రతాలు',
        'ta': 'பூஜைகள் & விரதங்கள்',
      },
      PoojaCategory.parayana: {
        'en': 'Parayana',
        'kn': 'ಪಾರಾಯಣ',
        'sa': 'पारायणम्',
        'hi': 'पारायण / पाठ',
        'te': 'పారాయణం',
        'ta': 'பாராயணம்',
      },
      PoojaCategory.samskara: {
        'en': 'Samskaras',
        'kn': 'ಸಂಸ್ಕಾರಗಳು',
        'sa': 'संस्काराः',
        'hi': 'संस्कार',
        'te': 'సంస్కారాలు',
        'ta': 'சம்ஸ்காரங்கள்',
      },
      PoojaCategory.homeBusiness: {
        'en': 'Home, Land & Business',
        'kn': 'ಮನೆ, ಭೂಮಿ ಮತ್ತು ವ್ಯಾಪಾರ',
        'sa': 'गृहभूमिवाणिज्यपूजाः',
        'hi': 'गृह, भूमि एवं व्यापार',
        'te': 'గృహ, భూమి & వ్యాపారం',
        'ta': 'வீடு, பூமி & வணிகம்',
      },
      PoojaCategory.apara: {
        'en': 'Apara Karma',
        'kn': 'ಅಪರ ಕರ್ಮ',
        'sa': 'अपरकर्माणि',
        'hi': 'अपर कर्म / श्राद्ध',
        'te': 'అపర కర్మలు',
        'ta': 'அபர கர்மாக்கள்',
      },
      PoojaCategory.other: {
        'en': 'Other',
        'kn': 'ಇತರ',
        'sa': 'अन्यत्',
        'hi': 'अन्य',
        'te': 'ఇతర',
        'ta': 'பிற',
      },
    };
    return map[cat]?[lang] ?? map[cat]?['en'] ?? cat.name;
  }
}
