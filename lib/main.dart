import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'services/stotra_service.dart';
import 'services/bookmark_service.dart';
import 'services/veda_service.dart';
import 'services/scripture_service.dart';
import 'services/auth_service.dart';
import 'features/purohit_seva/l10n/purohit_l10n.dart';
import 'features/purohit_seva/services/purohit_seva_service.dart';
import 'theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    const webOptions = FirebaseOptions(
      apiKey: "AIzaSyC-Xqs_9z5hWQObGqPVUvo0jmWzQjUuo0k",
      authDomain: "bharatiyam-grantha-sudha.firebaseapp.com",
      projectId: "bharatiyam-grantha-sudha",
      storageBucket: "bharatiyam-grantha-sudha.firebasestorage.app",
      messagingSenderId: "396596689592",
      appId: "1:396596689592:web:e24a32f238b6546432924d",
      measurementId: "G-LS7BG9X2P6",
    );
    const androidOptions = FirebaseOptions(
      apiKey: "AIzaSyCagy7GSd1j1qu4q6UqbGDUM4wpXN-ItTI",
      appId: "1:396596689592:android:1ec30ea7f8110cd632924d",
      messagingSenderId: "396596689592",
      projectId: "bharatiyam-grantha-sudha",
      storageBucket: "bharatiyam-grantha-sudha.firebasestorage.app",
    );
    await Firebase.initializeApp(
      options: kIsWeb ? webOptions : androidOptions,
    );
    debugPrint('🔥 Firebase initialized successfully');
  } catch (e) {
    debugPrint('⚠️ Firebase initialization failed: $e');
  }

  final stotraService = StotraService();
  final bookmarkService = BookmarkService();
  final vedaService = VedaService();
  final scriptureService = ScriptureService();
  final authService = AuthService();
  final purohitLangService = PurohitLangService();
  final purohitSevaService = PurohitSevaService();

  await bookmarkService.init();
  await authService.init();
  await purohitLangService.init();
  await purohitSevaService.init();

  void syncAuthUser() {
    bookmarkService.attachUser(
      uid: authService.uid,
      email: authService.email,
      displayName: authService.displayName,
    );
    purohitSevaService.attachUser(
      uid: authService.uid,
      email: authService.email,
      displayName: authService.displayName,
      photoUrl: authService.photoUrl,
    );
    scriptureService.setAdminAccess(purohitSevaService.isAdmin);
  }

  syncAuthUser();
  authService.addListener(syncAuthUser);
  purohitSevaService.addListener(() {
    scriptureService.setAdminAccess(purohitSevaService.isAdmin);
  });

  stotraService.init(); // Load async, show loading state
  scriptureService.init(); // Load async

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: stotraService),
        ChangeNotifierProvider.value(value: bookmarkService),
        ChangeNotifierProvider.value(value: vedaService),
        ChangeNotifierProvider.value(value: scriptureService),
        ChangeNotifierProvider.value(value: authService),
        ChangeNotifierProvider.value(value: purohitLangService),
        ChangeNotifierProvider.value(value: purohitSevaService),
      ],
      child: const BharatiyamGranthaSudhaApp(),
    ),
  );
}

class BharatiyamGranthaSudhaApp extends StatelessWidget {
  const BharatiyamGranthaSudhaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<BookmarkService, AuthService>(
      builder: (context, bookmarks, auth, _) {
        return MaterialApp(
          title: 'ಭಾರತೀಯಂ ಗ್ರಂಥ ಸುಧಾ',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme(bookmarks.themeColorIndex),
          darkTheme: AppTheme.darkTheme(bookmarks.themeColorIndex),
          themeMode: bookmarks.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          home: auth.isProfileComplete
              ? const HomeScreen()
              : const LoginScreen(),
        );
      },
    );
  }
}
