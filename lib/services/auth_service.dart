import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService extends ChangeNotifier {
  static const _webClientId =
      '396596689592-m7cbdco2c6nomltrs5r42a7bdhatkala.apps.googleusercontent.com';

  FirebaseAuth? _auth;
  GoogleSignIn? _googleSignIn;
  StreamSubscription<User?>? _authSub;

  User? _user;
  bool _isBusy = false;
  String? _error;

  User? get user => _user;
  bool get isSignedIn => _user != null;
  bool get isBusy => _isBusy;
  String? get error => _error;
  String? get uid => _user?.uid;
  String? get email => _user?.email;
  String? get displayName => _user?.displayName;
  String? get photoUrl => _user?.photoURL;

  Future<void> init() async {
    if (Firebase.apps.isEmpty) {
      debugPrint('⚠️ AuthService: Firebase not initialized');
      return;
    }
    _auth = FirebaseAuth.instance;
    if (!kIsWeb) {
      _googleSignIn = GoogleSignIn(
        scopes: ['email', 'profile'],
        serverClientId: _webClientId,
      );
    }
    _user = _auth!.currentUser;
    _authSub = _auth!.authStateChanges().listen((u) {
      _user = u;
      notifyListeners();
    });
    notifyListeners();
  }

  Future<bool> signInWithGoogle() async {
    if (_auth == null) {
      _error = 'Firebase ಸಿದ್ಧವಾಗಿಲ್ಲ';
      notifyListeners();
      return false;
    }
    _isBusy = true;
    _error = null;
    notifyListeners();

    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider()
          ..setCustomParameters({'prompt': 'select_account'});
        final cred = await _auth!.signInWithPopup(provider);
        _user = cred.user;
      } else {
        _googleSignIn ??= GoogleSignIn(
          scopes: ['email', 'profile'],
          serverClientId: _webClientId,
        );
        final googleUser = await _googleSignIn!.signIn();
        if (googleUser == null) {
          _isBusy = false;
          notifyListeners();
          return false; // User cancelled
        }
        final googleAuth = await googleUser.authentication;
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        final cred = await _auth!.signInWithCredential(credential);
        _user = cred.user;
      }
      _isBusy = false;
      notifyListeners();
      return _user != null;
    } catch (e) {
      debugPrint('❌ Google Sign-In error: $e');
      _error = 'Google ಸೈನ್-ಇನ್ ವಿಫಲವಾಗಿದೆ: $e';
      _isBusy = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    if (_auth == null) return;
    _isBusy = true;
    _error = null;
    notifyListeners();

    try {
      if (!kIsWeb && _googleSignIn != null) {
        await _googleSignIn!.signOut();
      }
      await _auth!.signOut();
      _user = null;
    } catch (e) {
      debugPrint('❌ Sign-out error: $e');
      _error = 'ಸೈನ್-ಔಟ್ ವಿಫಲವಾಗಿದೆ: $e';
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
