import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/scripture.dart';
import '../models/stotra.dart';
import '../services/bookmark_service.dart';
import '../services/scripture_service.dart';
import '../services/stotra_service.dart';
import '../theme/grantha_themes.dart';
import '../utils/grantha_content_parser.dart';
import '../widgets/auto_scroll_controls.dart';
import '../widgets/grantha_reader_sidebar.dart';

/// Converts a legacy StotraService book category (e.g. Kartika Purana, Uddhava Gita)
/// into a ScriptureBook so all Scriptures share the same printed-book reader experience.
ScriptureBook scriptureBookFromStotraCategory(
  StotraCategory cat, {
  String category = 'purana',
}) {
  return ScriptureBook(
    id: cat.id,
    title: cat.title,
    titleEn: cat.titleEn,
    category: category,
    icon: cat.icon,
    chapters: cat.stotras
        .map((s) => ScriptureChapter(
              id: s.id,
              title: s.title,
              content: s.content,
            ))
        .toList(),
  );
}

String _inferLegacyBookCategory(String categoryId) {
  if (categoryId == 'uddhava_gita') return 'gita';
  if (categoryId == 'guru_charitra' || categoryId == 'harikathamrutasara') {
    return 'grantha';
  }
  return 'purana';
}

/// Full-screen printed-book style reader for Puranas, Granthas, Gitas, Smritis,
/// and Upanishads.
class GranthaReaderScreen extends StatefulWidget {
  final ScriptureBook? initialBook;
  final int initialChapterIndex;
  final String? initialChapterId;
  final String? fallbackTitle;
  final String? fallbackCategoryTitle;

  const GranthaReaderScreen({
    super.key,
    required ScriptureBook book,
    this.initialChapterIndex = 0,
  })  : initialBook = book,
        initialChapterId = null,
        fallbackTitle = null,
        fallbackCategoryTitle = null;

  const GranthaReaderScreen.fromChapterId({
    super.key,
    required String chapterId,
    this.fallbackTitle,
    this.fallbackCategoryTitle,
  })  : initialBook = null,
        initialChapterIndex = 0,
        initialChapterId = chapterId;

  @override
  State<GranthaReaderScreen> createState() => _GranthaReaderScreenState();
}

