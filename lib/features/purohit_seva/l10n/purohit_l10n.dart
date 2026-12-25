import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SupportedLanguage {
  final String code;
  final String nativeName;
  final String englishName;

  const SupportedLanguage({
    required this.code,
    required this.nativeName,
    required this.englishName,
  });
}

class PurohitL10n {
  static const List<SupportedLanguage> supportedLanguages = [
    SupportedLanguage(code: 'kn', nativeName: 'ಕನ್ನಡ', englishName: 'Kannada'),
    SupportedLanguage(code: 'en', nativeName: 'English', englishName: 'English'),
    SupportedLanguage(code: 'sa', nativeName: 'संस्कृतम्', englishName: 'Sanskrit'),
    SupportedLanguage(code: 'hi', nativeName: 'हिन्दी', englishName: 'Hindi'),
    SupportedLanguage(code: 'te', nativeName: 'తెలుగు', englishName: 'Telugu'),
    SupportedLanguage(code: 'ta', nativeName: 'தமிழ்', englishName: 'Tamil'),
  ];

  static const List<String> vedaShakhaCodes = [
    'RIGVEDA',
    'KRISHNA_YAJURVEDA',
    'SHUKLA_YAJURVEDA',
    'SAMAVEDA',
    'ATHARVAVEDA',
    'AGAMA_SMART',
    'MADHVA',
    'SRIVAISHNAVA',
    'SHAIVA',
    'OTHER',
  ];

  static const List<String> flagReasonCodes = [
    'NO_SHOW',
    'FAKE_JOB',
    'PAYMENT_ISSUE',
    'ABUSIVE',
    'LAST_MINUTE_CANCEL',
  ];

  static String t(String key, String lang) {
    final entry = _strings[key];
    if (entry == null) return key;
    return entry[lang] ?? entry['en'] ?? entry['kn'] ?? key;
  }

  static String shakhaLabel(String code, String lang) =>
      t('shakha_$code', lang);

  static String flagReasonLabel(String code, String lang) =>
      t('flag_$code', lang);

  static String jobStatusLabel(String status, String lang) =>
      t('job_status_$status', lang);

  static String peerStatusLabel(String status, String lang) =>
      t('peer_status_$status', lang);

  static String spokenLangLabel(String code, String lang) {
    for (final l in supportedLanguages) {
      if (l.code == code) return l.nativeName;
    }
    return code;
  }

