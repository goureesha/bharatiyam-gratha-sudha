import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  SharedPreferences? _prefs;
  Set<String> _bookmarkedIds = {};
  List<FavoriteShloka> _favoriteShlokas = [];
  bool _isDarkMode = false;
  double _fontSize = 20.0;
  int _themeColorIndex = 0;
  bool _isSwahakaraMode = false;
  bool _isShlokaOnlyMode = false;

  Set<String> get bookmarkedIds => _bookmarkedIds;
  List<FavoriteShloka> get favoriteShlokas => List.unmodifiable(_favoriteShlokas);
  bool get isDarkMode => _isDarkMode;
  double get fontSize => _fontSize;
  int get themeColorIndex => _themeColorIndex;
  bool get isSwahakaraMode => _isSwahakaraMode;
  bool get isShlokaOnlyMode => _isShlokaOnlyMode;
  int get count => _bookmarkedIds.length + _favoriteShlokas.length;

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
    notifyListeners();
  }

  void toggle(String stotraId) {
    if (_bookmarkedIds.contains(stotraId)) {
      _bookmarkedIds.remove(stotraId);
    } else {
      _bookmarkedIds.add(stotraId);
    }
    _save();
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
    notifyListeners();
  }

  void removeShlokaFavorite(String id) {
    _favoriteShlokas.removeWhere((s) => s.id == id);
    _saveShlokas();
    notifyListeners();
  }

  set isDarkMode(bool value) {
    _isDarkMode = value;
    _prefs?.setBool(_kDarkMode, value);
    notifyListeners();
  }

  set fontSize(double value) {
    _fontSize = value.clamp(14.0, 36.0);
    _prefs?.setDouble(_kFontSize, _fontSize);
    notifyListeners();
  }

  set themeColorIndex(int value) {
    _themeColorIndex = value;
    _prefs?.setInt(_kThemeColorIndex, value);
    notifyListeners();
  }

  set isSwahakaraMode(bool value) {
    _isSwahakaraMode = value;
    _prefs?.setBool(_kSwahakaraMode, value);
    notifyListeners();
  }

  set isShlokaOnlyMode(bool value) {
    _isShlokaOnlyMode = value;
    _prefs?.setBool(_kShlokaOnlyMode, value);
    notifyListeners();
  }

  void clearAll() {
    _bookmarkedIds.clear();
    _favoriteShlokas.clear();
    _save();
    _saveShlokas();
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
}
