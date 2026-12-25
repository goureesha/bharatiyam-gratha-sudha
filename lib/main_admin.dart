import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'features/purohit_seva/admin/purohit_admin_dashboard_screen.dart';
import 'features/purohit_seva/l10n/purohit_l10n.dart';
import 'features/purohit_seva/services/purohit_seva_service.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';

/// Standalone Flutter Web Admin Dashboard entry point.
/// Build with:
/// flutter build web -t lib/main_admin.dart --release --base-href "/bharatiyam-gratha-sudha/admin/"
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
  } catch (e) {
    debugPrint('⚠️ Admin Firebase init failed: $e');
  }

  final authService = AuthService();
  final langService = PurohitLangService();
  final purohitService = PurohitSevaService();

  await authService.init();
  await langService.init();
  await purohitService.init();

  void syncUser() {
    purohitService.attachUser(
      uid: authService.uid,
      email: authService.email,
      displayName: authService.displayName,
      photoUrl: authService.photoUrl,
    );
  }

  syncUser();
  authService.addListener(syncUser);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authService),
        ChangeNotifierProvider.value(value: langService),
        ChangeNotifierProvider.value(value: purohitService),
      ],
      child: const BharatiyamAdminApp(),
    ),
  );
}

class BharatiyamAdminApp extends StatelessWidget {
  const BharatiyamAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bharatiyam Purohit Seva — Admin',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(0),
      darkTheme: AppTheme.darkTheme(0),
      themeMode: ThemeMode.system,
      home: const _AdminAuthGate(),
    );
  }
}

class _AdminAuthGate extends StatelessWidget {
  const _AdminAuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final svc = context.watch<PurohitSevaService>();

    if (!auth.isSignedIn) {
      return Scaffold(
        body: Center(
          child: Card(
            margin: const EdgeInsets.all(24),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/images/app_logo.png',
                      width: 72,
                      height: 72,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Purohit Seva Admin Console',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Sign in with an authorized admin Google account.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: auth.isBusy ? null : auth.signInWithGoogle,
                      icon: const Icon(Icons.login_rounded),
                      label: const Text('Sign in with Google'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (!svc.isAdmin) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline_rounded,
                    size: 56, color: Colors.red),
                const SizedBox(height: 12),
                Text(
                  'Access Denied for ${auth.email}',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: auth.signOut,
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return const PurohitAdminDashboardScreen();
  }
}