  static const Map<String, Map<String, String>> _strings = {
    'app_title': {
      'en': 'Purohit Seva',
      'kn': 'ಪುರೋಹಿತ ಸೇವಾ',
      'sa': 'पुरोहितसेवा',
      'hi': 'पुरोहित सेवा',
      'te': 'పురోహిత సేవ',
      'ta': 'புரோஹித சேவை',
    },
    'app_subtitle': {
      'en': 'Find verified Purohits · Peer Contracts · Calendar',
      'kn': 'ಅನುಮೋದಿತ ಪುರೋಹಿತರು · ಪೂಜಾ ಬುಕಿಂಗ್ · ಕ್ಯಾಲೆಂಡರ್',
      'sa': 'प्रमाणितपुरोहिताः · पूजाकार्यम् · दिनदर्शिका',
      'hi': 'सत्यापित पुरोहित खोजें · पूजा बुकिंग · कैलेंडर',
      'te': 'ధృవీకరించిన పురోహితులు · పూజ బుకింగ్ · క్యాలెండర్',
      'ta': 'சரிபார்க்கப்பட்ட புரோஹிதர்கள் · பூஜை முன்பதிவு · நாட்காட்டி',
    },
    'choose_role_title': {
      'en': 'How would you like to use Purohit Seva?',
      'kn': 'ಪುರೋಹಿತ ಸೇವಾವನ್ನು ಹೇಗೆ ಬಳಸಲು ಬಯಸುತ್ತೀರಿ?',
      'sa': 'पुरोहितसेवां कथम् उपयोक्तुम् इच्छति?',
      'hi': 'आप पुरोहित सेवा का उपयोग कैसे करना चाहते हैं?',
      'te': 'మీరు పురోహిత సేవను ఎలా ఉపయోగించాలనుకుంటున్నారు?',
      'ta': 'புரோஹித சேவையை எவ்வாறு பயன்படுத்த விரும்புகிறீர்கள்?',
    },
    'role_client': {
      'en': 'I am a Client',
      'kn': 'ನಾನು ಗ್ರಾಹಕ (ಭಕ್ತ)',
      'sa': 'अहं यजमानः',
      'hi': 'मैं यजमान (ग्राहक) हूँ',
      'te': 'నేను భక్తుడిని (క్లయింట్)',
      'ta': 'நான் வாடிக்கையாளர் (பக்தர்)',
    },
    'role_client_desc': {
      'en': 'Post a pooja job or contact verified purohits directly',
      'kn': 'ಪೂಜಾ ಅಗತ್ಯವನ್ನು ಪೋಸ್ಟ್ ಮಾಡಿ ಅಥವಾ ಪುರೋಹಿತರನ್ನು ನೇರವಾಗಿ ಸಂಪರ್ಕಿಸಿ',
      'sa': 'पूजाकार्यं प्रकाशयतु अथवा पुरोहितान् साक्षात् सम्पर्कयतु',
      'hi': 'पूजा आवश्यकता पोस्ट करें या सत्यापित पुरोहित से सीधे संपर्क करें',
      'te': 'పూజ అవసరం పోస్ట్ చేయండి లేదా పురోహితులను నేరుగా సంప్రదించండి',
      'ta': 'பூஜை தேவையை பதிவிடவும் அல்லது புரோஹிதரை நேரடியாக தொடர்பு கொள்ளவும்',
    },
    'role_purohit': {
      'en': 'I am a Purohit',
      'kn': 'ನಾನು ಪುರೋಹಿತ',
      'sa': 'अहं पुरोहितः',
      'hi': 'मैं पुरोहित हूँ',
      'te': 'నేను పురోహితుడిని',
      'ta': 'நான் புரோஹிதர்',
    },
    'role_purohit_desc': {
      'en': 'Receive pooja jobs in your work area, hire peer purohits & manage calendar',
      'kn': 'ನಿಮ್ಮ ಕಾರ್ಯಕ್ಷೇತ್ರದ ಪೂಜಾ ಕಾರ್ಯಗಳನ್ನು ಪಡೆಯಿರಿ, ಸಹ ಪುರೋಹಿತರನ್ನು ಬುಕ್ ಮಾಡಿ',
      'sa': 'स्वकार्यक्षेत्रे पूजाकार्याणि प्राप्नोतु, सहपुरोहितान् च योजयतु',
      'hi': 'अपने क्षेत्र के पूजा कार्य पाएं, सह-पुरोहित बुक करें और कैलेंडर संभालें',
      'te': 'మీ ప్రాంతంలోని పూజలు పొందండి, సహ పురోహితులను బుక్ చేయండి',
      'ta': 'உங்கள் பகுதியின் பூஜைகளைப் பெறுங்கள், சக புரோஹிதர்களை முன்பதிவு செய்யுங்கள்',
    },
    'switch_to_client': {
      'en': 'Client Mode',
      'kn': 'ಗ್ರಾಹಕ ಮೋಡ್',
      'sa': 'यजमानविभागः',
      'hi': 'ग्राहक मोड',
      'te': 'క్లయింట్ మోడ్',
      'ta': 'வாடிக்கையாளர் பயன்முறை',
    },
    'switch_to_purohit': {
      'en': 'Purohit Mode',
      'kn': 'ಪುರೋಹಿತ ಮೋಡ್',
      'sa': 'पुरोहितविभागः',
      'hi': 'पुरोहित मोड',
      'te': 'పురోహిత మోడ్',
      'ta': 'புரோஹிதர் பயன்முறை',
    },
    'admin_panel': {
      'en': 'Admin Panel',
      'kn': 'ಅಡ್ಮಿನ್ ಪ್ಯಾನೆಲ್',
      'sa': 'प्रशासकपटलम्',
      'hi': 'एडमिन पैनल',
      'te': 'అడ్మిన్ ప్యానెల్',
      'ta': 'நிர்வாக பலகம்',
    },
    'language': {
      'en': 'Language',
      'kn': 'ಭಾಷೆ',
      'sa': 'भाषा',
      'hi': 'भाषा',
      'te': 'భాష',
      'ta': 'மொழி',
    },
    // Tabs
    'tab_my_job': {
      'en': 'My Job',
      'kn': 'ನನ್ನ ಕಾರ್ಯ',
      'sa': 'मम कार्यम्',
      'hi': 'मेरा कार्य',
      'te': 'నా పూజ',
      'ta': 'என் பூஜை',
    },
    'tab_directory': {
      'en': 'Purohits',
      'kn': 'ಪುರೋಹಿತರು',
      'sa': 'पुरोहिताः',
      'hi': 'पुरोहित',
      'te': 'పురోహితులు',
      'ta': 'புரோஹிதர்கள்',
    },
    'tab_jobs_feed': {
      'en': 'Client Jobs',
      'kn': 'ಪೂಜಾ ಕಾರ್ಯಗಳು',
      'sa': 'पूजाकार्याणि',
      'hi': 'पूजा कार्य',
      'te': 'పూజ పనులు',
      'ta': 'பூஜை பணிகள்',
    },
    'tab_peer': {
      'en': 'Peer Contracts',
      'kn': 'ಸಹ ಪುರೋಹಿತರು',
      'sa': 'सहपुरोहिताः',
      'hi': 'सह-पुरोहित',
      'te': 'సహ పురోహితులు',
      'ta': 'சக புரோஹிதர்',
    },
    'tab_calendar': {
      'en': 'Calendar',
      'kn': 'ಕ್ಯಾಲೆಂಡರ್',
      'sa': 'दिनदर्शिका',
      'hi': 'कैलेंडर',
      'te': 'క్యాలెండర్',
      'ta': 'நாட்காட்டி',
    },
    'tab_inbox': {
      'en': 'Inbox',
      'kn': 'ಸಂದೇಶಗಳು',
      'sa': 'सन्देशाः',
      'hi': 'संदेश',
      'te': 'సందేశాలు',
      'ta': 'செய்திகள்',
    },
    'tab_profile': {
      'en': 'Profile',
      'kn': 'ಪ್ರೊಫೈಲ್',
      'sa': 'विवरणम्',
      'hi': 'प्रोफ़ाइल',
      'te': 'ప్రొఫైల్',
      'ta': 'சுயவிவரம்',
    },
    // Common buttons & fields
    'save': {
      'en': 'Save',
      'kn': 'ಉಳಿಸಿ',
      'sa': 'रक्षतु',
      'hi': 'सहेजें',
      'te': 'సేవ్ చేయండి',
      'ta': 'சேமி',
    },
    'cancel': {
      'en': 'Cancel',
      'kn': 'ರದ್ದು',
      'sa': 'निरस्यतु',
      'hi': 'रद्द करें',
      'te': 'రద్దు చేయండి',
      'ta': 'ரத்து செய்',
    },
    'submit': {
      'en': 'Submit',
      'kn': 'ಸಲ್ಲಿಸಿ',
      'sa': 'समर्पयतु',
      'hi': 'जमा करें',
      'te': 'సమర్పించండి',
      'ta': 'சமர்ப்பி',
    },
    'close': {
      'en': 'Close',
      'kn': 'ಮುಚ್ಚಿ',
      'sa': 'पिदधातु',
      'hi': 'बंद करें',
      'te': 'మూసివేయండి',
      'ta': 'மூடு',
    },
    'refresh': {
      'en': 'Refresh',
      'kn': 'ರಿಫ್ರೆಶ್',
      'sa': 'पुनर्नवीकरोतु',
      'hi': 'रिफ्रेश',
      'te': 'రిఫ్రెష్',
      'ta': 'புதுப்பி',
    },
    'call': {
      'en': 'Call',
      'kn': 'ಕರೆ ಮಾಡಿ',
      'sa': 'दूरवाणी',
      'hi': 'कॉल करें',
      'te': 'కాల్ చేయండి',
      'ta': 'அழை',
    },
    'whatsapp': {
      'en': 'WhatsApp',
      'kn': 'ವಾಟ್ಸಾಪ್',
      'sa': 'व्हाट्सऐप',
      'hi': 'व्हाट्सएप',
      'te': 'వాట్సాప్',
      'ta': 'வாட்ஸ்அப்',
    },
    'search': {
      'en': 'Search',
      'kn': 'ಹುಡುಕಿ',
      'sa': 'अन्विष्यतु',
      'hi': 'खोजें',
      'te': 'వెతకండి',
      'ta': 'தேடு',
    },
    'all': {
      'en': 'All',
      'kn': 'ಎಲ್ಲಾ',
      'sa': 'सर्वे',
      'hi': 'सभी',
      'te': 'అన్నీ',
      'ta': 'அனைத்தும்',
    },
    'urgent': {
      'en': 'URGENT',
      'kn': 'ತುರ್ತು',
      'sa': 'अत्यावश्यकम्',
      'hi': 'तत्काल',
      'te': 'అత్యవసరం',
      'ta': 'அவசரம்',
    },
    'online': {
      'en': 'Online Pooja',
      'kn': 'ಆನ್‌ಲೈನ್ ಪೂಜೆ',
      'sa': 'अन्तर्जालपूजा',
      'hi': 'ऑनलाइन पूजा',
      'te': 'ఆన్‌లైన్ పూజ',
      'ta': 'ஆன்லைன் பூஜை',
    },
    'in_person': {
      'en': 'In-Person',
      'kn': 'ನೇರವಾಗಿ',
      'sa': 'प्रत्यक्षम्',
      'hi': 'प्रत्यक्ष',
      'te': 'నేరుగా',
      'ta': 'நேரில்',
    },
    'district': {
      'en': 'District',
      'kn': 'ಜಿಲ್ಲೆ',
      'sa': 'मण्डलम्',
      'hi': 'जिला',
      'te': 'జిల్లా',
      'ta': 'மாவட்டம்',
    },
    'town_locality': {
      'en': 'Town / Locality',
      'kn': 'ಊರು / ಪ್ರದೇಶ',
      'sa': 'नगरम् / प्रदेशः',
      'hi': 'शहर / क्षेत्र',
      'te': 'పట్టణం / ప్రాంతం',
      'ta': 'ஊர் / பகுதி',
    },
    'exact_address': {
      'en': 'Exact Address (Private — shared only with area purohits)',
      'kn': 'ಸಂಪೂರ್ಣ ವಿಳಾಸ (ಖಾಸಗಿ — ಕಾರ್ಯಕ್ಷೇತ್ರದ ಪುರೋಹಿತರಿಗೆ ಮಾತ್ರ)',
      'sa': 'पूर्णसङ्केतः (गोपनीयम्)',
      'hi': 'पूरा पता (निजी — केवल क्षेत्र के पुरोहितों को)',
      'te': 'పూర్తి చిరునామా (గోప్యం — ప్రాంత పురోహితులకు మాత్రమే)',
      'ta': 'முழு முகவரி (தனிப்பட்ட — பகுதி புரோஹிதர்களுக்கு மட்டும்)',
    },
    'phone_number': {
      'en': 'Mobile Number',
      'kn': 'ಮೊಬೈಲ್ ಸಂಖ್ಯೆ',
      'sa': 'चलदूरवाणीसङ्ख्या',
      'hi': 'मोबाइल नंबर',
      'te': 'మొబైల్ నంబర్',
      'ta': 'மொபைல் எண்',
    },
    'pooja_type': {
      'en': 'Pooja Type',
      'kn': 'ಪೂಜೆಯ ವಿಧ',
      'sa': 'पूजाप्रकारः',
      'hi': 'पूजा का प्रकार',
      'te': 'పూజ రకం',
      'ta': 'பூஜை வகை',
    },
    'other_pooja_name': {
      'en': 'Specify Pooja Name',
      'kn': 'ಪೂಜೆಯ ಹೆಸರು ಬರೆಯಿರಿ',
      'sa': 'पूजानाम लिखतु',
      'hi': 'पूजा का नाम लिखें',
      'te': 'పూజ పేరు వ్రాయండి',
      'ta': 'பூஜையின் பெயரை எழுதுக',
    },
    'date': {
      'en': 'Date',
      'kn': 'ದಿನಾಂಕ',
      'sa': 'दिनाङ्कः',
      'hi': 'तिथि / तारीख',
      'te': 'తేదీ',
      'ta': 'தேதி',
    },
    'time': {
      'en': 'Time',
      'kn': 'ಸಮಯ',
      'sa': 'समयः',
      'hi': 'समय',
      'te': 'సమయం',
      'ta': 'நேரம்',
    },
    'notes': {
      'en': 'Additional Notes',
      'kn': 'ಹೆಚ್ಚುವರಿ ವಿವರಗಳು',
      'sa': 'अतिरिक्तविवरणम्',
      'hi': 'अतिरिक्त विवरण',
      'te': 'అదనపు వివరాలు',
      'ta': 'கூடுதல் விவரங்கள்',
    },
    'purohits_needed': {
      'en': 'Purohits Needed',
      'kn': 'ಬೇಕಾದ ಪುರೋಹಿತರ ಸಂಖ್ಯೆ',
      'sa': 'आवश्यकपुरोहितसङ्ख्या',
      'hi': 'आवश्यक पुरोहित संख्या',
      'te': 'అవసరమైన పురోహితుల సంఖ్య',
      'ta': 'தேவையான புரோஹிதர்கள்',
    },
    // Post job
    'post_job': {
      'en': 'Post Pooja Requirement',
      'kn': 'ಪೂಜಾ ಅಗತ್ಯ ಪೋಸ್ಟ್ ಮಾಡಿ',
      'sa': 'पूजाकार्यं प्रकाशयतु',
      'hi': 'पूजा आवश्यकता पोस्ट करें',
      'te': 'పూజ అవసరం పోస్ట్ చేయండి',
      'ta': 'பூஜை தேவையை பதிவிடு',
    },
    'one_job_limit_note': {
      'en': 'You already have an active pooja post. Mark "Purohit Found" or cancel it before posting a new one.',
      'kn': 'ನಿಮ್ಮ ಒಂದು ಪೂಜಾ ಪೋಸ್ಟ್ ಈಗಾಗಲೇ ಸಕ್ರಿಯವಾಗಿದೆ. ಹೊಸ ಪೋಸ್ಟ್ ಮಾಡುವ ಮೊದಲು "ಪುರೋಹಿತರು ಸಿಕ್ಕರು" ಅಥವಾ "ರದ್ದು" ಮಾಡಿ.',
      'sa': 'भवतः एकं कार्यं पूर्वमेव सक्रियम् अस्ति। नूतनं प्रकाशयितुं पूर्वं तत् समापयतु।',
      'hi': 'आपकी एक पूजा पोस्ट पहले से सक्रिय है। नई पोस्ट से पहले इसे बंद या रद्द करें।',
      'te': 'మీ పూజ పోస్ట్ ఇప్పటికే యాక్టివ్‌గా ఉంది. కొత్తది పోస్ట్ చేసే ముందు దీనిని మూసివేయండి.',
      'ta': 'உங்கள் பூஜை பதிவு ஏற்கனவே செயலில் உள்ளது. புதியதை பதிவிட முன் அதை முடிக்கவும்.',
    },
    'phone_consent_job': {
      'en': 'I agree that my phone number will be shown to approved purohits in this district (auto-deleted 7 days after pooja).',
      'kn': 'ನನ್ನ ಮೊಬೈಲ್ ಸಂಖ್ಯೆಯನ್ನು ಈ ಜಿಲ್ಲೆಯ ಅನುಮೋದಿತ ಪುರೋಹಿತರಿಗೆ ತೋರಿಸಲು ಒಪ್ಪುತ್ತೇನೆ (ಪೂಜೆಯ 7 ದಿನಗಳ ನಂತರ ಸ್ವಯಂ ಅಳಿಸಲಾಗುತ್ತದೆ).',
      'sa': 'मम दूरवाणीसङ्ख्या अस्य मण्डलस्य प्रमाणितपुरोहितेभ्यः प्रदर्शनीया इति अनुमन्ये।',
      'hi': 'मैं सहमत हूँ कि मेरा नंबर इस जिले के सत्यापित पुरोहितों को दिखेगा (पूजा के 7 दिन बाद हट जाएगा)।',
      'te': 'నా ఫోన్ నంబర్ ఈ జిల్లాలోని ఆమోదించబడిన పురోహితులకు చూపడానికి అంగీకరిస్తున్నాను.',
      'ta': 'என் தொலைபேசி எண் இந்த மாவட்டத்தின் அங்கீகரிக்கப்பட்ட புரோஹிதர்களுக்கு காட்டப்பட சம்மதிக்கிறேன்.',
    },
    'purohit_found': {
      'en': 'Purohit Found (Close Job)',
      'kn': 'ಪುರೋಹಿತರು ಸಿಕ್ಕರು (ಮುಚ್ಚಿ)',
      'sa': 'पुरोहितः प्राप्तः (समापयतु)',
      'hi': 'पुरोहित मिल गए (बंद करें)',
      'te': 'పురోహితుడు దొరికారు (మూసివేయండి)',
      'ta': 'புரோஹிதர் கிடைத்தார் (முடி)',
    },
    'select_who_you_chose': {
      'en': 'Select the Purohit you chose',
      'kn': 'ನೀವು ಆಯ್ಕೆ ಮಾಡಿದ ಪುರೋಹಿತರನ್ನು ಆರಿಸಿ',
      'sa': 'भवता चितं पुरोहितं चिनोतु',
      'hi': 'आपने किस पुरोहित को चुना?',
      'te': 'మీరు ఎంచుకున్న పురోహితుడిని ఎంచుకోండి',
      'ta': 'நீங்கள் தேர்ந்தெடுத்த புரோஹிதரைத் தேர்வு செய்க',
    },
    'someone_outside_app': {
      'en': 'Someone outside the app',
      'kn': 'ಆ್ಯಪ್ ಹೊರಗಿನವರು',
      'sa': 'अनुप्रयोगात् बहिः कश्चित्',
      'hi': 'ऐप के बाहर से कोई',
      'te': 'యాప్ బయట నుండి',
      'ta': 'செயலிக்கு வெளியே ஒருவர்',
    },
    'rate_purohit': {
      'en': 'Rate Purohit',
      'kn': 'ಪುರೋಹಿತರಿಗೆ ರೇಟಿಂಗ್ ನೀಡಿ',
      'sa': 'पुरोहितमूल्याङ्कनम्',
      'hi': 'पुरोहित को रेट करें',
      'te': 'పురోహితుడికి రేటింగ్ ఇవ్వండి',
      'ta': 'புரோஹிதருக்கு மதிப்பீடு செய்க',
    },
    'purohit_cancelled_btn': {
      'en': 'Report Purohit Cancelled',
      'kn': 'ಪುರೋಹಿತರು ರದ್ದುಗೊಳಿಸಿದ್ದಾರೆ',
      'sa': 'पुरोहितेन निरस्तम्',
      'hi': 'पुरोहित ने रद्द किया',
      'te': 'పురోహితుడు రద్దు చేశారు',
      'ta': 'புரோஹிதர் ரத்து செய்தார்',
    },
    'contacted_by_count': {
      'en': 'Purohits who contacted',
      'kn': 'ಸಂಪರ್ಕಿಸಿದ ಪುರೋಹಿತರು',
      'sa': 'सम्पर्कितपुरोहिताः',
      'hi': 'संपर्क करने वाले पुरोहित',
      'te': 'సంప్రదించిన పురోహితులు',
      'ta': 'தொடர்பு கொண்ட புரோஹிதர்கள்',
    },
    // Purohit onboarding & approval
    'purohit_profile_setup': {
      'en': 'Purohit Profile Setup',
      'kn': 'ಪುರೋಹಿತ ಪ್ರೊಫೈಲ್ ವಿವರ',
      'sa': 'पुरोहितविवरणस्थापनम्',
      'hi': 'पुरोहित प्रोफ़ाइल सेटअप',
      'te': 'పురోహిత ప్రొఫైల్ సెటప్',
      'ta': 'புரோஹிதர் சுயவிவர அமைப்பு',
    },
    'home_district': {
      'en': 'Home District *',
      'kn': 'ಮುಖ್ಯ ಜಿಲ್ಲೆ *',
      'sa': 'मुख्यमण्डलम् *',
      'hi': 'मुख्य जिला *',
      'te': 'ప్రధాన జిల్లా *',
      'ta': 'முதன்மை மாவட்டம் *',
    },
    'nearby_work_districts': {
      'en': 'Nearby Work Districts (max 5 total including home)',
      'kn': 'ಸುತ್ತಮುತ್ತಲಿನ ಕಾರ್ಯ ಜಿಲ್ಲೆಗಳು (ಒಟ್ಟು ಗರಿಷ್ಠ 5)',
      'sa': 'समीपस्थकार्यमण्डलानि (अधिकतमं ५)',
      'hi': 'आसपास के कार्य जिले (कुल अधिकतम 5)',
      'te': 'సమీప పని జిల్లాలు (మొత్తం గరిష్టంగా 5)',
      'ta': 'அருகிலுள்ள பணி மாவட்டங்கள் (மொத்தம் அதிகபட்சம் 5)',
    },
    'suggested_neighbours': {
      'en': 'Suggested neighbouring districts',
      'kn': 'ಸೂಚಿಸಲಾದ ನೆರೆಯ ಜಿಲ್ಲೆಗಳು',
      'sa': 'समीपस्थमण्डलानि',
      'hi': 'सुझाए गए पड़ोसी जिले',
      'te': 'సూచించిన పొరుగు జిల్లాలు',
      'ta': 'பரிந்துரைக்கப்பட்ட அண்டை மாவட்டங்கள்',
    },
    'directory_phone_consent': {
      'en': 'I agree that my mobile number will be shown to clients in the Purohit Directory.',
      'kn': 'ನನ್ನ ಮೊಬೈಲ್ ಸಂಖ್ಯೆಯನ್ನು ಪುರೋಹಿತ ಪಟ್ಟಿಯಲ್ಲಿ ಗ್ರಾಹಕರಿಗೆ ತೋರಿಸಲು ಒಪ್ಪುತ್ತೇನೆ.',
      'sa': 'मम दूरवाणीसङ्ख्या यजमानेभ्यः प्रदर्शनीया इति अनुमन्ये।',
      'hi': 'मैं सहमत हूँ कि मेरा मोबाइल नंबर पुरोहित निर्देशिका में ग्राहकों को दिखेगा।',
      'te': 'నా మొబైల్ నంబర్ పురోహిత డైరెక్టరీలో భక్తులకు చూపడానికి అంగీకరిస్తున్నాను.',
      'ta': 'என் மொபைல் எண் புரோஹிதர் பட்டியலில் வாடிக்கையாளர்களுக்கு காட்டப்பட சம்மதிக்கிறேன்.',
    },
    'waiting_approval_title': {
      'en': 'Waiting for Admin Approval',
      'kn': 'ಅಡ್ಮಿನ್ ಅನುಮೋದನೆಗಾಗಿ ಕಾಯಲಾಗುತ್ತಿದೆ',
      'sa': 'प्रशासकानुमोदनप्रतीक्षा',
      'hi': 'एडमिन अनुमोदन की प्रतीक्षा',
      'te': 'అడ్మిన్ ఆమోదం కోసం వేచి ఉంది',
      'ta': 'நிர்வாக ஒப்புதலுக்காக காத்திருக்கிறது',
    },
    'waiting_approval_body': {
      'en': 'Your profile has been saved. Please contact the Admin to approve your Gmail account so you can view client phone numbers and peer requests.',
      'kn': 'ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ಉಳಿಸಲಾಗಿದೆ. ಗ್ರಾಹಕರ ಫೋನ್ ಸಂಖ್ಯೆ ಮತ್ತು ಸಹ-ಪುರೋಹಿತ ಕಾರ್ಯಗಳನ್ನು ನೋಡಲು ನಿಮ್ಮ Gmail ಅನುಮೋದನೆಗಾಗಿ ಅಡ್ಮಿನ್ ಅವರನ್ನು ಸಂಪರ್ಕಿಸಿ.',
      'sa': 'भवतः विवरणं रक्षितम्। कृपया स्व-Gmail अनुमोदनाय प्रशासकं सम्पर्कयतु।',
      'hi': 'आपकी प्रोफ़ाइल सहेजी गई है। अपने Gmail के अनुमोदन के लिए कृपया एडमिन से संपर्क करें।',
      'te': 'మీ ప్రొఫైల్ సేవ్ చేయబడింది. మీ Gmail ఆమోదం కోసం దయచేసి అడ్మిన్‌ను సంప్రదించండి.',
      'ta': 'உங்கள் சுயவிவரம் சேமிக்கப்பட்டது. உங்கள் Gmail ஒப்புதலுக்கு நிர்வாகியைத் தொடர்பு கொள்ளவும்.',
    },
    'contact_admin_call': {
      'en': 'Call Admin',
      'kn': 'ಅಡ್ಮಿನ್‌ಗೆ ಕರೆ ಮಾಡಿ',
      'sa': 'प्रशासकं दूरवाण्या पृच्छतु',
      'hi': 'एडमिन को कॉल करें',
      'te': 'అడ్మిన్‌కు కాల్ చేయండి',
      'ta': 'நிர்வாகியை அழை',
    },
    'contact_admin_wa': {
      'en': 'WhatsApp Admin',
      'kn': 'ಅಡ್ಮಿನ್‌ಗೆ ವಾಟ್ಸಾಪ್ ಮಾಡಿ',
      'sa': 'प्रशासकाय व्हाट्सऐप',
      'hi': 'एडमिन को व्हाट्सएप करें',
      'te': 'అడ్మిన్‌కు వాట్సాప్ చేయండి',
      'ta': 'நிர்வாகிக்கு வாட்ஸ்அப்',
    },
    'suspended_title': {
      'en': 'Purohit Account Suspended',
      'kn': 'ಪುರೋಹಿತ ಖಾತೆ ಅಮಾನತುಗೊಂಡಿದೆ',
      'sa': 'पुरोहितखातं स्थगितम्',
      'hi': 'पुरोहित खाता निलंबित है',
      'te': 'పురోహిత ఖాతా సస్పెండ్ చేయబడింది',
      'ta': 'புரோஹிதர் கணக்கு இடைநிறுத்தப்பட்டது',
    },
    'outside_work_area': {
      'en': 'Outside your work area — browse only. Phone number is visible only to purohits serving this district.',
      'kn': 'ನಿಮ್ಮ ಕಾರ್ಯಕ್ಷೇತ್ರದ ಹೊರಗಿದೆ — ನೋಡಲು ಮಾತ್ರ. ಈ ಜಿಲ್ಲೆಯಲ್ಲಿ ಸೇವೆ ಸಲ್ಲಿಸುವ ಪುರೋಹಿತರಿಗೆ ಮಾತ್ರ ಫೋನ್ ಸಂಖ್ಯೆ ಕಾಣುತ್ತದೆ.',
      'sa': 'भवतः कार्यक्षेत्रात् बहिः। केवलं दर्शनाय।',
      'hi': 'आपके कार्यक्षेत्र से बाहर — केवल देखने के लिए। फोन नंबर केवल इस जिले के पुरोहितों को दिखेगा।',
      'te': 'మీ పని ప్రాంతం వెలుపల — చూడటానికి మాత్రమే. ఫోన్ నంబర్ ఈ జిల్లా పురోహితులకు మాత్రమే.',
      'ta': 'உங்கள் பணி பகுதிக்கு வெளியே — பார்வைக்கு மட்டும். தொலைபேசி எண் இப்பகுதி புரோஹிதர்களுக்கு மட்டும்.',
    },
    'flag_client': {
      'en': 'Flag Client',
      'kn': 'ಗ್ರಾಹಕರನ್ನು ವರದಿ ಮಾಡಿ',
      'sa': 'यजमानं सूचयतु',
      'hi': 'ग्राहक को फ्लैग करें',
      'te': 'క్లయింట్‌ను ఫ్లాగ్ చేయండి',
      'ta': 'வாடிக்கையாளரை புகாரளி',
    },
    'flagged_warning': {
      'en': 'Flagged by purohits',
      'kn': 'ಪುರೋಹಿತರಿಂದ ಎಚ್ಚರಿಕೆ ದಾಖಲಾಗಿದೆ',
      'sa': 'पुरोहितैः सावधानता सूचिता',
      'hi': 'पुरोहितों द्वारा फ्लैग किया गया',
      'te': 'పురోహితులు ఫ్లాగ్ చేశారు',
      'ta': 'புரோஹிதர்களால் புகாரளிக்கப்பட்டது',
    },
    // Peer requests
    'post_peer_request': {
      'en': 'Post Peer Purohit Requirement',
      'kn': 'ಸಹ ಪುರೋಹಿತರ ಅಗತ್ಯ ಪೋಸ್ಟ್ ಮಾಡಿ',
      'sa': 'सहपुरोहितापेक्षां प्रकाशयतु',
      'hi': 'सह-पुरोहित आवश्यकता पोस्ट करें',
      'te': 'సహ పురోహితుల అవసరం పోస్ట్ చేయండి',
      'ta': 'சக புரோஹிதர் தேவையை பதிவிடு',
    },
    'im_interested': {
      'en': "I'm Interested",
      'kn': 'ನನಗೆ ಆಸಕ್ತಿ ಇದೆ',
      'sa': 'मम रुचिः अस्ति',
      'hi': 'मुझे रुचि है',
      'te': 'నాకు ఆసక్తి ఉంది',
      'ta': 'எனக்கு விருப்பம் உள்ளது',
    },
    'approve_purohit': {
      'en': 'Approve & Exchange Phone',
      'kn': 'ಅನುಮೋದಿಸಿ ಮತ್ತು ಫೋನ್ ವಿನಿಮಯ',
      'sa': 'अनुमोदयतु दूरवाणीं च विनिमयतु',
      'hi': 'स्वीकारें और नंबर साझा करें',
      'te': 'ఆమోదించి ఫోన్ నంబర్ పంచుకోండి',
      'ta': 'அங்கீகரித்து எண் பரிமாறு',
    },
    'phone_after_approval_note': {
      'en': 'Phone numbers are exchanged only after the posting purohit approves you.',
      'kn': 'ಪೋಸ್ಟ್ ಮಾಡಿದ ಪುರೋಹಿತರು ನಿಮ್ಮನ್ನು ಅನುಮೋದಿಸಿದ ನಂತರ ಮಾತ್ರ ಫೋನ್ ಸಂಖ್ಯೆ ವಿನಿಮಯವಾಗುತ್ತದೆ.',
      'sa': 'प्रकाशकपुरोहितस्य अनुमोदनानन्तरमेव दूरवाणीसङ्ख्या विनिमया भवति।',
      'hi': 'पोस्ट करने वाले पुरोहित की स्वीकृति के बाद ही फोन नंबर साझा होंगे।',
      'te': 'పోస్ట్ చేసిన పురోహితుడు ఆమోదించిన తర్వాత మాత్రమే ఫోన్ నంబర్లు పంచుకోబడతాయి.',
      'ta': 'பதிவிட்ட புரோஹிதர் அங்கீகரித்த பிறகே தொலைபேசி எண்கள் பரிமாறப்படும்.',
    },
    'skills_needed': {
      'en': 'Knowledge / Skills Required',
      'kn': 'ಬೇಕಾದ ವೇದ / ಪೂಜಾ ಜ್ಞಾನ',
      'sa': 'आवश्यकं ज्ञानम् / कौशलम्',
      'hi': 'आवश्यक ज्ञान / कौशल',
      'te': 'అవసరమైన వేద / పూజ నైపుణ్యం',
      'ta': 'தேவையான வேத / பூஜை அறிவு',
    },
    'pay_per_person': {
      'en': 'Payment per Purohit (₹ — settled directly)',
      'kn': 'ಪ್ರತಿ ಪುರೋಹಿತರಿಗೆ ಸಂಭಾವನೆ (₹ — ನೇರವಾಗಿ)',
      'sa': 'दक्षिणा प्रतिपुरोहितम् (₹)',
      'hi': 'प्रति पुरोहित दक्षिणा (₹ — सीधा भुगतान)',
      'te': 'ఒక్కో పురోహితుడికి దక్షిణ (₹ — నేరుగా)',
      'ta': 'ஒரு புரோஹிதருக்கான தட்சிணை (₹ — நேரடியாக)',
    },
    'travel_food': {
      'en': 'Travel & Food Details',
      'kn': 'ಪ್ರಯಾಣ ಮತ್ತು ಭೋಜನ ವ್ಯವಸ್ಥೆ',
      'sa': 'यात्राभोजनव्यवस्था',
      'hi': 'यात्रा और भोजन व्यवस्था',
      'te': 'ప్రయాణ & భోజన ఏర్పాట్లు',
      'ta': 'பயணம் மற்றும் உணவு ஏற்பாடு',
    },
    // Calendar
    'add_free_slot': {
      'en': 'Add Free Availability Slot',
      'kn': 'ಲಭ್ಯವಿರುವ ಸಮಯ ಸೇರಿಸಿ',
      'sa': 'उपलब्धसमयं योजयतु',
      'hi': 'उपलब्ध समय जोड़ें',
      'te': 'అందుబాటులో ఉన్న సమయం జోడించండి',
      'ta': 'கிடைக்கும் நேரத்தை சேர்',
    },
    'slot_free': {
      'en': 'Free',
      'kn': 'ಲಭ್ಯ',
      'sa': 'उपलब्धः',
      'hi': 'उपलब्ध',
      'te': 'అందుబాటు',
      'ta': 'கிடைக்கும்',
    },
    'slot_booked': {
      'en': 'Booked',
      'kn': 'ಬುಕ್ ಆಗಿದೆ',
      'sa': 'आरक्षितम्',
      'hi': 'बुक किया गया',
      'te': 'బుక్ చేయబడింది',
      'ta': 'முன்பதிவு ஆனது',
    },
    'slot_blocked': {
      'en': 'Blocked (Personal)',
      'kn': 'ವೈಯಕ್ತಿಕ (ಲಭ್ಯವಿಲ್ಲ)',
      'sa': 'व्यक्तिगतम्',
      'hi': 'व्यक्तिगत (व्यस्त)',
      'te': 'వ్యక్తిగతం',
      'ta': 'தனிப்பட்டது',
    },
    // Drive & privacy
    'drive_backup': {
      'en': 'Google Drive Backup',
      'kn': 'Google Drive ಬ್ಯಾಕಪ್',
      'sa': 'गूगल-ड्राइव् रक्षणम्',
      'hi': 'गूगल ड्राइव बैकअप',
      'te': 'గూగుల్ డ్రైవ్ బ్యాకప్',
      'ta': 'கூகுள் டிரைவ் காப்பு',
    },
    'backup_now': {
      'en': 'Back up to Drive',
      'kn': 'Drive ಗೆ ಬ್ಯಾಕಪ್ ಮಾಡಿ',
      'sa': 'ड्राइव् मध्ये रक्षतु',
      'hi': 'ड्राइव में बैकअप करें',
      'te': 'డ్రైవ్‌కు బ్యాకప్ చేయండి',
      'ta': 'டிரைவில் காப்பு எடு',
    },
    'restore_drive': {
      'en': 'Restore from Drive',
      'kn': 'Drive ನಿಂದ ಮರಳಿ ಪಡೆಯಿರಿ',
      'sa': 'ड्राइव् तः पुनः प्राप्नोतु',
      'hi': 'ड्राइव से रीस्टोर करें',
      'te': 'డ్రైవ్ నుండి పునరుద్ధరించండి',
      'ta': 'டிரைவிலிருந்து மீட்டெடு',
    },
    'privacy_and_data': {
      'en': 'Privacy & Data Controls',
      'kn': 'ಗೌಪ್ಯತೆ ಮತ್ತು ಡೇಟಾ ನಿಯಂತ್ರಣ',
      'sa': 'गोपनीयता दत्तांशनियन्त्रणं च',
      'hi': 'गोपनीयता और डेटा नियंत्रण',
      'te': 'గోప్యత & డేటా నియంత్రణ',
      'ta': 'தனியுரிமை மற்றும் தரவு கட்டுப்பாடு',
    },
    'delete_my_data': {
      'en': 'Delete My Purohit Seva Data',
      'kn': 'ನನ್ನ ಪುರೋಹಿತ ಸೇವಾ ಡೇಟಾ ಅಳಿಸಿ',
      'sa': 'मम दत्तांशं विलोपयतु',
      'hi': 'मेरा पुरोहित सेवा डेटा हटाएं',
      'te': 'నా పురోహిత సేవ డేటా తొలగించండి',
      'ta': 'என் புரோஹித சேவை தரவை நீக்கு',
    },
    // Shakhas
    'shakha_RIGVEDA': {
      'en': 'Rigveda',
      'kn': 'ಋಗ್ವೇದ',
      'sa': 'ऋग्वेदः',
      'hi': 'ऋग्वेद',
      'te': 'ఋగ్వేదం',
      'ta': 'ரிக் வேதம்',
    },
    'shakha_KRISHNA_YAJURVEDA': {
      'en': 'Krishna Yajurveda',
      'kn': 'ಕೃಷ್ಣ ಯಜುರ್ವೇದ',
      'sa': 'कृष्णयजुर्वेदः',
      'hi': 'कृष्ण यजुर्वेद',
      'te': 'కృష్ణ యజుర్వేదం',
      'ta': 'கிருஷ்ண யஜுர் வேதம்',
    },
    'shakha_SHUKLA_YAJURVEDA': {
      'en': 'Shukla Yajurveda',
      'kn': 'ಶುಕ್ಲ ಯಜುರ್ವೇದ',
      'sa': 'शुक्लयजुर्वेदः',
      'hi': 'शुक्ल यजुर्वेद',
      'te': 'శుక్ల యజుర్వేదం',
      'ta': 'சுக்ல யஜுர் வேதம்',
    },
    'shakha_SAMAVEDA': {
      'en': 'Samaveda',
      'kn': 'ಸಾಮವೇದ',
      'sa': 'सामवेदः',
      'hi': 'सामवेद',
      'te': 'సామవేదం',
      'ta': 'சாம வேதம்',
    },
    'shakha_ATHARVAVEDA': {
      'en': 'Atharvaveda',
      'kn': 'ಅಥರ್ವವೇದ',
      'sa': 'अथर्ववेदः',
      'hi': 'अथर्ववेद',
      'te': 'అథర్వవేదం',
      'ta': 'அதர்வண வேதம்',
    },
    'shakha_AGAMA_SMART': {
      'en': 'Smarta / Agama',
      'kn': 'ಸ್ಮಾರ್ತ / ಆಗಮ',
      'sa': 'स्मार्तः / आगमः',
      'hi': 'स्मार्त / आगम',
      'te': 'స్మార్త / ఆగమ',
      'ta': 'ஸ்மார்த்த / ஆகமம்',
    },
    'shakha_MADHVA': {
      'en': 'Madhva Sampradaya',
      'kn': 'ಮಾಧ್ವ ಸಂಪ್ರದಾಯ',
      'sa': 'माध्वसम्प्रदायः',
      'hi': 'माध्व संप्रदाय',
      'te': 'మాధ్వ సంప్రదాయం',
      'ta': 'மாத்வ சம்பிரதாயம்',
    },
    'shakha_SRIVAISHNAVA': {
      'en': 'Sri Vaishnava',
      'kn': 'ಶ್ರೀವೈಷ್ಣವ',
      'sa': 'श्रीवैष्णवः',
      'hi': 'श्रीवैष्णव',
      'te': 'శ్రీవైష్ణవ',
      'ta': 'ஸ்ரீவைஷ்ணவம்',
    },
    'shakha_SHAIVA': {
      'en': 'Shaiva / Veerashaiva',
      'kn': 'ಶೈವ / ವೀರಶೈವ',
      'sa': 'शैवः / वीरशैवः',
      'hi': 'शैव / वीरशैव',
      'te': 'శైవ / వీరశైవ',
      'ta': 'சைவம் / வீரசைவம்',
    },
    'shakha_OTHER': {
      'en': 'Other Tradition',
      'kn': 'ಇತರ ಸಂಪ್ರದಾಯ',
      'sa': 'अन्यसम्प्रदायः',
      'hi': 'अन्य संप्रदाय',
      'te': 'ఇతర సంప్రదాయం',
      'ta': 'பிற மரபு',
    },
    // Flag reasons
    'flag_NO_SHOW': {
      'en': 'No-show / Not at home',
      'kn': 'ಸ್ಥಳದಲ್ಲಿ ಇರಲಿಲ್ಲ',
      'sa': 'अनुपस्थितिः',
      'hi': 'उपस्थित नहीं थे',
      'te': 'అక్కడ లేరు',
      'ta': 'இடத்தில் இல்லை',
    },
    'flag_FAKE_JOB': {
      'en': 'Fake / Test job',
      'kn': 'ನಕಲಿ ಪೋಸ್ಟ್',
      'sa': 'मिथ्याकार्यम्',
      'hi': 'नकली पोस्ट',
      'te': 'నకిలీ పోస్ట్',
      'ta': 'போலி பதிவு',
    },
    'flag_PAYMENT_ISSUE': {
      'en': 'Did not pay as agreed',
      'kn': 'ಒಪ್ಪಿದ ಸಂಭಾವನೆ ನೀಡಲಿಲ್ಲ',
      'sa': 'दक्षिणासमस्या',
      'hi': 'तय दक्षिणा नहीं दी',
      'te': 'ఒప్పుకున్న దక్షిణ ఇవ్వలేదు',
      'ta': 'ஒப்புக்கொண்ட தட்சிணை வழங்கவில்லை',
    },
    'flag_ABUSIVE': {
      'en': 'Abusive behaviour',
      'kn': 'ಅಸಭ್ಯ ವರ್ತನೆ',
      'sa': 'असभ्यव्यवहारः',
      'hi': 'अभद्र व्यवहार',
      'te': 'అసభ్య ప్రవర్తన',
      'ta': 'தவறான நடத்தை',
    },
    'flag_LAST_MINUTE_CANCEL': {
      'en': 'Last-minute cancellation',
      'kn': 'ಕೊನೆಯ ಕ್ಷಣದಲ್ಲಿ ರದ್ದು',
      'sa': 'अन्तिमक्षणे निरसनम्',
      'hi': 'अंतिम समय में रद्द किया',
      'te': 'చివరి నిమిషంలో రద్దు',
      'ta': 'கடைசி நேர ரத்து',
    },
    // Job statuses
    'job_status_open': {
      'en': 'Open',
      'kn': 'ತೆರೆದಿದೆ',
      'sa': 'सक्रियम्',
      'hi': 'खुला',
      'te': 'తెరిచి ఉంది',
      'ta': 'திறந்துள்ளது',
    },
    'job_status_filled': {
      'en': 'Purohit Found',
      'kn': 'ಪುರೋಹಿತರು ಸಿಕ್ಕರು',
      'sa': 'पूर्णम्',
      'hi': 'पुरोहित मिल गए',
      'te': 'పూర్తయింది',
      'ta': 'முடிந்தது',
    },
    'job_status_cancelled': {
      'en': 'Cancelled',
      'kn': 'ರದ್ದಾಗಿದೆ',
      'sa': 'निरस्तम्',
      'hi': 'रद्द',
      'te': 'రద్దయింది',
      'ta': 'ரத்து செய்யப்பட்டது',
    },
    'job_status_expired': {
      'en': 'Expired',
      'kn': 'ಅವಧಿ ಮುಗಿದಿದೆ',
      'sa': 'कालातीतम्',
      'hi': 'समाप्त',
      'te': 'గడువు ముగిసింది',
      'ta': 'காலாவதியானது',
    },
    // Peer statuses
    'peer_status_open': {
      'en': 'Open',
      'kn': 'ತೆರೆದಿದೆ',
      'sa': 'सक्रियम्',
      'hi': 'खुला',
      'te': 'తెరిచి ఉంది',
      'ta': 'திறந்துள்ளது',
    },
    'peer_status_filled': {
      'en': 'Filled',
      'kn': 'ಭರ್ತಿಯಾಗಿದೆ',
      'sa': 'पूर्णम्',
      'hi': 'भर गया',
      'te': 'నిండింది',
      'ta': 'நிரம்பியது',
    },
    'peer_status_expired': {
      'en': 'Expired',
      'kn': 'ಅವಧಿ ಮುಗಿದಿದೆ',
      'sa': 'कालातीतम्',
      'hi': 'समाप्त',
      'te': 'గడువు ముగిసింది',
      'ta': 'காலாவதியானது',
    },
    'peer_status_interested': {
      'en': 'Interested (Waiting Approval)',
      'kn': 'ಆಸಕ್ತಿ ಸಲ್ಲಿಸಲಾಗಿದೆ (ಅನುಮೋದನೆಗೆ ಕಾಯುತ್ತಿದೆ)',
      'sa': 'रुचिः निवेदिता',
      'hi': 'रुचि भेजी (स्वीकृति प्रतीक्षित)',
      'te': 'ఆసక్తి పంపారు (ఆమోదం కోసం)',
      'ta': 'விருப்பம் அனுப்பப்பட்டது',
    },
    'peer_status_approved': {
      'en': 'Approved (Contact Unlocked)',
      'kn': 'ಅನುಮೋದಿಸಲಾಗಿದೆ (ಫೋನ್ ಲಭ್ಯ)',
      'sa': 'अनुमोदितम् (सम्पर्कः मुक्तः)',
      'hi': 'स्वीकृत (नंबर उपलब्ध)',
      'te': 'ఆమోదించబడింది (నంబర్ అందుబాటు)',
      'ta': 'அங்கீகரிக்கப்பட்டது (எண் திறந்தது)',
    },
    'peer_status_not_selected': {
      'en': 'Positions Filled',
      'kn': 'ಸ್ಥಾನಗಳು ಭರ್ತಿಯಾಗಿವೆ',
      'sa': 'स्थानानि पूर्णानि',
      'hi': 'स्थान भर गए',
      'te': 'స్థానాలు నిండాయి',
      'ta': 'இடங்கள் நிரம்பின',
    },
    'give_peer_review': {
      'en': 'Give Peer Review',
      'kn': 'ಸಹ-ಪುರೋಹಿತ ವಿಮರ್ಶೆ ನೀಡಿ',
      'sa': 'सहपुरोहितसमीक्षा',
      'hi': 'सह-पुरोहित समीक्षा दें',
      'te': 'సహ పురోహిత సమీక్ష ఇవ్వండి',
      'ta': 'சக புரோஹிதர் மதிப்பீடு செய்க',
    },
    'fellow_purohits': {
      'en': 'Fellow Purohits',
      'kn': 'ಸಹ ಪುರೋಹಿತರು',
      'sa': 'सहपुरोहिताः',
      'hi': 'सह-पुरोहित',
      'te': 'సహ పురోహితులు',
      'ta': 'சக புரோஹிதர்கள்',
    },
    'peer_rating_label': {
      'en': 'Peer',
      'kn': 'ಸಹ-ಪುರೋಹಿತ',
      'sa': 'सहपुरोहितः',
      'hi': 'सह-पुरोहित',
      'te': 'సహ-పురోహిత',
      'ta': 'சக புரோஹிதர்',
    },
    'peer_review_saved': {
      'en': 'Peer review submitted!',
      'kn': 'ಸಹ-ಪುರೋಹಿತ ವಿಮರ್ಶೆ ಉಳಿಸಲಾಗಿದೆ!',
      'sa': 'सहपुरोहितसमीक्षा रक्षिता!',
      'hi': 'सह-पुरोहित समीक्षा सहेजी गई!',
      'te': 'సహ పురోహిత సమీక్ష సేవ్ చేయబడింది!',
      'ta': 'சக புரோஹிதர் மதிப்பீடு சேமிக்கப்பட்டது!',
    },
    'already_reviewed_peer': {
      'en': 'You have already reviewed this purohit.',
      'kn': 'ನೀವು ಈ ಪುರೋಹಿತರಿಗೆ ಈಗಾಗಲೇ ವಿಮರ್ಶೆ ನೀಡಿದ್ದೀರಿ.',
      'sa': 'भवता पूर्वमेव अस्य पुरोहितस्य समीक्षा दत्ता।',
      'hi': 'आप इस पुरोहित की समीक्षा पहले ही दे चुके हैं।',
      'te': 'మీరు ఈ పురోహితుడికి ఇప్పటికే సమీక్ష ఇచ్చారు.',
      'ta': 'இந்த புரோஹிதருக்கு நீங்கள் ஏற்கனவே மதிப்பீடு அளித்துவிட்டீர்கள்.',
    },
  };
}

class PurohitLangService extends ChangeNotifier {
  static const _prefKey = 'purohit_seva_lang';
  SharedPreferences? _prefs;
  String _lang = 'kn';

  String get lang => _lang;

  String t(String key) => PurohitL10n.t(key, _lang);

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final saved = _prefs?.getString(_prefKey);
    if (saved != null &&
        PurohitL10n.supportedLanguages.any((l) => l.code == saved)) {
      _lang = saved;
    }
    notifyListeners();
  }

  Future<void> setLang(String code, {String? uid}) async {
    if (_lang == code) return;
    if (!PurohitL10n.supportedLanguages.any((l) => l.code == code)) return;
    _lang = code;
    await _prefs?.setString(_prefKey, code);
    notifyListeners();
    if (uid != null && Firebase.apps.isNotEmpty) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(uid).set(
          {'lang': code, 'updatedAt': FieldValue.serverTimestamp()},
          SetOptions(merge: true),
        );
      } catch (_) {}
    }
  }
}
