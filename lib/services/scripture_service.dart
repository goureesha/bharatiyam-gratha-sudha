import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/scripture.dart';

class ScriptureService extends ChangeNotifier {
  /// Grantha books kept hidden from public (non-admin) users.
  static const Set<String> hiddenFromPublicBookIds = {
    'grantha_prashna_marga_part1',
    'grantha_prashna_marga_part2',
    'grantha_prashna_sangraha_part1',
    'grantha_prashna_sangraha_part2',
  };

  static bool isHiddenFromPublic(String bookId) =>
      hiddenFromPublicBookIds.contains(bookId);

  static bool isHiddenChapterId(String chapterId) =>
      hiddenFromPublicBookIds.any(
        (id) => chapterId == id || chapterId.startsWith('${id}_'),
      );

  List<ScriptureBook> _allBooks = [];
  bool _isLoaded = false;
  bool _isAdmin = false;

  List<ScriptureBook> get books => _isAdmin
      ? _allBooks
      : _allBooks.where((b) => !isHiddenFromPublic(b.id)).toList();

  bool get isLoaded => _isLoaded;
  bool get isAdminAccess => _isAdmin;

  void setAdminAccess(bool value) {
    if (_isAdmin == value) return;
    _isAdmin = value;
    notifyListeners();
  }

  Future<void> init() async {
    if (_isLoaded) return;

    // Load directly from Local Asset
    try {
      final jsonStr =
          await rootBundle.loadString('assets/data/scriptures_index.json');
      final List<dynamic> decoded = json.decode(jsonStr);
      _allBooks = decoded
          .map((item) => ScriptureBook.fromJson(Map<String, dynamic>.from(item)))
          .toList();
      _isLoaded = true;
      debugPrint(
          '📚 ScriptureService: Loaded ${_allBooks.length} scriptural books from local JSON');
      notifyListeners();
    } catch (e) {
      debugPrint('❌ ScriptureService: Error loading scriptures JSON: $e');
    }
  }

  Future<String> loadChapterContent(String chapterId) async {
    if (!_isAdmin && isHiddenChapterId(chapterId)) {
      return '';
    }
    try {
      return await rootBundle.loadString('assets/data/chapters/$chapterId.txt');
    } catch (e) {
      debugPrint(
          '❌ ScriptureService: Error loading chapter content ($chapterId): $e');
      return '';
    }
  }

  List<ScriptureBook> getByCategory(String category) {
    return books.where((b) => b.category == category).toList();
  }

  ScriptureBook? getBook(String id) {
    for (final book in books) {
      if (book.id == id) return book;
    }
    return null;
  }
}
