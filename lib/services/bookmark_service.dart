import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ReadingViewMode {
  full, // Moola + Shabdartha + Bhavartha + Vyakhyana
  bhavarthaVyakhyana, // Moola + Bhavartha + Vyakhyana (without Shabdartha)
  moolaOnly, // Moola Shloka only
}

class FavoriteShloka {
  final String id;
  final String stotraId;
  final String stotraTitle;
  final String categoryTitle;
  final String moolaText;
  final String meaningText;

  const FavoriteShloka({
    required this.id,
    required this.stotraId,
    required this.stotraTitle,
    required this.categoryTitle,
    required this.moolaText,
    this.meaningText = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'stotraId': stotraId,
        'stotraTitle': stotraTitle,
        'categoryTitle': categoryTitle,
        'moolaText': moolaText,
        'meaningText': meaningText,
      };

  factory FavoriteShloka.fromJson(Map<String, dynamic> json) => FavoriteShloka(
        id: json['id'] as String? ?? '',
        stotraId: json['stotraId'] as String? ?? '',
        stotraTitle: json['stotraTitle'] as String? ?? '',
        categoryTitle: json['categoryTitle'] as String? ?? '',
        moolaText: json['moolaText'] as String? ?? '',
        meaningText: json['meaningText'] as String? ?? '',
      );
}

class BookmarkService extends ChangeNotifier {
  static const _kBookmarks = 'bookmarked_ids';
  static const _kFavoriteShlokas = 'favorite_shlokas';
  static const _kDarkMode = 'dark_mode';
  static const _kFontSize = 'font_size';
  static const _kThemeColorIndex = 'theme_color_index';
  static const _kSwahakaraMode = 'swahakara_mode';
  static const _kShlokaOnlyMode = 'shloka_only_mode';
  static const _kGranthaBgId = 'grantha_bg_id';
  static const _kGranthaZoom = 'grantha_zoom';
  static const _kHideShabdartha = 'hide_shabdartha';
  static const _kAutoScrollSpeed = 'auto_scroll_speed';

  SharedPreferences? _prefs;
  Set<String> _bookmarkedIds = {};
  List<FavoriteShloka> _favoriteShlokas = [];
  bool _isDarkMode = false;
  double _fontSize = 20.0;
  int _themeColorIndex = 0;
  bool _isSwahakaraMode = false;
  bool _isShlokaOnlyMode = false;
  String _granthaBgId = 'paper';
  double _granthaZoom = 1.0;
  bool _hideShabdartha = false;
  double _autoScrollSpeed = 35.0;

  // Cloud backup/sync state
  String? _uid;
  String? _userEmail;
  String? _userName;
  bool _isSyncing = false;
  DateTime? _lastSyncedAt;
  String? _syncError;
  Timer? _debounceTimer;

  Set<String> get bookmarkedIds => _bookmarkedIds;
  List<FavoriteShloka> get favoriteShlokas => List.unmodifiable(_favoriteShlokas);
  bool get isDarkMode => _isDarkMode;
  double get fontSize => _fontSize;
  int get themeColorIndex => _themeColorIndex;
  bool get isSwahakaraMode => _isSwahakaraMode;
  bool get isShlokaOnlyMode => _isShlokaOnlyMode;
  String get granthaBgId => _granthaBgId;
  double get granthaZoom => _granthaZoom;
  bool get hideShabdartha => _hideShabdartha;
  double get autoScrollSpeed => _autoScrollSpeed;
  ReadingViewMode get readingViewMode {
    if (_isShlokaOnlyMode) return ReadingViewMode.moolaOnly;
    if (_hideShabdartha) return ReadingViewMode.bhavarthaVyakhyana;
    return ReadingViewMode.full;
  }

  int get count => _bookmarkedIds.length + _favoriteShlokas.length;

