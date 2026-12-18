import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService extends ChangeNotifier {
  static const _webClientId =
      '396596689592-m7cbdco2c6nomltrs5r42a7bdhatkala.apps.googleusercontent.com';

  FirebaseAuth? _auth;
  GoogleSignIn? _googleSignIn;
  StreamSubscription<User?>? _authSub;
  SharedPreferences? _prefs;

  User? _user;
  bool _isBusy = false;
  bool _isProfileLoading = false;
  bool _isProfileComplete = false;
  String _fullName = '';
  String _phone = '';
  String? _error;

  User? get user => _user;
  bool get isSignedIn => _user != null;
  bool get isBusy => _isBusy;
  bool get isProfileLoading => _isProfileLoading;
  bool get isProfileComplete => _user != null && _isProfileComplete;
  String get fullName => _fullName;
  String get phone => _phone;
  String? get error => _error;
  String? get uid => _user?.uid;
  String? get email => _user?.email;
  String? get displayName =>
      _fullName.isNotEmpty ? _fullName : _user?.displayName;
  String? get photoUrl => _user?.photoURL;

  String get _platformLabel {
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      default:
        return defaultTargetPlatform.name;
    }
  }

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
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
    if (_user != null) {
      _loadCachedProfile(_user!.uid);
      unawaited(_loadAndRefreshProfile(_user!));
    }
    _authSub = _auth!.authStateChanges().listen((u) {
      final prevUid = _user?.uid;
      _user = u;
      if (u == null) {
        _isProfileComplete = false;
        _isProfileLoading = false;
        _fullName = '';
        _phone = '';
        notifyListeners();
      } else if (u.uid != prevUid) {
        _loadCachedProfile(u.uid);
        notifyListeners();
        unawaited(_loadAndRefreshProfile(u));
      }
    });
    notifyListeners();
  }

  void _loadCachedProfile(String uid) {
    _fullName = _prefs?.getString('profile_name_$uid') ?? '';
    _phone = _prefs?.getString('profile_phone_$uid') ?? '';
    _isProfileComplete = _prefs?.getBool('profile_complete_$uid') ?? false;
  }

  Future<void> _saveCachedProfile(
    String uid, {
    required String fullName,
    required String phone,
    required bool complete,
  }) async {
    await _prefs?.setString('profile_name_$uid', fullName);
    await _prefs?.setString('profile_phone_$uid', phone);
    await _prefs?.setBool('profile_complete_$uid', complete);
  }

  Future<void> _loadAndRefreshProfile(User user) async {
    if (Firebase.apps.isEmpty) return;
    _isProfileLoading = !_isProfileComplete;
    notifyListeners();

    try {
      final docRef =
          FirebaseFirestore.instance.collection('users').doc(user.uid);
      final snap = await docRef.get();
      if (snap.exists && snap.data() != null) {
        final data = snap.data()!;
        final name = (data['fullName'] ?? data['displayName'] ?? '').toString().trim();
        final phone = (data['phone'] ?? '').toString().trim();
        final complete = name.isNotEmpty && phone.isNotEmpty;

        if (name.isNotEmpty) _fullName = name;
        if (phone.isNotEmpty) _phone = phone;
        _isProfileComplete = complete;
        await _saveCachedProfile(
          user.uid,
          fullName: _fullName,
          phone: _phone,
          complete: complete,
        );
      }

      // Record login activity & basic metadata for admin monitoring
      await docRef.set(
        {
          'uid': user.uid,
          if (user.email != null) 'email': user.email,
          if (user.photoURL != null) 'photoUrl': user.photoURL,
          if (!snap.exists) 'createdAt': FieldValue.serverTimestamp(),
          if (!snap.exists && user.displayName != null)
            'displayName': user.displayName,
          'platform': _platformLabel,
          'lastLoginAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('⚠️ Profile load warning: $e');
    } finally {
      _isProfileLoading = false;
      notifyListeners();
    }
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
        try {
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
        } catch (nativeErr) {
          debugPrint('⚠️ Native GoogleSignIn failed ($nativeErr), trying Firebase OAuth flow...');
          final provider = GoogleAuthProvider()
            ..setCustomParameters({'prompt': 'select_account'});
          final cred = await _auth!.signInWithProvider(provider);
          _user = cred.user;
        }
      }

      if (_user != null) {
        _loadCachedProfile(_user!.uid);
        await _loadAndRefreshProfile(_user!);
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

  Future<bool> saveUserProfile({
    required String fullName,
    required String phone,
  }) async {
    final user = _user;
    if (user == null || Firebase.apps.isEmpty) {
      _error = 'ಮೊದಲು Google ಮೂಲಕ ಸೈನ್ ಇನ್ ಮಾಡಿ';
      notifyListeners();
      return false;
    }
    final cleanName = fullName.trim();
    final cleanPhone = phone.trim();
    if (cleanName.isEmpty || cleanPhone.isEmpty) {
      _error = 'ದಯವಿಟ್ಟು ಹೆಸರು ಮತ್ತು ಮೊಬೈಲ್ ಸಂಖ್ಯೆ ನಮೂದಿಸಿ';
      notifyListeners();
      return false;
    }

    _isBusy = true;
    _error = null;
    notifyListeners();

    try {
      final docRef =
          FirebaseFirestore.instance.collection('users').doc(user.uid);
      await docRef.set(
        {
          'uid': user.uid,
          if (user.email != null) 'email': user.email,
          if (user.photoURL != null) 'photoUrl': user.photoURL,
          'displayName': cleanName,
          'fullName': cleanName,
          'phone': cleanPhone,
          'platform': _platformLabel,
          'profileCompleted': true,
          'lastLoginAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      _fullName = cleanName;
      _phone = cleanPhone;
      _isProfileComplete = true;
      await _saveCachedProfile(
        user.uid,
        fullName: cleanName,
        phone: cleanPhone,
        complete: true,
      );
      _isBusy = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('❌ Save profile error: $e');
      _error = 'ವಿವರಗಳನ್ನು ಉಳಿಸಲು ವಿಫಲವಾಗಿದೆ: $e';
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
      _isProfileComplete = false;
      _fullName = '';
      _phone = '';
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