class _GranthaReaderScreenState extends State<GranthaReaderScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late final ReaderAutoScrollDriver _autoScroll;

  ScriptureBook? _activeBook;
  int _activeChapterIndex = 0;
  List<GranthaBlock> _blocks = [];
  bool _isLoading = true;

  bool _isSidebarOpen = false;
  bool _showDisplayControls = false;
  bool _showAutoScrollBar = false;
  bool _isFullScreen = false;

  @override
  void initState() {
    super.initState();
    final initialSpeed = context.read<BookmarkService>().autoScrollSpeed;
    _autoScroll = ReaderAutoScrollDriver(
      scrollController: _scrollController,
      vsync: this,
      initialSpeed: initialSpeed,
    );
    _initAndLoadChapter();
  }

  @override
  void dispose() {
    if (_isFullScreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    _autoScroll.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initAndLoadChapter() async {
    final scriptureService = context.read<ScriptureService>();
    final stotraService = context.read<StotraService>();
    if (!scriptureService.isLoaded) {
      await scriptureService.init();
    }
    if (!stotraService.isLoaded) {
      await stotraService.init();
    }

    ScriptureBook? targetBook = widget.initialBook;
    int targetIndex = widget.initialChapterIndex;

    if (targetBook == null && widget.initialChapterId != null) {
      for (final b in scriptureService.books) {
        final idx =
            b.chapters.indexWhere((c) => c.id == widget.initialChapterId);
        if (idx != -1) {
          targetBook = b;
          targetIndex = idx;
          break;
        }
      }
      // Fallback check across legacy StotraService book categories (Kartika/Magha Purana, Uddhava Gita, etc.)
      if (targetBook == null) {
        for (final cat in stotraService.extrasCategories) {
          final idx =
              cat.stotras.indexWhere((s) => s.id == widget.initialChapterId);
          if (idx != -1) {
            targetBook = scriptureBookFromStotraCategory(
              cat,
              category: _inferLegacyBookCategory(cat.id),
            );
            targetIndex = idx;
            break;
          }
        }
      }
    }

    if (targetBook != null && targetBook.chapters.isNotEmpty) {
      final safeIdx = targetIndex.clamp(0, targetBook.chapters.length - 1);
      await _loadChapter(targetBook, safeIdx);
    } else if (widget.initialChapterId != null) {
      // Synthetic single-chapter fallback if book metadata is absent
      String raw =
          await scriptureService.loadChapterContent(widget.initialChapterId!);
      if (raw.trim().isEmpty) {
        raw = await stotraService.loadStotraContent(widget.initialChapterId!);
      }
      final syntheticChapter = ScriptureChapter(
        id: widget.initialChapterId!,
        title: widget.fallbackTitle ?? 'ಅಧ್ಯಾಯ',
        content: raw,
      );
      final syntheticBook = ScriptureBook(
        id: 'grantha_single',
        title: widget.fallbackCategoryTitle ?? 'ಗ್ರಂಥ',
        titleEn: '',
        category: 'grantha',
        icon: '📚',
        chapters: [syntheticChapter],
      );
      if (!mounted) return;
      setState(() {
        _activeBook = syntheticBook;
        _activeChapterIndex = 0;
        _blocks = GranthaContentParser.parse(
          raw,
          chapterId: widget.initialChapterId,
        );
        _isLoading = false;
      });
    } else {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadChapter(ScriptureBook book, int index) async {
    if (book.chapters.isEmpty) return;
    _autoScroll.pause();
    final safeIndex = index.clamp(0, book.chapters.length - 1);
    final chapter = book.chapters[safeIndex];

    setState(() {
      _activeBook = book;
      _activeChapterIndex = safeIndex;
      _isLoading = true;
    });

    String content = chapter.content;
    if (content.trim().isEmpty) {
      content =
          await context.read<ScriptureService>().loadChapterContent(chapter.id);
      if (content.trim().isEmpty && mounted) {
        content =
            await context.read<StotraService>().loadStotraContent(chapter.id);
      }
    }

    final parsed = GranthaContentParser.parse(
      content,
      chapterId: chapter.id,
    );
    if (!mounted) return;
    setState(() {
      _blocks = parsed;
      _isLoading = false;
    });

    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _toggleFullScreen() {
    final next = !_isFullScreen;
    setState(() {
      _isFullScreen = next;
      if (next) {
        _showDisplayControls = false;
      }
    });
    SystemChrome.setEnabledSystemUIMode(
      next ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
  }

  void _handleSelectChapterFromSidebar(
    ScriptureBook book,
    int chapterIndex,
    bool isWideScreen,
  ) {
    _loadChapter(book, chapterIndex);
    if (!isWideScreen) {
      setState(() => _isSidebarOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookmarks = context.watch<BookmarkService>();
    final scriptureService = context.watch<ScriptureService>();
    final stotraService = context.watch<StotraService>();
    final readingTheme = GranthaReadingTheme.byId(bookmarks.granthaBgId);

    final allScriptureBooks = <ScriptureBook>[
      ...scriptureService.books,
      for (final cat in stotraService.extrasCategories)
        if (cat.id == 'uddhava_gita' ||
            cat.id == 'kartika_purana' ||
            cat.id == 'magha_purana' ||
            cat.id == 'narayaneeyam' ||
            cat.id == 'devi_narayaneeyam' ||
            cat.id == 'guru_charitra' ||
            cat.id == 'harikathamrutasara')
          scriptureBookFromStotraCategory(
            cat,
            category: _inferLegacyBookCategory(cat.id),
          ),
    ];

    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isWideScreen = screenWidth >= 760;

    final activeBook = _activeBook;
    final ScriptureChapter? activeChapter =
        (activeBook != null && activeBook.chapters.isNotEmpty)
            ? activeBook.chapters[_activeChapterIndex]
            : null;

    final bool isBookmarked =
        activeChapter != null && bookmarks.isBookmarked(activeChapter.id);

    final sidebarWidget = activeBook != null
        ? GranthaReaderSidebar(
            books: allScriptureBooks.isNotEmpty ? allScriptureBooks : [activeBook],
            activeBook: activeBook,
            activeChapterIndex: _activeChapterIndex,
            theme: readingTheme,
            onCollapse: () => setState(() => _isSidebarOpen = false),
            onSelectChapter: (book, idx) =>
                _handleSelectChapterFromSidebar(book, idx, isWideScreen),
          )
        : const SizedBox.shrink();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: readingTheme.isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: readingTheme.background,
        body: Stack(
          children: [
            Column(
              children: [
                if (!_isFullScreen)
                  _buildTopBar(
                    context: context,
                    theme: readingTheme,
                    book: activeBook,
                    chapter: activeChapter,
                    bookmarks: bookmarks,
                    isBookmarked: isBookmarked,
                  ),

                if (!_isFullScreen &&
                    _blocks.any((b) =>
                        b.kind == GranthaBlockKind.shabdartha ||
                        b.kind == GranthaBlockKind.bhavartha ||
                        b.kind == GranthaBlockKind.vyakhyana))
                  _buildViewModeStrip(readingTheme, bookmarks),

                // Main Reading Shell (Inline collapsible sidebar on wide screens)
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isWideScreen && activeBook != null)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          width: _isSidebarOpen ? 300 : 0,
                          child: ClipRect(
                            child: OverflowBox(
                              alignment: Alignment.topLeft,
                              minWidth: 300,
                              maxWidth: 300,
                              child: sidebarWidget,
                            ),
                          ),
                        ),
                      Expanded(
                        child: _buildReaderBody(
                          theme: readingTheme,
                          bookmarks: bookmarks,
                          book: activeBook,
                          chapter: activeChapter,
                          isWideScreen: isWideScreen,
                        ),
                      ),
                    ],
                  ),
                ),

                if (_showAutoScrollBar && !_isFullScreen)
                  AutoScrollSpeedBar(
                    driver: _autoScroll,
                    onSpeedChanged: (v) => bookmarks.autoScrollSpeed = v,
                    onClose: () {
                      _autoScroll.pause();
                      setState(() => _showAutoScrollBar = false);
                    },
                    backgroundColor: readingTheme.surface,
                    textColor: readingTheme.text,
                    mutedTextColor: readingTheme.mutedText,
                    accentColor: readingTheme.accent,
                    dividerColor: readingTheme.divider,
                  ),

                if (_showDisplayControls && !_isFullScreen)
                  _buildDisplayControlsPanel(readingTheme, bookmarks),

                if (!_isFullScreen)
                  _buildBottomToolbar(
                    theme: readingTheme,
                    bookmarks: bookmarks,
                    book: activeBook,
                  ),
              ],
            ),

            // Slide-over collapsible sidebar drawer on narrow screens
            if (!isWideScreen && _isSidebarOpen && activeBook != null) ...[
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => setState(() => _isSidebarOpen = false),
                  child: Container(color: Colors.black.withOpacity(0.45)),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                top: 0,
                bottom: 0,
                left: 0,
                width: (screenWidth * 0.84).clamp(260.0, 330.0),
                child: Material(
                  elevation: 16,
                  color: readingTheme.sidebarBg,
                  child: sidebarWidget,
                ),
              ),
            ],

            // Subtle floating controls when in pure distraction-free fullscreen
            if (_isFullScreen)
              Positioned(
                right: 12,
                bottom: 14,
                child: _buildFullscreenFloatingPill(readingTheme, bookmarks),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar({
    required BuildContext context,
    required GranthaReadingTheme theme,
    required ScriptureBook? book,
    required ScriptureChapter? chapter,
    required BookmarkService bookmarks,
    required bool isBookmarked,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border(bottom: BorderSide(color: theme.divider, width: 1)),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 48,
          child: Row(
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back_rounded,
                    size: 20, color: theme.text),
                tooltip: 'ಹಿಂದೆ',
                visualDensity: VisualDensity.compact,
                onPressed: () => Navigator.of(context).pop(),
              ),
              IconButton(
                icon: Icon(
                  _isSidebarOpen
                      ? Icons.menu_open_rounded
                      : Icons.menu_book_rounded,
                  size: 21,
                  color: _isSidebarOpen ? theme.accent : theme.text,
                ),
                tooltip: 'ಗ್ರಂಥ / ಅಧ್ಯಾಯ ಮೆನು',
                visualDensity: VisualDensity.compact,
                onPressed: () =>
                    setState(() => _isSidebarOpen = !_isSidebarOpen),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _isSidebarOpen = !_isSidebarOpen),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book?.title ?? widget.fallbackCategoryTitle ?? 'ಗ್ರಂಥ',
                        style: GoogleFonts.notoSansKannada(
                          fontSize: 10.5,
                          color: theme.mutedText,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        chapter?.title ?? widget.fallbackTitle ?? '',
                        style: GoogleFonts.notoSansKannada(
                          fontSize: 13.5,
                          color: theme.text,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
              // 3-mode Reading View Picker (Full / Bhavartha+Vyakhyana / Moola Only)
              PopupMenuButton<ReadingViewMode>(
                initialValue: bookmarks.readingViewMode,
                tooltip: 'ಓದುವ ವಿಧಾನ (View Mode)',
                onSelected: (mode) => bookmarks.setReadingViewMode(mode),
                itemBuilder: (_) => [
                  for (final m in ReadingViewMode.values)
                    PopupMenuItem<ReadingViewMode>(
                      value: m,
                      child: Row(
                        children: [
                          Icon(
                            bookmarks.readingViewMode == m
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            size: 18,
                            color: bookmarks.readingViewMode == m
                                ? theme.accent
                                : theme.mutedText,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              readingViewModeLabel(m),
                              style: GoogleFonts.notoSansKannada(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                icon: Icon(
                  bookmarks.readingViewMode == ReadingViewMode.full
                      ? Icons.subject_rounded
                      : (bookmarks.readingViewMode ==
                              ReadingViewMode.bhavarthaVyakhyana
                          ? Icons.article_outlined
                          : Icons.short_text_rounded),
                  size: 20,
                  color: bookmarks.readingViewMode == ReadingViewMode.full
                      ? theme.mutedText
                      : theme.accent,
                ),
              ),
              // Chapter bookmark toggle
              if (chapter != null)
                IconButton(
                  icon: Icon(
                    isBookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_outline_rounded,
                    size: 20,
                    color: isBookmarked ? theme.accent : theme.mutedText,
                  ),
                  tooltip: 'ಅಧ್ಯಾಯ ಉಳಿಸಿ',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => bookmarks.toggle(chapter.id),
                ),
              // Fullscreen toggle
              IconButton(
                icon: Icon(
                  Icons.fullscreen_rounded,
                  size: 21,
                  color: theme.text,
                ),
                tooltip: 'ಪೂರ್ಣ ಪರದೆ ಓದು',
                visualDensity: VisualDensity.compact,
                onPressed: _toggleFullScreen,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomToolbar({
    required GranthaReadingTheme theme,
    required BookmarkService bookmarks,
    required ScriptureBook? book,
  }) {
    final int totalChapters = book?.chapters.length ?? 0;
    final bool hasPrev = _activeChapterIndex > 0;
    final bool hasNext =
        book != null && _activeChapterIndex < totalChapters - 1;
    final int zoomPercent = (bookmarks.granthaZoom * 100).round();

    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border(top: BorderSide(color: theme.divider, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 46,
          child: Row(
            children: [
              // Prev chapter button
              IconButton(
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: hasPrev ? theme.text : theme.mutedText.withOpacity(0.35),
                ),
                tooltip: 'ಹಿಂದಿನ ಅಧ್ಯಾಯ',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 40),
                onPressed: hasPrev && book != null
                    ? () => _loadChapter(book, _activeChapterIndex - 1)
                    : null,
              ),

              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (totalChapters > 0)
                          InkWell(
                            onTap: () => setState(() => _isSidebarOpen = true),
                            borderRadius: BorderRadius.circular(6),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 4),
                              child: Text(
                                '${_activeChapterIndex + 1}/$totalChapters',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: theme.mutedText,
                                ),
                              ),
                            ),
                          ),

                        // Zoom Out / Reset / Zoom In controls
                        IconButton(
                          icon: Icon(Icons.zoom_out_rounded,
                              size: 19, color: theme.text),
                          tooltip: 'ಜೂಮ್ ಕಡಿಮೆ (Zoom Out)',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 28, minHeight: 36),
                          onPressed: bookmarks.granthaZoom > 0.76
                              ? () => bookmarks.granthaZoom =
                                  bookmarks.granthaZoom - 0.1
                              : null,
                        ),
                        InkWell(
                          onTap: () => bookmarks.granthaZoom = 1.0,
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: theme.background,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: theme.divider),
                            ),
                            child: Text(
                              '$zoomPercent%',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: bookmarks.granthaZoom == 1.0
                                    ? theme.mutedText
                                    : theme.accent,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.zoom_in_rounded,
                              size: 19, color: theme.text),
                          tooltip: 'ಜೂಮ್ ಹೆಚ್ಚು (Zoom In)',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 28, minHeight: 36),
                          onPressed: bookmarks.granthaZoom < 1.99
                              ? () => bookmarks.granthaZoom =
                                  bookmarks.granthaZoom + 0.1
                              : null,
                        ),

                        const SizedBox(width: 4),

                        // Display settings (Background theme + Text Size + Zoom slider)
                        InkWell(
                          onTap: () => setState(() =>
                              _showDisplayControls = !_showDisplayControls),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              color: _showDisplayControls
                                  ? theme.accent
                                  : theme.background,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _showDisplayControls
                                    ? theme.accent
                                    : theme.divider,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.palette_outlined,
                                  size: 14,
                                  color: _showDisplayControls
                                      ? Colors.white
                                      : theme.accent,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  'ಅ ${bookmarks.fontSize.round()}',
                                  style: GoogleFonts.notoSansKannada(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: _showDisplayControls
                                        ? Colors.white
                                        : theme.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(width: 4),

                        // Auto-scroll toggle + speed strip trigger
                        AnimatedBuilder(
                          animation: _autoScroll,
                          builder: (context, _) {
                            final active =
                                _autoScroll.isPlaying || _showAutoScrollBar;
                            return InkWell(
                              onTap: () {
                                setState(() {
                                  if (!_showAutoScrollBar) {
                                    _showAutoScrollBar = true;
                                    _showDisplayControls = false;
                                    _autoScroll.play();
                                  } else {
                                    _autoScroll.togglePlayPause();
                                  }
                                });
                              },
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 5),
                                decoration: BoxDecoration(
                                  color: _autoScroll.isPlaying
                                      ? theme.accent
                                      : (active
                                          ? theme.accent.withOpacity(0.14)
                                          : theme.background),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color:
                                        active ? theme.accent : theme.divider,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _autoScroll.isPlaying
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      size: 15,
                                      color: _autoScroll.isPlaying
                                          ? Colors.white
                                          : theme.accent,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      'ಸ್ಕ್ರಾಲ್',
                                      style: GoogleFonts.notoSansKannada(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: _autoScroll.isPlaying
                                            ? Colors.white
                                            : theme.text,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Next chapter button
              IconButton(
                icon: Icon(
                  Icons.chevron_right_rounded,
                  color: hasNext ? theme.text : theme.mutedText.withOpacity(0.35),
                ),
                tooltip: 'ಮುಂದಿನ ಅಧ್ಯಾಯ',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 40),
                onPressed: hasNext && book != null
                    ? () => _loadChapter(book, _activeChapterIndex + 1)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDisplayControlsPanel(
    GranthaReadingTheme theme,
    BookmarkService bookmarks,
  ) {
    final int zoomPercent = (bookmarks.granthaZoom * 100).round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border(top: BorderSide(color: theme.divider, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Background selector row
          Row(
            children: [
              Text(
                'ಹಿನ್ನೆಲೆ ಬಣ್ಣ:',
                style: GoogleFonts.notoSansKannada(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: theme.mutedText,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: GranthaReadingTheme.presets.map((preset) {
                      final selected = preset.id == theme.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: InkWell(
                          onTap: () => bookmarks.granthaBgId = preset.id,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: preset.background,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color:
                                    selected ? theme.accent : preset.divider,
                                width: selected ? 2.0 : 1.0,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (selected) ...[
                                  Icon(Icons.check_circle_rounded,
                                      size: 13, color: preset.accent),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  preset.label,
                                  style: GoogleFonts.notoSansKannada(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: preset.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.close, size: 18, color: theme.mutedText),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => setState(() => _showDisplayControls = false),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Text Size control row
          Row(
            children: [
              SizedBox(
                width: 88,
                child: Text(
                  'ಅಕ್ಷರ ಗಾತ್ರ (${bookmarks.fontSize.round()})',
                  style: GoogleFonts.notoSansKannada(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: theme.text,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.text_decrease_rounded,
                    size: 18, color: theme.text),
                visualDensity: VisualDensity.compact,
                onPressed: () => bookmarks.fontSize = bookmarks.fontSize - 1,
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 2.5,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 7),
                    activeTrackColor: theme.accent,
                    thumbColor: theme.accent,
                    inactiveTrackColor: theme.divider,
                  ),
                  child: Slider(
                    min: 14,
                    max: 34,
                    divisions: 20,
                    value: bookmarks.fontSize.clamp(14.0, 34.0),
                    onChanged: (v) => bookmarks.fontSize = v,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.text_increase_rounded,
                    size: 18, color: theme.text),
                visualDensity: VisualDensity.compact,
                onPressed: () => bookmarks.fontSize = bookmarks.fontSize + 1,
              ),
            ],
          ),

          // Zoom In / Zoom Out control row
          Row(
            children: [
              SizedBox(
                width: 88,
                child: Text(
                  'ಜೂಮ್ ($zoomPercent%)',
                  style: GoogleFonts.notoSansKannada(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: theme.text,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.zoom_out_rounded, size: 19, color: theme.text),
                visualDensity: VisualDensity.compact,
                onPressed: () =>
                    bookmarks.granthaZoom = bookmarks.granthaZoom - 0.1,
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 2.5,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 7),
                    activeTrackColor: theme.accent,
                    thumbColor: theme.accent,
                    inactiveTrackColor: theme.divider,
                  ),
                  child: Slider(
                    min: 0.75,
                    max: 2.0,
                    divisions: 25,
                    value: bookmarks.granthaZoom.clamp(0.75, 2.0),
                    onChanged: (v) => bookmarks.granthaZoom = v,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.zoom_in_rounded, size: 19, color: theme.text),
                visualDensity: VisualDensity.compact,
                onPressed: () =>
                    bookmarks.granthaZoom = bookmarks.granthaZoom + 0.1,
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: () {
                  bookmarks.setReadingViewMode(
                    bookmarks.hideShabdartha
                        ? ReadingViewMode.full
                        : ReadingViewMode.bhavarthaVyakhyana,
                  );
                },
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: !bookmarks.hideShabdartha
                        ? theme.accent.withOpacity(0.14)
                        : theme.background,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: !bookmarks.hideShabdartha
                          ? theme.accent
                          : theme.divider,
                    ),
                  ),
                  child: Text(
                    'ಶಬ್ದಾರ್ಥ',
                    style: GoogleFonts.notoSansKannada(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: !bookmarks.hideShabdartha
                          ? theme.accent
                          : theme.mutedText,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildViewModeStrip(
    GranthaReadingTheme theme,
    BookmarkService bookmarks,
  ) {
    final activeMode = bookmarks.readingViewMode;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: theme.surface.withOpacity(0.85),
        border: Border(bottom: BorderSide(color: theme.divider, width: 1)),
      ),
      child: Row(
        children: [
          for (final mode in ReadingViewMode.values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.5),
                child: InkWell(
                  onTap: () => bookmarks.setReadingViewMode(mode),
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    decoration: BoxDecoration(
                      color: activeMode == mode
                          ? theme.accent
                          : theme.background,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: activeMode == mode ? theme.accent : theme.divider,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      readingViewModeLabel(mode, short: true),
                      style: GoogleFonts.notoSansKannada(
                        fontSize: 11,
                        fontWeight: activeMode == mode
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: activeMode == mode ? Colors.white : theme.text,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFullscreenFloatingPill(
    GranthaReadingTheme theme,
    BookmarkService bookmarks,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: theme.surface.withOpacity(0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.18),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(Icons.menu_book_rounded, size: 18, color: theme.text),
            tooltip: 'ಮೆನು',
            visualDensity: VisualDensity.compact,
            onPressed: () => setState(() => _isSidebarOpen = !_isSidebarOpen),
          ),
          AnimatedBuilder(
            animation: _autoScroll,
            builder: (context, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(
                    _autoScroll.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: 19,
                    color: _autoScroll.isPlaying ? theme.accent : theme.text,
                  ),
                  tooltip: 'ಸ್ಕ್ರಾಲ್',
                  visualDensity: VisualDensity.compact,
                  onPressed: _autoScroll.togglePlayPause,
                ),
                if (_autoScroll.isPlaying) ...[
                  IconButton(
                    icon: Icon(Icons.fast_rewind_rounded,
                        size: 17, color: theme.text),
                    tooltip: 'ಸ್ಕ್ರಾಲ್ ನಿಧಾನ',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      final next = (_autoScroll.speed - 8.0).clamp(
                        ReaderAutoScrollDriver.minSpeed,
                        ReaderAutoScrollDriver.maxSpeed,
                      );
                      _autoScroll.updateSpeed(next);
                      bookmarks.autoScrollSpeed = next;
                    },
                  ),
                  IconButton(
                    icon: Icon(Icons.fast_forward_rounded,
                        size: 17, color: theme.text),
                    tooltip: 'ಸ್ಕ್ರಾಲ್ ವೇಗ',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      final next = (_autoScroll.speed + 8.0).clamp(
                        ReaderAutoScrollDriver.minSpeed,
                        ReaderAutoScrollDriver.maxSpeed,
                      );
                      _autoScroll.updateSpeed(next);
                      bookmarks.autoScrollSpeed = next;
                    },
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.zoom_out_rounded, size: 18, color: theme.text),
            tooltip: 'Zoom Out',
            visualDensity: VisualDensity.compact,
            onPressed: () =>
                bookmarks.granthaZoom = bookmarks.granthaZoom - 0.1,
          ),
          IconButton(
            icon: Icon(Icons.zoom_in_rounded, size: 18, color: theme.text),
            tooltip: 'Zoom In',
            visualDensity: VisualDensity.compact,
            onPressed: () =>
                bookmarks.granthaZoom = bookmarks.granthaZoom + 0.1,
          ),
          IconButton(
            icon: Icon(Icons.fullscreen_exit_rounded,
                size: 19, color: theme.accent),
            tooltip: 'ಪೂರ್ಣ ಪರದೆ ಮುಚ್ಚಿ',
            visualDensity: VisualDensity.compact,
            onPressed: _toggleFullScreen,
          ),
        ],
      ),
    );
  }

  Widget _buildReaderBody({
    required GranthaReadingTheme theme,
    required BookmarkService bookmarks,
    required ScriptureBook? book,
    required ScriptureChapter? chapter,
    required bool isWideScreen,
  }) {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: theme.accent),
      );
    }

    if (_blocks.isEmpty) {
      return Center(
        child: Text(
          'ಪಠ್ಯ ಲಭ್ಯವಿಲ್ಲ',
          style: GoogleFonts.notoSansKannada(
            fontSize: 16,
            color: theme.mutedText,
          ),
        ),
      );
    }

    final double baseSize = bookmarks.fontSize * bookmarks.granthaZoom;
    final bool shlokaOnly = bookmarks.isShlokaOnlyMode;
    final bool hideShabdartha = bookmarks.hideShabdartha;
    final bool hasAnyMoola =
        _blocks.any((b) => b.kind == GranthaBlockKind.moola);

    final visibleBlocks = <GranthaBlock>[];
    for (final b in _blocks) {
      if (shlokaOnly && hasAnyMoola) {
        if (b.kind == GranthaBlockKind.shabdartha ||
            b.kind == GranthaBlockKind.bhavartha ||
            b.kind == GranthaBlockKind.vyakhyana ||
            b.kind == GranthaBlockKind.prose) {
          continue;
        }
      } else if (hideShabdartha && b.kind == GranthaBlockKind.shabdartha) {
        continue;
      }
      visibleBlocks.add(b);
    }

    // Minimal outer margin so text utilizes the entire screen end-to-end like printed books
    final double sideEdgePadding = isWideScreen ? 14.0 : 8.0;
    final int totalChapters = book?.chapters.length ?? 0;

    return Listener(
      onPointerDown: (_) => _autoScroll.setUserTouching(true),
      onPointerUp: (_) => _autoScroll.setUserTouching(false),
      onPointerCancel: (_) => _autoScroll.setUserTouching(false),
      child: SelectionArea(
        child: ListView.builder(
          controller: _scrollController,
          padding: EdgeInsets.fromLTRB(
            sideEdgePadding,
            14,
            sideEdgePadding,
            _isFullScreen ? 68 : 28,
          ),
          itemCount: visibleBlocks.length + 1,
          itemBuilder: (context, index) {
            if (index == visibleBlocks.length) {
              return _buildChapterFooterNav(
                theme: theme,
                book: book,
                totalChapters: totalChapters,
              );
            }

            final block = visibleBlocks[index];
            return _buildBlockWidget(
              block: block,
              blockIndex: index,
              theme: theme,
              baseSize: baseSize,
              bookmarks: bookmarks,
              chapter: chapter,
              book: book,
            );
          },
        ),
      ),
    );
  }

  Widget _buildBlockWidget({
    required GranthaBlock block,
    required int blockIndex,
    required GranthaReadingTheme theme,
    required double baseSize,
    required BookmarkService bookmarks,
    required ScriptureChapter? chapter,
    required ScriptureBook? book,
  }) {
    switch (block.kind) {
      case GranthaBlockKind.divider:
        return Divider(
          height: 20,
          thickness: 0.8,
          color: theme.divider,
        );

      case GranthaBlockKind.pageMarker:
        return Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: Row(
            children: [
              Expanded(child: Divider(color: theme.divider, height: 1)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  block.text,
                  style: GoogleFonts.notoSansKannada(
                    fontSize: (baseSize * 0.65).clamp(10.0, 18.0),
                    color: theme.mutedText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(child: Divider(color: theme.divider, height: 1)),
            ],
          ),
        );

      case GranthaBlockKind.heading:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.only(top: 12, bottom: 6),
          child: Text(
            block.text,
            textAlign: TextAlign.center,
            style: GoogleFonts.notoSansKannada(
              fontSize: baseSize * 1.12,
              fontWeight: FontWeight.w700,
              color: theme.accent,
              height: 1.5,
            ),
          ),
        );

      case GranthaBlockKind.moola:
        final favId =
            '${chapter?.id ?? widget.initialChapterId ?? 'grantha'}_m_${block.text.hashCode}';
        final isFav = bookmarks.isShlokaFavorite(favId);
        final bool showVerseTag = block.label.isNotEmpty &&
            block.label.startsWith('ಶ್ಲೋಕ');

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 12, bottom: 10),
          decoration: BoxDecoration(
            color: theme.accent.withOpacity(theme.isDark ? 0.11 : 0.065),
            border: Border(
              top: BorderSide(
                  color: theme.accent.withOpacity(theme.isDark ? 0.28 : 0.22),
                  width: 0.8),
              bottom: BorderSide(
                  color: theme.accent.withOpacity(theme.isDark ? 0.28 : 0.22),
                  width: 0.8),
            ),
          ),
          child: Stack(
            children: [
              Container(
                width: double.infinity,
                // Symmetrical side padding leaves centered shloka/sutra visually dead-center
                padding: const EdgeInsets.fromLTRB(32, 12, 32, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (showVerseTag)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(
                          color: theme.accent.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          block.label,
                          style: GoogleFonts.notoSansKannada(
                            fontSize: (baseSize * 0.68).clamp(11.0, 18.0),
                            fontWeight: FontWeight.w700,
                            color: theme.accent,
                          ),
                        ),
                      ),
                    Center(
                      child: Text(
                        block.text,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.notoSansKannada(
                          fontSize: baseSize * 1.08,
                          fontWeight: FontWeight.w700,
                          color: theme.moolaInk,
                          height: 1.75,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 4,
                right: 2,
                child: IconButton(
                  icon: Icon(
                    isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: 18,
                    color: isFav
                        ? Colors.redAccent
                        : theme.mutedText.withOpacity(0.55),
                  ),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  tooltip: isFav ? 'ಮೆಚ್ಚಿನದಿಂದ ತೆಗೆಯಿರಿ' : 'ಶ್ಲೋಕ ಉಳಿಸಿ',
                  onPressed: () {
                    bookmarks.toggleShlokaFavorite(
                      FavoriteShloka(
                        id: favId,
                        stotraId:
                            chapter?.id ?? widget.initialChapterId ?? '',
                        stotraTitle: chapter != null
                            ? '${book?.title ?? ''} - ${chapter.title}'
                            : (widget.fallbackTitle ?? ''),
                        categoryTitle:
                            book?.title ?? widget.fallbackCategoryTitle ?? '',
                        moolaText: block.text,
                        meaningText: block.attachedMeaning,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );

      case GranthaBlockKind.shabdartha:
        return _buildShabdarthaFullWidth(block, theme, baseSize);

      case GranthaBlockKind.bhavartha:
        return _buildFullWidthProseBlock(
          block: block,
          theme: theme,
          fontSize: baseSize,
          inlineRunInLabel: true,
        );

      case GranthaBlockKind.vyakhyana:
      case GranthaBlockKind.prose:
        return _buildFullWidthProseBlock(
          block: block,
          theme: theme,
          fontSize: baseSize * 0.96,
          inlineRunInLabel: block.label.length <= 14,
        );

      case GranthaBlockKind.table:
        return _buildTableBlock(block, theme, baseSize);

      case GranthaBlockKind.image:
        return _buildImageBlock(block, theme, baseSize);
    }
  }

  Widget _buildShabdarthaFullWidth(
    GranthaBlock block,
    GranthaReadingTheme theme,
    double baseSize,
  ) {
    final lines = block.text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    final double bodySize = baseSize * 0.90;

    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (block.label.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '${block.label}:',
                  style: GoogleFonts.notoSansKannada(
                    fontSize: bodySize,
                    fontWeight: FontWeight.w700,
                    color: theme.accent,
                  ),
                ),
              ),
            ...lines.map((line) {
              final cleanLine =
                  line.startsWith('•') ? line : '• $line';
              final sepIdx = cleanLine.indexOf(' — ') != -1
                  ? cleanLine.indexOf(' — ')
                  : cleanLine.indexOf(' - ');
              if (sepIdx > 2) {
                final wordPart = cleanLine.substring(0, sepIdx);
                final meaningPart = cleanLine.substring(sepIdx);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: SizedBox(
                    width: double.infinity,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: wordPart,
                            style: GoogleFonts.notoSansKannada(
                              fontSize: bodySize,
                              fontWeight: FontWeight.w700,
                              color: theme.moolaInk,
                              height: 1.55,
                            ),
                          ),
                          TextSpan(
                            text: meaningPart,
                            style: GoogleFonts.notoSansKannada(
                              fontSize: bodySize,
                              color: theme.text,
                              height: 1.55,
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.start,
                    ),
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    cleanLine,
                    textAlign: TextAlign.start,
                    style: GoogleFonts.notoSansKannada(
                      fontSize: bodySize,
                      color: theme.text,
                      height: 1.55,
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildFullWidthProseBlock({
    required GranthaBlock block,
    required GranthaReadingTheme theme,
    required double fontSize,
    required bool inlineRunInLabel,
  }) {
    final paragraphs = block.text
        .split('\n\n')
        .map((p) => p.replaceAll('\n', ' ').trim())
        .where((p) => p.isNotEmpty)
        .toList();

    if (paragraphs.isEmpty && block.label.isEmpty) {
      return const SizedBox.shrink();
    }

    final bool hasLabel = block.label.isNotEmpty;

    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasLabel && (!inlineRunInLabel || paragraphs.isEmpty))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${block.label}:',
                  textAlign: TextAlign.start,
                  style: GoogleFonts.notoSansKannada(
                    fontSize: fontSize * 0.96,
                    fontWeight: FontWeight.w700,
                    color: theme.accent,
                    height: 1.4,
                  ),
                ),
              ),
            for (int i = 0; i < paragraphs.length; i++)
              Padding(
                padding: EdgeInsets.only(bottom: i < paragraphs.length - 1 ? 8 : 0),
                child: (i == 0 && hasLabel && inlineRunInLabel)
                    ? Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '${block.label}: ',
                              style: GoogleFonts.notoSansKannada(
                                fontSize: fontSize,
                                fontWeight: FontWeight.w700,
                                color: theme.accent,
                                height: 1.76,
                              ),
                            ),
                            TextSpan(
                              text: paragraphs[i],
                              style: GoogleFonts.notoSansKannada(
                                fontSize: fontSize,
                                color: theme.text,
                                height: 1.76,
                              ),
                            ),
                          ],
                        ),
                        textAlign: TextAlign.justify,
                      )
                    : Text(
                        paragraphs[i],
                        textAlign: TextAlign.justify,
                        style: GoogleFonts.notoSansKannada(
                          fontSize: fontSize,
                          color: theme.text,
                          height: 1.76,
                        ),
                      ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTableBlock(
    GranthaBlock block,
    GranthaReadingTheme theme,
    double baseSize,
  ) {
    final rows = block.tableRows;
    if (rows.isEmpty) return const SizedBox.shrink();
    final int colCount =
        rows.fold<int>(0, (m, r) => r.length > m ? r.length : m);
    if (colCount == 0) return const SizedBox.shrink();

    final double cellFontSize = (baseSize * 0.84).clamp(11.0, 26.0);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          border: TableBorder.all(color: theme.divider, width: 1),
          children: rows.asMap().entries.map((entry) {
            final rowIdx = entry.key;
            final cells = List<String>.from(entry.value);
            while (cells.length < colCount) {
              cells.add('');
            }
            final bool isHeader = rowIdx == 0;
            return TableRow(
              decoration: BoxDecoration(
                color: isHeader
                    ? theme.surface
                    : (rowIdx.isEven
                        ? theme.background
                        : theme.surface.withOpacity(0.45)),
              ),
              children: cells.map((cellText) {
                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10 * (baseSize / 20.0).clamp(0.8, 1.4),
                    vertical: 7 * (baseSize / 20.0).clamp(0.8, 1.4),
                  ),
                  child: Text(
                    cellText,
                    style: GoogleFonts.notoSansKannada(
                      fontSize: cellFontSize,
                      fontWeight: isHeader ? FontWeight.w700 : FontWeight.w500,
                      color: isHeader ? theme.moolaInk : theme.text,
                      height: 1.4,
                    ),
                  ),
                );
              }).toList(),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildImageBlock(
    GranthaBlock block,
    GranthaReadingTheme theme,
    double baseSize,
  ) {
    final String assetPath = block.imagePath;
    if (assetPath.isEmpty) {
      if (block.imageCaption.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: theme.surface.withOpacity(0.6),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: theme.divider),
          ),
          child: Text(
            '🖼️ ${block.imageCaption}',
            textAlign: TextAlign.center,
            style: GoogleFonts.notoSansKannada(
              fontSize: (baseSize * 0.85).clamp(11.0, 22.0),
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w600,
              color: theme.accent,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => _openImageLightbox(assetPath, block.imageCaption, theme),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                assetPath,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
          if (block.imageCaption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                block.imageCaption,
                textAlign: TextAlign.center,
                style: GoogleFonts.notoSansKannada(
                  fontSize: (baseSize * 0.78).clamp(11.0, 20.0),
                  fontStyle: FontStyle.italic,
                  color: theme.mutedText,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _openImageLightbox(
    String assetPath,
    String caption,
    GranthaReadingTheme theme,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: Image.asset(assetPath, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: SafeArea(
                child: CircleAvatar(
                  backgroundColor: Colors.black54,
                  child: IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ),
              ),
            ),
            if (caption.isNotEmpty)
              Positioned(
                left: 16,
                right: 16,
                bottom: 20,
                child: SafeArea(
                  child: Text(
                    caption,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.notoSansKannada(
                      fontSize: 13,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildChapterFooterNav({
    required GranthaReadingTheme theme,
    required ScriptureBook? book,
    required int totalChapters,
  }) {
    if (book == null || totalChapters <= 1) {
      return const SizedBox(height: 16);
    }
    final bool hasPrev = _activeChapterIndex > 0;
    final bool hasNext = _activeChapterIndex < totalChapters - 1;

    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Column(
        children: [
          Divider(color: theme.divider),
          const SizedBox(height: 10),
          Row(
            children: [
              if (hasPrev)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _loadChapter(book, _activeChapterIndex - 1),
                    icon: Icon(Icons.arrow_back_rounded,
                        size: 16, color: theme.accent),
                    label: Text(
                      'ಹಿಂದಿನ ಅಧ್ಯಾಯ',
                      style: GoogleFonts.notoSansKannada(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.text,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: theme.divider),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                )
              else
                const Spacer(),
              const SizedBox(width: 12),
              if (hasNext)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        _loadChapter(book, _activeChapterIndex + 1),
                    icon: Text(
                      'ಮುಂದಿನ ಅಧ್ಯಾಯ',
                      style: GoogleFonts.notoSansKannada(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    label: const Icon(Icons.arrow_forward_rounded,
                        size: 16, color: Colors.white),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.accent,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                )
              else
                const Spacer(),
            ],
          ),
        ],
      ),
    );
  }
}