  bool get isSyncing => _isSyncing;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get syncError => _syncError;
  bool get hasCloudAccount => _uid != null;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final saved = _prefs?.getString(_kBookmarks);
    if (saved != null) {
      _bookmarkedIds = Set<String>.from(json.decode(saved));
    }
    final savedShlokas = _prefs?.getString(_kFavoriteShlokas);
    if (savedShlokas != null) {
      try {
        final decoded = json.decode(savedShlokas) as List<dynamic>;
        _favoriteShlokas = decoded
            .map((e) => FavoriteShloka.fromJson(Map<String, dynamic>.from(e)))
            .where((s) => s.id.isNotEmpty && s.moolaText.isNotEmpty)
            .toList();
      } catch (_) {
        _favoriteShlokas = [];
      }
    }
    _isDarkMode = _prefs?.getBool(_kDarkMode) ?? false;
    _fontSize = _prefs?.getDouble(_kFontSize) ?? 20.0;
    _themeColorIndex = _prefs?.getInt(_kThemeColorIndex) ?? 0;
    _isSwahakaraMode = _prefs?.getBool(_kSwahakaraMode) ?? false;
    _isShlokaOnlyMode = _prefs?.getBool(_kShlokaOnlyMode) ?? false;
    _granthaBgId = _prefs?.getString(_kGranthaBgId) ?? 'paper';
    _granthaZoom =
        (_prefs?.getDouble(_kGranthaZoom) ?? 1.0).clamp(0.75, 2.0);
    _hideShabdartha = _prefs?.getBool(_kHideShabdartha) ?? false;
    _autoScrollSpeed =
        (_prefs?.getDouble(_kAutoScrollSpeed) ?? 35.0).clamp(10.0, 160.0);
    notifyListeners();
  }

  void attachUser({String? uid, String? email, String? displayName}) {
    if (_uid == uid) {
      _userEmail = email ?? _userEmail;
      _userName = (displayName != null && displayName.isNotEmpty)
          ? displayName
          : _userName;
      return;
    }
    _debounceTimer?.cancel();
    _uid = uid;
    _userEmail = email;
    _userName = displayName;
    _syncError = null;

    if (uid == null) {
      _lastSyncedAt = null;
      _isSyncing = false;
      notifyListeners();
      return;
    }

    syncOnSignIn();
  }

