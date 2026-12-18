import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_theme.dart';
import '../models/book.dart';
import '../providers/book_store.dart';
import '../widgets/bookverse_widgets.dart';

/// Reads real chapter content from the FastAPI reading endpoints.
class ReadingScreen extends StatefulWidget {
  const ReadingScreen({
    required this.bookId,
    this.initialChapterNumber,
    super.key,
  });

  final String bookId;

  /// Opens a specific chapter when launched from bookmarks.
  final int? initialChapterNumber;

  @override
  State<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends State<ReadingScreen>
    with SingleTickerProviderStateMixin {
  static const Color paperColor = Color(0xFFF6F0E2);

  int _mode = 1;
  double _fontScale = 1.0;
  late final AnimationController _turnController;
  int _readerPageIndex = 0;
  bool _turningForward = true;
  bool get _quran => widget.bookId == 'BV054';
  Color get _background =>
      [Colors.white, paperColor, const Color(0xFF171A20)][_mode];
  Color get _foreground => _mode == 2 ? const Color(0xFFECECEC) : BvColors.ink;
  String _surahTitle(int i, String title) {
    if (!_quran) return title;
    final cleanTitle = title.trim();

    // Some legacy API rows contain Arabic text decoded with the wrong
    // character encoding (for example strings beginning with Ø or Ù).
    // Do not display corrupted text in the reader header.
    final looksMojibake = RegExp(r'[ÃØÙÂÐ]').hasMatch(cleanTitle);
    if (cleanTitle.isEmpty || looksMojibake) {
      return 'Surah ${i + 1}';
    }
    return 'Surah ${i + 1} — $cleanTitle';
  }

  String _arabicNumber(int n) =>
      n.toString().split('').map((d) => '٠١٢٣٤٥٦٧٨٩'[int.parse(d)]).join();

  /// Split text into readable physical-style pages.
  ///
  /// Quran verses remain intact. Page breaks are estimated from text length
  /// because the current API returns Surah/chapter text, not the official
  /// 604-page Madinah Mushaf page/ayah mapping.
  List<String> _makeReaderPages(String text) {
    final source = text.trim();
    if (source.isEmpty) return [''];

    final paragraphs = source
        .split(RegExp(r'\r?\n\s*\r?\n|\r?\n'))
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();

    // If the API returns one continuous paragraph, retain the complete text
    // and make safe word-boundary chunks rather than dropping content.
    final units = <String>[];
    for (final paragraph in paragraphs) {
      if (_quran && paragraph.length > 1100) {
        units.addAll(_splitAtWordBoundaries(paragraph, 850));
      } else {
        units.add(paragraph);
      }
    }

    final pages = <String>[];
    var buffer = StringBuffer();
    var length = 0;
    final targetCharacters = _quran ? 520 : 1450;

    for (final unit in units) {
      if (length > 0 && length + unit.length > targetCharacters) {
        pages.add(buffer.toString().trim());
        buffer = StringBuffer();
        length = 0;
      }
      if (length > 0) buffer.write(_quran ? '  ' : '\n\n');
      buffer.write(unit);
      length += unit.length;
    }

    if (buffer.isNotEmpty) pages.add(buffer.toString().trim());
    return pages.isEmpty ? [source] : pages;
  }

  List<String> _splitAtWordBoundaries(String text, int maxCharacters) {
    final words = text.split(RegExp(r'\s+'));
    final chunks = <String>[];
    var buffer = StringBuffer();
    var length = 0;

    for (final word in words) {
      if (length > 0 && length + word.length + 1 > maxCharacters) {
        chunks.add(buffer.toString());
        buffer = StringBuffer();
        length = 0;
      }
      if (length > 0) buffer.write(' ');
      buffer.write(word);
      length += word.length + 1;
    }
    if (buffer.isNotEmpty) chunks.add(buffer.toString());
    return chunks;
  }

  Widget _paperPage({
    required String text,
    required int number,
    required String chapterTitle,
    required bool isDark,
  }) {
    final arabic = _containsArabic(text);
    final pageBase = isDark
        ? const Color(0xFF202720)
        : (_mode == 0 ? Colors.white : const Color(0xFFFFFDF5));
    final ink = isDark ? const Color(0xFFF1E8D5) : const Color(0xFF172B24);
    final green = isDark ? const Color(0xFF8EAD83) : const Color(0xFF176342);
    final gold = isDark ? const Color(0xFFC8A96A) : const Color(0xFFB99A55);
    final isCompact = MediaQuery.sizeOf(context).width < 600;

    return Container(
      margin: const EdgeInsets.all(5),
      padding: EdgeInsets.all(isCompact ? 7 : 10),
      decoration: BoxDecoration(
        color: pageBase,
        border: Border.all(color: green, width: 2.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? .22 : .16),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isCompact ? 18 : 34,
          vertical: isCompact ? 17 : 24,
        ),
        decoration: BoxDecoration(
          color: pageBase,
          border: Border.all(color: gold, width: 1.1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: green.withValues(alpha: .65)),
                  bottom: BorderSide(color: gold, width: 1.4),
                ),
              ),
              child: Text(
                _surahTitle(pageIndex, chapterTitle),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: ink,
                  fontFamily: arabic ? null : headingFont,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Align(
                alignment: arabic ? Alignment.topCenter : Alignment.topLeft,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(top: 8, bottom: 8),
                  child: SelectableText(
                    text,
                    textDirection: arabic
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    textAlign: arabic ? TextAlign.justify : TextAlign.left,
                    textWidthBasis: TextWidthBasis.parent,
                    style: TextStyle(
                      color: ink,
                      fontFamily: arabic ? null : headingFont,
                      fontSize: (arabic ? 19.0 : 17.0) * _fontScale,
                      height: arabic ? 2.0 : 1.8,
                      letterSpacing: arabic ? 0 : .1,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 7),
            Container(
              padding: const EdgeInsets.only(top: 7),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: gold.withValues(alpha: .8)),
                ),
              ),
              child: Text(
                _quran ? _arabicNumber(number) : '$number',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: ink.withValues(alpha: .75),
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _mode = (prefs.getInt('reader_mode') ?? 1).clamp(0, 2);
      _fontScale = (prefs.getDouble('reader_scale') ?? 1.0)
          .clamp(0.8, 1.8)
          .toDouble();
    });
  }

  Future<void> _settings() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, update) {
            return AlertDialog(
              title: const Text('Reading settings'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: 8,
                    children: List.generate(
                      3,
                      (i) => ChoiceChip(
                        label: Text(['Light', 'Sepia', 'Dark'][i]),
                        selected: _mode == i,
                        onSelected: (_) {
                          setState(() => _mode = i);
                          update(() {});
                        },
                      ),
                    ),
                  ),
                  Text('Text size: ${(_fontScale * 100).round()}%'),
                  Slider(
                    value: _fontScale,
                    min: 0.8,
                    max: 1.8,
                    divisions: 10,
                    onChanged: (value) {
                      setState(() => _fontScale = value);
                      update(() {});
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Done'),
                ),
              ],
            );
          },
        );
      },
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('reader_mode', _mode);
    await prefs.setDouble('reader_scale', _fontScale);
  }

  Future<void> _chooseChapter() async {
    final selected = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_quran ? 'Select Surah' : 'Select chapter'),
        content: SizedBox(
          width: 420,
          height: 400,
          child: ListView.builder(
            itemCount: chapters.length,
            itemBuilder: (context, i) => ListTile(
              selected: i == pageIndex,
              title: Text(
                _surahTitle(
                  i,
                  chapters[i]['title']?.toString() ?? 'Chapter ${i + 1}',
                ),
              ),
              onTap: () => Navigator.pop(context, i),
            ),
          ),
        ),
      ),
    );
    if (mounted && selected != null) await _loadChapter(selected);
  }

  @override
  void dispose() {
    _turnController.dispose();
    super.dispose();
  }

  Book? book;
  List<Map<String, dynamic>> chapters = [];
  Map<String, dynamic>? currentChapter;

  int editionId = 0;
  int pageIndex = 0;

  bool isLoading = true;
  bool isChapterLoading = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _turnController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );
    _loadPreferences();

    book = context.read<BookStore>().findBook(widget.bookId);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadReader();
      }
    });
  }

  // ==========================================
  // LOAD READER
  // ==========================================

  Future<void> _loadReader() async {
    final current = book;

    if (current == null) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        error = 'Book not found.';
      });
      return;
    }

    try {
      final store = context.read<BookStore>();

      final editions = await store.getBookEditions(current.id);

      if (!mounted) return;

      final readableEditions = editions
          .where((edition) => edition['is_readable'] == true)
          .toList();

      if (readableEditions.isEmpty) {
        throw Exception('No readable edition is available for this book.');
      }

      final selectedEdition = readableEditions.first;
      final rawEditionId = selectedEdition['id'];

      final loadedEditionId = rawEditionId is num
          ? rawEditionId.toInt()
          : int.tryParse(rawEditionId.toString());

      if (loadedEditionId == null) {
        throw const FormatException('Invalid edition ID.');
      }

      // Fetch chapters from FastAPI.
      final loadedChapters = await store.getChapters(loadedEditionId);

      if (!mounted) return;

      if (loadedChapters.isEmpty) {
        throw Exception('No chapters available.');
      }

      // Bookmarked chapter takes priority over saved progress.
      int startIndex;

      if (widget.initialChapterNumber != null) {
        final bookmarkedIndex = loadedChapters.indexWhere((chapter) {
          final number = int.tryParse(
            chapter['chapter_number']?.toString() ?? '',
          );

          return number == widget.initialChapterNumber;
        });

        startIndex = bookmarkedIndex >= 0 ? bookmarkedIndex : 0;
      } else {
        // Restore previously saved reading position.
        final savedProgress = store.progressFor(current);

        final savedIndex = savedProgress >= 1
            ? loadedChapters.length - 1
            : (savedProgress * loadedChapters.length).round() - 1;

        startIndex = savedIndex.clamp(0, loadedChapters.length - 1);
      }

      setState(() {
        editionId = loadedEditionId;
        chapters = loadedChapters;
        pageIndex = startIndex;
        isLoading = false;
        error = null;
      });

      store.recordOpened(current);
      store.recordReading(current);

      await _loadChapter(startIndex);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        error = e.toString();
      });
    }
  }

  // ==========================================
  // LOAD CHAPTER CONTENT
  // ==========================================

  Future<void> _loadChapter(int index) async {
    if (index < 0 || index >= chapters.length || isChapterLoading) {
      return;
    }

    final rawChapterNumber = chapters[index]['chapter_number'];

    final chapterNumber = rawChapterNumber is num
        ? rawChapterNumber.toInt()
        : int.tryParse(rawChapterNumber?.toString() ?? '');

    if (chapterNumber == null) {
      setState(() {
        error = 'Invalid chapter number.';
      });
      return;
    }

    setState(() {
      isChapterLoading = true;
      error = null;
    });

    try {
      final data = await context.read<BookStore>().getChapter(
        editionId: editionId,
        chapterNumber: chapterNumber,
      );

      if (!mounted) return;

      setState(() {
        currentChapter = data;
        pageIndex = index;
        _readerPageIndex = 0;
        isChapterLoading = false;
        error = null;
      });

      _readerPageIndex = 0;
      _turnController.reset();
      _saveProgress();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isChapterLoading = false;
        error = e.toString();
      });
    }
  }

  /// Turns one page spread with a perspective paper-fold animation.
  Future<void> _turnSpread({
    required bool forward,
    required int pagesPerSpread,
    required int spreadCount,
  }) async {
    if (_turnController.isAnimating || spreadCount <= 1) return;

    final currentSpread = (_readerPageIndex / pagesPerSpread).floor();
    final targetSpread = currentSpread + (forward ? 1 : -1);
    if (targetSpread < 0 || targetSpread >= spreadCount) return;

    setState(() => _turningForward = forward);
    await _turnController.forward(from: 0);

    if (!mounted) return;
    setState(() {
      _readerPageIndex = targetSpread * pagesPerSpread;
    });
    _turnController.reset();
    _saveProgress();
  }

  // ==========================================
  // SAVE READING PROGRESS
  // ==========================================

  void _saveProgress() {
    final current = book;

    if (current == null || chapters.isEmpty) return;

    context.read<BookStore>().saveProgress(
      current,
      (pageIndex + 1) / chapters.length,
    );
  }

  // ==========================================
  // NEXT CHAPTER
  // ==========================================

  Future<void> _next() async {
    if (pageIndex < chapters.length - 1) {
      await _loadChapter(pageIndex + 1);
    }
  }

  // ==========================================
  // PREVIOUS CHAPTER
  // ==========================================

  Future<void> _previous() async {
    if (pageIndex > 0) {
      await _loadChapter(pageIndex - 1);
    }
  }

  // ==========================================
  // FINISH READING
  // ==========================================

  void _finish() {
    final current = book;

    if (current == null) return;

    _saveProgress();

    showMessage(
      context,
      'You finished reading "${current.title}".',
      icon: Icons.emoji_events_rounded,
    );
  }

  // ==========================================
  // BUILD SCREEN
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final current = book;

    // Book not found.
    if (current == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Book not found')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'This book is no longer available in the catalogue.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    // Loading.
    if (isLoading) {
      return Scaffold(
        backgroundColor: _background,
        appBar: AppBar(title: Text(current.title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // Loading error.
    if (error != null && currentChapter == null) {
      return Scaffold(
        appBar: AppBar(title: Text(current.title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.menu_book_outlined, size: 55),
                const SizedBox(height: 16),
                const Text(
                  'Unable to load chapters',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(error!, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () {
                    setState(() {
                      isLoading = true;
                      error = null;
                      currentChapter = null;
                      chapters = [];
                      editionId = 0;
                      pageIndex = 0;
                      isChapterLoading = false;
                    });

                    _loadReader();
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try Again'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final progress = chapters.isEmpty ? 0.0 : (pageIndex + 1) / chapters.length;

    final isLast = chapters.isNotEmpty && pageIndex == chapters.length - 1;

    final chapterTitle = currentChapter?['title']?.toString() ?? '';

    final bodyText = currentChapter?['body_text']?.toString() ?? '';

    return Scaffold(
      backgroundColor: _background,

      // APP BAR
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: _foreground,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(current.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(
              current.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, color: _foreground),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _quran ? 'Surahs' : 'Chapters',
            icon: const Icon(Icons.list),
            onPressed: isChapterLoading || chapters.isEmpty
                ? null
                : _chooseChapter,
          ),
          IconButton(
            tooltip: 'Reading settings',
            icon: const Icon(Icons.settings),
            onPressed: _settings,
          ),
          Consumer<BookStore>(
            builder: (context, store, child) {
              final number = int.tryParse(
                currentChapter?['chapter_number']?.toString() ??
                    chapters[pageIndex]['chapter_number'].toString(),
              );
              final saved =
                  number != null && store.isBookmarked(current, number);
              return IconButton(
                tooltip: saved ? 'Remove bookmark' : 'Bookmark chapter',
                icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
                onPressed: number == null || isChapterLoading
                    ? null
                    : () {
                        store.toggleBookmark(
                          current,
                          chapterNumber: number,
                          chapterTitle: chapterTitle,
                        );
                      },
              );
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 4,
            color: BvColors.gold,
            backgroundColor: BvColors.border,
          ),
        ),
      ),

      // SINGLE-PAGE BOOK READER — one full, centred page on desktop and
      // mobile, with an animated page-turn transition.
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: isChapterLoading
                  ? const Center(child: CircularProgressIndicator())
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final pages = _makeReaderPages(bodyText);
                        // BookVerse uses a single readable page on every
                        // screen size. Desktop gets a wider centred page,
                        // never a two-page spread.
                        const pagesPerSpread = 1;
                        final spreadCount = (pages.length / pagesPerSpread)
                            .ceil();
                        final currentSpread =
                            (_readerPageIndex / pagesPerSpread).floor();
                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.menu_book_rounded,
                                    color: _foreground,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${_quran ? 'SURAH' : 'CHAPTER'} ${pageIndex + 1}  •  PAGE ${_readerPageIndex + 1} OF ${pages.length}',
                                      style: TextStyle(
                                        color: _foreground,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.1,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${(pages.isEmpty ? 0 : (_readerPageIndex + 1) / pages.length * 100).round()}%',
                                    style: TextStyle(
                                      color: _foreground,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 720,
                                  ),
                                  child: Builder(
                                    builder: (context) {
                                      Widget buildSpread(int spread) {
                                        final first = spread * pagesPerSpread;
                                        if (first >= pages.length) {
                                          return const SizedBox.shrink();
                                        }

                                        final spreadPages = <Widget>[
                                          Expanded(
                                            child: _paperPage(
                                              text: pages[first],
                                              number: first + 1,
                                              chapterTitle: chapterTitle,
                                              isDark: _mode == 2,
                                            ),
                                          ),
                                        ];

                                        return Center(
                                          child: AspectRatio(
                                            // A4-like portrait page. The page
                                            // width follows the available
                                            // height, including on desktop.
                                            aspectRatio: 0.707,
                                            child: Padding(
                                              padding: const EdgeInsets.all(7),
                                              child: DecoratedBox(
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  gradient: LinearGradient(
                                                    colors: _mode == 2
                                                        ? const [
                                                            Color(0xFF171A20),
                                                            Color(0xFF292D35),
                                                            Color(0xFF171A20),
                                                          ]
                                                        : const [
                                                            Color(0xFFE5D9C4),
                                                            Color(0xFFF7F0E3),
                                                            Color(0xFFE5D9C4),
                                                          ],
                                                  ),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Colors.black
                                                          .withValues(
                                                            alpha: .18,
                                                          ),
                                                      blurRadius: 24,
                                                      offset: const Offset(
                                                        0,
                                                        12,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                child: Row(
                                                  children: spreadPages,
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      }

                                      final safeSpreadCount = spreadCount < 1
                                          ? 1
                                          : spreadCount;
                                      final activeSpread = currentSpread.clamp(
                                        0,
                                        safeSpreadCount - 1,
                                      );
                                      final targetSpread =
                                          (_turningForward
                                                  ? activeSpread + 1
                                                  : activeSpread - 1)
                                              .clamp(0, safeSpreadCount - 1);

                                      return GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onHorizontalDragEnd: (details) {
                                          final velocity =
                                              details.primaryVelocity ?? 0;
                                          if (velocity < -180) {
                                            _turnSpread(
                                              forward: true,
                                              pagesPerSpread: pagesPerSpread,
                                              spreadCount: safeSpreadCount,
                                            );
                                          } else if (velocity > 180) {
                                            _turnSpread(
                                              forward: false,
                                              pagesPerSpread: pagesPerSpread,
                                              spreadCount: safeSpreadCount,
                                            );
                                          }
                                        },
                                        child: AnimatedBuilder(
                                          animation: _turnController,
                                          builder: (context, child) {
                                            final turning =
                                                _turnController.value > 0;
                                            final angle =
                                                (_turningForward ? -1 : 1) *
                                                (_turnController.value *
                                                    math.pi /
                                                    2);

                                            return Stack(
                                              fit: StackFit.expand,
                                              children: [
                                                if (turning)
                                                  buildSpread(targetSpread),
                                                Transform(
                                                  alignment: _turningForward
                                                      ? Alignment.centerRight
                                                      : Alignment.centerLeft,
                                                  transform: Matrix4.identity()
                                                    ..setEntry(3, 2, 0.0012)
                                                    ..rotateY(angle),
                                                  child: buildSpread(
                                                    activeSpread,
                                                  ),
                                                ),
                                                if (turning)
                                                  IgnorePointer(
                                                    child: DecoratedBox(
                                                      decoration: BoxDecoration(
                                                        gradient: LinearGradient(
                                                          begin: _turningForward
                                                              ? Alignment
                                                                    .centerRight
                                                              : Alignment
                                                                    .centerLeft,
                                                          end: _turningForward
                                                              ? Alignment
                                                                    .centerLeft
                                                              : Alignment
                                                                    .centerRight,
                                                          colors: [
                                                            Colors.black.withValues(
                                                              alpha:
                                                                  .22 *
                                                                  _turnController
                                                                      .value,
                                                            ),
                                                            Colors.transparent,
                                                            Colors.white.withValues(
                                                              alpha:
                                                                  .12 *
                                                                  _turnController
                                                                      .value,
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            );
                                          },
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                            if (_quran)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                                child: ExpansionTile(
                                  tilePadding: EdgeInsets.zero,
                                  title: Text(
                                    'Quran source: Tanzil Project',
                                    style: TextStyle(color: _foreground),
                                  ),
                                  subtitle: const Text('https://tanzil.net'),
                                  children: [
                                    SelectableText(
                                      "# PLEASE DO NOT REMOVE OR CHANGE THIS COPYRIGHT BLOCK\n#====================================================================\n#\n#  Tanzil Quran Text (Uthmani, Version 1.1)\n#  Copyright (C) 2007-2026 Tanzil Project\n#  License: Creative Commons Attribution 3.0\n#\n#  This copy of the Quran text is carefully produced, highly \n#  verified and continuously monitored by a group of specialists \n#  at Tanzil Project.\n#\n#  TERMS OF USE:\n#\n#  - Permission is granted to copy and distribute verbatim copies \n#    of this text, but CHANGING IT IS NOT ALLOWED.\n#\n#  - This Quran text can be used in any website or application, \n#    provided that its source (Tanzil Project) is clearly indicated, \n#    and a link is made to tanzil.net to enable users to keep\n#    track of changes.\n#\n#  - This copyright notice shall be included in all verbatim copies \n#    of the text, and shall be reproduced appropriately in all files \n#    derived from or containing substantial portion of this text.\n#\n#  Please check updates at: http://tanzil.net/updates/\n#\n#====================================================================",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: _foreground,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                              child: Row(
                                children: [
                                  IconButton.filledTonal(
                                    tooltip: 'Previous page',
                                    onPressed: currentSpread == 0
                                        ? null
                                        : () => _turnSpread(
                                            forward: false,
                                            pagesPerSpread: pagesPerSpread,
                                            spreadCount: spreadCount,
                                          ),
                                    icon: const Icon(
                                      Icons.chevron_left_rounded,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      'Swipe or use arrows to turn pages',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: _foreground.withValues(
                                          alpha: .7,
                                        ),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  IconButton.filledTonal(
                                    tooltip: 'Next page',
                                    onPressed: currentSpread >= spreadCount - 1
                                        ? null
                                        : () => _turnSpread(
                                            forward: true,
                                            pagesPerSpread: pagesPerSpread,
                                            spreadCount: spreadCount,
                                          ),
                                    icon: const Icon(
                                      Icons.chevron_right_rounded,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),

            // CHAPTER NAVIGATION
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: PageBody(
                maxWidth: 720,
                child: Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: pageIndex == 0 || isChapterLoading
                          ? null
                          : _previous,
                      icon: const Icon(Icons.chevron_left_rounded),
                      label: const Text('Previous'),
                    ),

                    Expanded(
                      child: Text(
                        _quran
                            ? 'Surah ${pageIndex + 1}/${chapters.length}'
                            : '${(progress * 100).round()}% position',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _foreground,
                        ),
                      ),
                    ),

                    FilledButton.icon(
                      onPressed: isChapterLoading
                          ? null
                          : isLast
                          ? _finish
                          : _next,
                      icon: Icon(
                        isLast
                            ? Icons.check_rounded
                            : Icons.chevron_right_rounded,
                      ),
                      label: Text(isLast ? 'Finish' : 'Next'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // ARABIC / URDU DETECTION
  // ==========================================

  bool _containsArabic(String value) {
    return RegExp(r'[\u0600-\u06FF]').hasMatch(value);
  }
}
