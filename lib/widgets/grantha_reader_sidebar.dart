import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/scripture.dart';
import '../theme/grantha_themes.dart';

/// Collapsible side menu for selecting any Grantha and switching its Adhyayas
/// directly while reading.
class GranthaReaderSidebar extends StatefulWidget {
  final List<ScriptureBook> books;
  final ScriptureBook activeBook;
  final int activeChapterIndex;
  final GranthaReadingTheme theme;
  final VoidCallback onCollapse;
  final void Function(ScriptureBook book, int chapterIndex) onSelectChapter;

  const GranthaReaderSidebar({
    super.key,
    required this.books,
    required this.activeBook,
    required this.activeChapterIndex,
    required this.theme,
    required this.onCollapse,
    required this.onSelectChapter,
  });

  @override
  State<GranthaReaderSidebar> createState() => _GranthaReaderSidebarState();
}

class _GranthaReaderSidebarState extends State<GranthaReaderSidebar> {
  final TextEditingController _searchController = TextEditingController();
  late ScriptureBook _browsingBook;
  bool _showBookList = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _browsingBook = widget.activeBook;
  }

  @override
  void didUpdateWidget(covariant GranthaReaderSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeBook.id != widget.activeBook.id) {
      _browsingBook = widget.activeBook;
      _showBookList = false;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final q = _query.trim().toLowerCase();

    return Material(
      color: t.sidebarBg,
      child: SafeArea(
        right: false,
        child: Container(
          decoration: BoxDecoration(
            border: Border(right: BorderSide(color: t.divider, width: 1)),
          ),
          child: Column(
            children: [
              // Sidebar Header
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 6, 8),
                child: Row(
                  children: [
                    Icon(Icons.auto_stories_rounded, size: 19, color: t.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'ಗ್ರಂಥ ಮತ್ತು ಅಧ್ಯಾಯ',
                        style: GoogleFonts.notoSansKannada(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: t.text,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.chevron_left_rounded, color: t.mutedText),
                      tooltip: 'ಮೆನು ಮುಚ್ಚಿ',
                      visualDensity: VisualDensity.compact,
                      onPressed: widget.onCollapse,
                    ),
                  ],
                ),
              ),

              // Mode Switcher Pills: Adhyayas vs Granthas
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: _ModeTabButton(
                        label: 'ಅಧ್ಯಾಯಗಳು (${_browsingBook.chapters.length})',
                        selected: !_showBookList,
                        theme: t,
                        onTap: () => setState(() {
                          _showBookList = false;
                          _searchController.clear();
                          _query = '';
                        }),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _ModeTabButton(
                        label: 'ಗ್ರಂಥಗಳು (${widget.books.length})',
                        selected: _showBookList,
                        theme: t,
                        onTap: () => setState(() {
                          _showBookList = true;
                          _searchController.clear();
                          _query = '';
                        }),
                      ),
                    ),
                  ],
                ),
              ),

              // Search filter inside sidebar
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _query = val),
                  style: GoogleFonts.notoSansKannada(
                    fontSize: 13,
                    color: t.text,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: t.surface,
                    hintText: _showBookList
                        ? 'ಗ್ರಂಥ ಹುಡುಕಿ...'
                        : 'ಅಧ್ಯಾಯ ಹುಡುಕಿ...',
                    hintStyle: GoogleFonts.notoSansKannada(
                      fontSize: 12.5,
                      color: t.mutedText,
                    ),
                    prefixIcon:
                        Icon(Icons.search_rounded, size: 17, color: t.mutedText),
                    suffixIcon: q.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.close, size: 16, color: t.mutedText),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: t.divider),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: t.divider),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: t.accent, width: 1.2),
                    ),
                  ),
                ),
              ),

              // Selected Grantha Quick Switcher Banner when in Adhyaya view
              if (!_showBookList)
                InkWell(
                  onTap: () => setState(() {
                    _showBookList = true;
                    _searchController.clear();
                    _query = '';
                  }),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(10, 2, 10, 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: t.accent.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: t.accent.withOpacity(0.32)),
                    ),
                    child: Row(
                      children: [
                        Text(_browsingBook.icon,
                            style: const TextStyle(fontSize: 16)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _browsingBook.title,
                                style: GoogleFonts.notoSansKannada(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: t.accent,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'ಗ್ರಂಥ ಬದಲಾಯಿಸಲು ಇಲ್ಲಿ ಒತ್ತಿ',
                                style: GoogleFonts.notoSansKannada(
                                  fontSize: 10.5,
                                  color: t.mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.swap_horiz_rounded,
                            size: 18, color: t.accent),
                      ],
                    ),
                  ),
                ),

              Divider(height: 1, color: t.divider),

              // Scrollable List: either All Granthas or Adhyayas of _browsingBook
              Expanded(
                child: _showBookList ? _buildBooksList(q, t) : _buildChaptersList(q, t),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBooksList(String q, GranthaReadingTheme t) {
    final filtered = widget.books.where((b) {
      if (q.isEmpty) return true;
      return b.title.toLowerCase().contains(q) ||
          b.titleEn.toLowerCase().contains(q);
    }).toList();

    if (filtered.isEmpty) {
      return Center(
        child: Text(
          'ಯಾವುದೇ ಗ್ರಂಥ ಕಂಡುಬಂದಿಲ್ಲ',
          style: GoogleFonts.notoSansKannada(fontSize: 13, color: t.mutedText),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: filtered.length,
      separatorBuilder: (_, __) =>
          Divider(height: 1, indent: 12, endIndent: 12, color: t.divider),
      itemBuilder: (context, idx) {
        final book = filtered[idx];
        final isActiveReading = book.id == widget.activeBook.id;
        final isSelectedBrowsing = book.id == _browsingBook.id;
        return InkWell(
          onTap: () {
            if (book.chapters.length <= 1 && book.chapters.isNotEmpty) {
              setState(() {
                _browsingBook = book;
                _showBookList = false;
                _searchController.clear();
                _query = '';
              });
              widget.onSelectChapter(book, 0);
            } else {
              setState(() {
                _browsingBook = book;
                _showBookList = false;
                _searchController.clear();
                _query = '';
              });
            }
          },
          child: Container(
            color: isActiveReading
                ? t.accent.withOpacity(0.11)
                : (isSelectedBrowsing ? t.surface.withOpacity(0.55) : null),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(book.icon, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        style: GoogleFonts.notoSansKannada(
                          fontSize: 13,
                          fontWeight: isActiveReading
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: isActiveReading ? t.accent : t.text,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${book.chapters.length} ಅಧ್ಯಾಯಗಳು',
                        style: GoogleFonts.notoSansKannada(
                          fontSize: 11,
                          color: t.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: isActiveReading ? t.accent : t.mutedText,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildChaptersList(String q, GranthaReadingTheme t) {
    final indexed = <MapEntry<int, ScriptureChapter>>[];
    for (int i = 0; i < _browsingBook.chapters.length; i++) {
      final ch = _browsingBook.chapters[i];
      if (q.isEmpty ||
          ch.title.toLowerCase().contains(q) ||
          '${i + 1}'.contains(q)) {
        indexed.add(MapEntry(i, ch));
      }
    }

    if (indexed.isEmpty) {
      return Center(
        child: Text(
          'ಯಾವುದೇ ಅಧ್ಯಾಯ ಕಂಡುಬಂದಿಲ್ಲ',
          style: GoogleFonts.notoSansKannada(fontSize: 13, color: t.mutedText),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: indexed.length,
      separatorBuilder: (_, __) =>
          Divider(height: 1, indent: 12, endIndent: 12, color: t.divider),
      itemBuilder: (context, listIdx) {
        final entry = indexed[listIdx];
        final chapterIdx = entry.key;
        final chapter = entry.value;
        final isActive = _browsingBook.id == widget.activeBook.id &&
            chapterIdx == widget.activeChapterIndex;

        return InkWell(
          onTap: () => widget.onSelectChapter(_browsingBook, chapterIdx),
          child: Container(
            color: isActive ? t.accent.withOpacity(0.12) : null,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  margin: const EdgeInsets.only(top: 1),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isActive
                        ? t.accent
                        : t.surface,
                  ),
                  child: Text(
                    '${chapterIdx + 1}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isActive ? Colors.white : t.mutedText,
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    chapter.title,
                    style: GoogleFonts.notoSansKannada(
                      fontSize: 13,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                      color: isActive ? t.accent : t.text,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  final String label;
  final bool selected;
  final GranthaReadingTheme theme;
  final VoidCallback onTap;

  const _ModeTabButton({
    required this.label,
    required this.selected,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? theme.accent : theme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? theme.accent : theme.divider,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: GoogleFonts.notoSansKannada(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : theme.text,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