  Future<void> syncOnSignIn() async {
    if (_uid == null || Firebase.apps.isEmpty) return;
    _isSyncing = true;
    _syncError = null;
    notifyListeners();

    try {
      final docRef = FirebaseFirestore.instance.collection('users').doc(_uid);
      final snap = await docRef.get();

      if (snap.exists && snap.data() != null) {
        final data = snap.data()!;
        final cloudIds = (data['bookmarkedIds'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toSet();

        final cloudShlokasRaw =
            data['favoriteShlokas'] as List<dynamic>? ?? [];
        final cloudShlokas = cloudShlokasRaw
            .whereType<Map>()
            .map((e) => FavoriteShloka.fromJson(Map<String, dynamic>.from(e)))
            .where((s) => s.id.isNotEmpty && s.moolaText.isNotEmpty)
            .toList();

        // Union merge so neither local nor cloud saves are lost on login
        final mergedIds = <String>{..._bookmarkedIds, ...cloudIds};
        final seenShlokaIds = <String>{};
        final mergedShlokas = <FavoriteShloka>[];
        for (final s in [..._favoriteShlokas, ...cloudShlokas]) {
          if (seenShlokaIds.add(s.id)) {
            mergedShlokas.add(s);
          }
        }

        final bool localChanged = mergedIds.length != _bookmarkedIds.length ||
            mergedShlokas.length != _favoriteShlokas.length;

        _bookmarkedIds = mergedIds;
        _favoriteShlokas = mergedShlokas;
        if (localChanged) {
          _save();
          _saveShlokas();
        }
      }

      // Push merged backup to Firestore so cloud reflects current state
      await docRef.set(_buildPayload(), SetOptions(merge: true));
      _lastSyncedAt = DateTime.now();
    } catch (e) {
      debugPrint('⚠️ Cloud sync on sign-in failed: $e');
      _syncError = 'ಸಿಂಕ್ ವಿಫಲವಾಗಿದೆ: $e';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<bool> backupNow({bool silent = false}) async {
    if (_uid == null || Firebase.apps.isEmpty) return false;
    if (!silent) {
      _isSyncing = true;
      _syncError = null;
      notifyListeners();
    }

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .set(_buildPayload(), SetOptions(merge: true));
      _lastSyncedAt = DateTime.now();
      _syncError = null;
      return true;
    } catch (e) {
      debugPrint('⚠️ Cloud backup failed: $e');
      _syncError = 'ಬ್ಯಾಕಪ್ ವಿಫಲವಾಗಿದೆ: $e';
      return false;
    } finally {
      if (!silent) {
        _isSyncing = false;
      }
      notifyListeners();
    }
  }

  Future<bool> restoreFromCloud({bool replaceLocal = false}) async {
    if (_uid == null || Firebase.apps.isEmpty) return false;
    _isSyncing = true;
    _syncError = null;
    notifyListeners();

    try {
      final snap =
          await FirebaseFirestore.instance.collection('users').doc(_uid).get();
      if (!snap.exists || snap.data() == null) {
        _syncError = 'ಕ್ಲೌಡ್‌ನಲ್ಲಿ ಯಾವುದೇ ಬ್ಯಾಕಪ್ ಕಂಡುಬಂದಿಲ್ಲ';
        return false;
      }
      final data = snap.data()!;
      final cloudIds = (data['bookmarkedIds'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toSet();
      final cloudShlokas = (data['favoriteShlokas'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((e) => FavoriteShloka.fromJson(Map<String, dynamic>.from(e)))
          .where((s) => s.id.isNotEmpty && s.moolaText.isNotEmpty)
          .toList();

      if (replaceLocal) {
        _bookmarkedIds = cloudIds;
        _favoriteShlokas = cloudShlokas;
      } else {
        _bookmarkedIds = <String>{..._bookmarkedIds, ...cloudIds};
        final seen = <String>{};
        final merged = <FavoriteShloka>[];
        for (final s in [...cloudShlokas, ..._favoriteShlokas]) {
          if (seen.add(s.id)) merged.add(s);
        }
        _favoriteShlokas = merged;
      }

      if (data['settings'] is Map) {
        final st = Map<String, dynamic>.from(data['settings'] as Map);
        if (st['isDarkMode'] is bool) {
          _isDarkMode = st['isDarkMode'] as bool;
          _prefs?.setBool(_kDarkMode, _isDarkMode);
        }
        if (st['fontSize'] is num) {
          _fontSize = (st['fontSize'] as num).toDouble().clamp(14.0, 36.0);
          _prefs?.setDouble(_kFontSize, _fontSize);
        }
        if (st['themeColorIndex'] is int) {
          _themeColorIndex = st['themeColorIndex'] as int;
          _prefs?.setInt(_kThemeColorIndex, _themeColorIndex);
        }
        if (st['isSwahakaraMode'] is bool) {
          _isSwahakaraMode = st['isSwahakaraMode'] as bool;
          _prefs?.setBool(_kSwahakaraMode, _isSwahakaraMode);
        }
        if (st['isShlokaOnlyMode'] is bool) {
          _isShlokaOnlyMode = st['isShlokaOnlyMode'] as bool;
          _prefs?.setBool(_kShlokaOnlyMode, _isShlokaOnlyMode);
        }
        if (st['granthaBgId'] is String &&
            (st['granthaBgId'] as String).isNotEmpty) {
          _granthaBgId = st['granthaBgId'] as String;
          _prefs?.setString(_kGranthaBgId, _granthaBgId);
        }
        if (st['granthaZoom'] is num) {
          _granthaZoom =
              (st['granthaZoom'] as num).toDouble().clamp(0.75, 2.0);
          _prefs?.setDouble(_kGranthaZoom, _granthaZoom);
        }
        if (st['hideShabdartha'] is bool) {
          _hideShabdartha = st['hideShabdartha'] as bool;
          _prefs?.setBool(_kHideShabdartha, _hideShabdartha);
        }
        if (st['autoScrollSpeed'] is num) {
          _autoScrollSpeed =
              (st['autoScrollSpeed'] as num).toDouble().clamp(10.0, 160.0);
          _prefs?.setDouble(_kAutoScrollSpeed, _autoScrollSpeed);
        }
      }

      _save();
      _saveShlokas();
      _lastSyncedAt = DateTime.now();
      return true;
    } catch (e) {
      debugPrint('⚠️ Cloud restore failed: $e');
      _syncError = 'ಮರಳಿ ಪಡೆಯಲು ವಿಫಲವಾಗಿದೆ: $e';
      return false;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Map<String, dynamic> _buildPayload() => {
        if (_uid != null) 'uid': _uid,
        if (_userEmail != null) 'email': _userEmail,
        if (_userName != null && _userName!.isNotEmpty) 'displayName': _userName,
        'bookmarkedIds': _bookmarkedIds.toList(),
        'favoriteShlokas': _favoriteShlokas.map((s) => s.toJson()).toList(),
        'bookmarkCount': _bookmarkedIds.length,
        'shlokaFavoriteCount': _favoriteShlokas.length,
        'settings': {
          'isDarkMode': _isDarkMode,
          'fontSize': _fontSize,
          'themeColorIndex': _themeColorIndex,
          'isSwahakaraMode': _isSwahakaraMode,
          'isShlokaOnlyMode': _isShlokaOnlyMode,
          'granthaBgId': _granthaBgId,
          'granthaZoom': _granthaZoom,
          'hideShabdartha': _hideShabdartha,
          'autoScrollSpeed': _autoScrollSpeed,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      };

  void _scheduleBackup() {
    if (_uid == null || Firebase.apps.isEmpty) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 900), () {
      backupNow(silent: true);
    });
  }

  void toggle(String stotraId) {
    if (_bookmarkedIds.contains(stotraId)) {
      _bookmarkedIds.remove(stotraId);
    } else {
      _bookmarkedIds.add(stotraId);
    }
    _save();
    _scheduleBackup();
    notifyListeners();
  }

  bool isBookmarked(String stotraId) => _bookmarkedIds.contains(stotraId);

  bool isShlokaFavorite(String id) => _favoriteShlokas.any((s) => s.id == id);

  void toggleShlokaFavorite(FavoriteShloka shloka) {
    final idx = _favoriteShlokas.indexWhere((s) => s.id == shloka.id);
    if (idx != -1) {
      _favoriteShlokas.removeAt(idx);
    } else {
      _favoriteShlokas.insert(0, shloka);
    }
    _saveShlokas();
    _scheduleBackup();
    notifyListeners();
  }

  void removeShlokaFavorite(String id) {
    _favoriteShlokas.removeWhere((s) => s.id == id);
    _saveShlokas();
    _scheduleBackup();
    notifyListeners();
  }

  set isDarkMode(bool value) {
    _isDarkMode = value;
    _prefs?.setBool(_kDarkMode, value);
    _scheduleBackup();
    notifyListeners();
  }

  set fontSize(double value) {
    _fontSize = value.clamp(14.0, 36.0);
    _prefs?.setDouble(_kFontSize, _fontSize);
    _scheduleBackup();
    notifyListeners();
  }

  set themeColorIndex(int value) {
    _themeColorIndex = value;
    _prefs?.setInt(_kThemeColorIndex, value);
    _scheduleBackup();
    notifyListeners();
  }

  set isSwahakaraMode(bool value) {
    _isSwahakaraMode = value;
    _prefs?.setBool(_kSwahakaraMode, value);
    _scheduleBackup();
    notifyListeners();
  }

  set isShlokaOnlyMode(bool value) {
    _isShlokaOnlyMode = value;
    _prefs?.setBool(_kShlokaOnlyMode, value);
    _scheduleBackup();
    notifyListeners();
  }

  set granthaBgId(String value) {
    _granthaBgId = value;
    _prefs?.setString(_kGranthaBgId, value);
    _scheduleBackup();
    notifyListeners();
  }

  set granthaZoom(double value) {
    _granthaZoom = value.clamp(0.75, 2.0);
    _prefs?.setDouble(_kGranthaZoom, _granthaZoom);
    _scheduleBackup();
    notifyListeners();
  }

  set hideShabdartha(bool value) {
    _hideShabdartha = value;
    _prefs?.setBool(_kHideShabdartha, value);
    _scheduleBackup();
    notifyListeners();
  }

  set autoScrollSpeed(double value) {
    _autoScrollSpeed = value.clamp(10.0, 160.0);
    _prefs?.setDouble(_kAutoScrollSpeed, _autoScrollSpeed);
    _scheduleBackup();
    notifyListeners();
  }

  void setReadingViewMode(ReadingViewMode mode) {
    switch (mode) {
      case ReadingViewMode.full:
        _isShlokaOnlyMode = false;
        _hideShabdartha = false;
        break;
      case ReadingViewMode.bhavarthaVyakhyana:
        _isShlokaOnlyMode = false;
        _hideShabdartha = true;
        break;
      case ReadingViewMode.moolaOnly:
        _isShlokaOnlyMode = true;
        break;
    }
    _prefs?.setBool(_kShlokaOnlyMode, _isShlokaOnlyMode);
    _prefs?.setBool(_kHideShabdartha, _hideShabdartha);
    _scheduleBackup();
    notifyListeners();
  }

  void clearAll() {
    _bookmarkedIds.clear();
    _favoriteShlokas.clear();
    _save();
    _saveShlokas();
    _scheduleBackup();
    notifyListeners();
  }

  void _save() {
    _prefs?.setString(_kBookmarks, json.encode(_bookmarkedIds.toList()));
  }

  void _saveShlokas() {
    _prefs?.setString(
      _kFavoriteShlokas,
      json.encode(_favoriteShlokas.map((s) => s.toJson()).toList()),
    );
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
