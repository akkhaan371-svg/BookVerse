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

class _ReadingScreenState extends State<ReadingScreen> {
  static const Color paperColor = Color(0xFFF6F0E2);

  int _mode = 1;
  double _fontScale = 1.0;
  final ScrollController _scroll = ScrollController();
  bool get _quran => widget.bookId == 'BV054';
  Color get _background =>
      [Colors.white, paperColor, const Color(0xFF171A20)][_mode];
  Color get _foreground => _mode == 2 ? const Color(0xFFECECEC) : BvColors.ink;
  Color get _page => _mode == 2
      ? const Color(0xFF22262E)
      : _mode == 0
      ? Colors.white
      : BvColors.paper;

  static const _surahNames = <String>[
    'الفاتحة',
    'البقرة',
    'آل عمران',
    'النساء',
    'المائدة',
    'الأنعام',
    'الأعراف',
    'الأنفال',
    'التوبة',
    'يونس',
    'هود',
    'يوسف',
    'الرعد',
    'إبراهيم',
    'الحجر',
    'النحل',
    'الإسراء',
    'الكهف',
    'مريم',
    'طه',
    'الأنبياء',
    'الحج',
    'المؤمنون',
    'النور',
    'الفرقان',
    'الشعراء',
    'النمل',
    'القصص',
    'العنكبوت',
    'الروم',
    'لقمان',
    'السجدة',
    'الأحزاب',
    'سبأ',
    'فاطر',
    'يس',
    'الصافات',
    'ص',
    'الزمر',
    'غافر',
    'فصلت',
    'الشورى',
    'الزخرف',
    'الدخان',
    'الجاثية',
    'الأحقاف',
    'محمد',
    'الفتح',
    'الحجرات',
    'ق',
    'الذاريات',
    'الطور',
    'النجم',
    'القمر',
    'الرحمن',
    'الواقعة',
    'الحديد',
    'المجادلة',
    'الحشر',
    'الممتحنة',
    'الصف',
    'الجمعة',
    'المنافقون',
    'التغابن',
    'الطلاق',
    'التحريم',
    'الملك',
    'القلم',
    'الحاقة',
    'المعارج',
    'نوح',
    'الجن',
    'المزمل',
    'المدثر',
    'القيامة',
    'الإنسان',
    'المرسلات',
    'النبأ',
    'النازعات',
    'عبس',
    'التكوير',
    'الانفطار',
    'المطففين',
    'الانشقاق',
    'البروج',
    'الطارق',
    'الأعلى',
    'الغاشية',
    'الفجر',
    'البلد',
    'الشمس',
    'الليل',
    'الضحى',
    'الشرح',
    'التين',
    'العلق',
    'القدر',
    'البينة',
    'الزلزلة',
    'العاديات',
    'القارعة',
    'التكاثر',
    'العصر',
    'الهمزة',
    'الفيل',
    'قريش',
    'الماعون',
    'الكوثر',
    'الكافرون',
    'النصر',
    'المسد',
    'الإخلاص',
    'الفلق',
    'الناس',
  ];
  static const _ayahCounts = <int>[
    7,
    286,
    200,
    176,
    120,
    165,
    206,
    75,
    129,
    109,
    123,
    111,
    43,
    52,
    99,
    128,
    111,
    110,
    98,
    135,
    112,
    78,
    118,
    64,
    77,
    227,
    93,
    88,
    69,
    60,
    34,
    30,
    73,
    54,
    45,
    83,
    182,
    88,
    75,
    85,
    54,
    53,
    89,
    59,
    37,
    35,
    38,
    29,
    18,
    45,
    60,
    49,
    62,
    55,
    78,
    96,
    29,
    22,
    24,
    13,
    14,
    11,
    11,
    18,
    12,
    12,
    30,
    52,
    52,
    44,
    28,
    28,
    20,
    56,
    40,
    31,
    50,
    40,
    46,
    42,
    29,
    19,
    36,
    25,
    22,
    17,
    19,
    26,
    30,
    20,
    15,
    21,
    11,
    8,
    8,
    19,
    5,
    8,
    8,
    11,
    11,
    8,
    3,
    9,
    5,
    4,
    7,
    3,
    6,
    3,
    5,
    4,
    5,
    6,
  ];
  String _surahTitle(int i, String title) =>
      _quran && i >= 0 && i < _surahNames.length
      ? '${_surahNames[i]} — $title'
      : title;
  String _arabicNumber(int n) =>
      n.toString().split('').map((d) => '٠١٢٣٤٥٦٧٨٩'[int.parse(d)]).join();
  List<Widget> _quranVerses(String body) {
    final verses = body.split('\n\n');
    if (pageIndex >= _ayahCounts.length ||
        verses.length != _ayahCounts[pageIndex]) {
      return [
        Text(
          'Verse count mismatch. Numbering unavailable.',
          style: TextStyle(color: _foreground),
        ),
        SelectableText(
          body,
          textDirection: TextDirection.rtl,
          style: TextStyle(color: _foreground, fontSize: 26 * _fontScale),
        ),
      ];
    }
    return List.generate(
      verses.length,
      (i) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _arabicNumber(i + 1),
              style: TextStyle(color: _foreground, fontSize: 15),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SelectableText(
                verses[i],
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: _foreground,
                  fontSize: 26 * _fontScale,
                  height: 1.9,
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
    _scroll.dispose();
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
        isChapterLoading = false;
        error = null;
      });

      if (_scroll.hasClients) _scroll.jumpTo(0);
      _saveProgress();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isChapterLoading = false;
        error = e.toString();
      });
    }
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

      // READING CONTENT
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: isChapterLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      controller: _scroll,
                      key: ValueKey(pageIndex),
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                      child: PageBody(
                        maxWidth: 720,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: _page,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: BvColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_quran ? 'SURAH' : 'CHAPTER'} ${pageIndex + 1} OF ${chapters.length}',
                                style: TextStyle(
                                  color: _foreground,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.6,
                                ),
                              ),

                              const SizedBox(height: 12),

                              Text(
                                _surahTitle(pageIndex, chapterTitle),
                                style: BvText.section.copyWith(
                                  color: _foreground,
                                ),
                              ),

                              const SizedBox(height: 20),

                              if (_quran)
                                ..._quranVerses(bodyText)
                              else
                                SelectableText(
                                  bodyText,
                                  textDirection: _containsArabic(bodyText)
                                      ? TextDirection.rtl
                                      : TextDirection.ltr,
                                  textAlign: _containsArabic(bodyText)
                                      ? TextAlign.right
                                      : TextAlign.left,
                                  style: TextStyle(
                                    fontSize:
                                        (_containsArabic(bodyText)
                                            ? 26.0
                                            : 17.5) *
                                        _fontScale,
                                    height: _containsArabic(bodyText)
                                        ? 2.1
                                        : 1.85,
                                    fontFamily: _containsArabic(bodyText)
                                        ? null
                                        : headingFont,
                                    color: _foreground,
                                  ),
                                ),

                              if (_quran) ...[
                                const SizedBox(height: 24),
                                ExpansionTile(
                                  title: Text(
                                    'Quran source: Tanzil Project',
                                    style: TextStyle(color: _foreground),
                                  ),
                                  subtitle: Text(
                                    'https://tanzil.net',
                                    style: TextStyle(color: _foreground),
                                  ),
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
                              ],
                              if (error != null) ...[
                                const SizedBox(height: 16),
                                Text(
                                  'Could not load chapter: $error',
                                  style: const TextStyle(color: Colors.red),
                                ),
                                TextButton(
                                  onPressed: () {
                                    _loadChapter(pageIndex);
                                  },
                                  child: const Text('Retry'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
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
