import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/book.dart';
import '../providers/book_store.dart';
import '../widgets/book_card.dart';
import '../widgets/bookverse_widgets.dart';
import 'book_details_screen.dart';

/// Real backend-powered chapter reader for BookVerse.
/// Loads editions, chapters and chapter content from FastAPI.
class ReadingScreen extends StatefulWidget {
  const ReadingScreen({required this.bookId, super.key});

  final String bookId;

  @override
  State<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends State<ReadingScreen> {
  static const paperColor = Color(0xFFF6F0E2);

  Book? book;

  List<Map<String, dynamic>> chapters = [];

  Map<String, dynamic>? currentChapter;

  int? editionId;

  int pageIndex = 0;

  bool isLoading = true;
  bool isLoadingChapter = false;
  bool noPreview = false;

  String? errorMessage;

  @override
  void initState() {
    super.initState();

    book = context.read<BookStore>().findBook(widget.bookId);

    if (book != null) {
      _loadReadingContent();
    } else {
      isLoading = false;
    }
  }

  // ==========================================
  // Load Editions and Chapters
  // ==========================================

  Future<void> _loadReadingContent() async {
    try {
      final store = context.read<BookStore>();

      final editions = await store.getBookEditions(widget.bookId);

      if (!mounted) return;

      // Select the first active, readable edition.
      final readableEditions = editions
          .where((edition) => edition['is_readable'] == true)
          .toList();

      if (readableEditions.isEmpty) {
        setState(() {
          noPreview = true;
          isLoading = false;
        });
        return;
      }

      final selectedEdition = readableEditions.first;

      final selectedId = int.tryParse(selectedEdition['id'].toString());

      if (selectedId == null) {
        throw Exception('Invalid edition ID.');
      }

      editionId = selectedId;

      // Fetch chapter list from FastAPI.
      final loadedChapters = await store.getChapters(selectedId);

      if (!mounted) return;

      if (loadedChapters.isEmpty) {
        setState(() {
          noPreview = true;
          isLoading = false;
        });
        return;
      }

      chapters = loadedChapters;

      // Restore saved reading position.
      final saved = store.progressFor(book!);

      if (saved > 0 && saved < 1) {
        pageIndex = ((saved * chapters.length).round() - 1).clamp(
          0,
          chapters.length - 1,
        );
      }

      // Load actual chapter text.
      await _loadChapter(pageIndex);

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage = error.toString();
        isLoading = false;
      });
    }
  }

  // ==========================================
  // Load Chapter Content
  // ==========================================

  Future<void> _loadChapter(int index) async {
    if (editionId == null || index < 0 || index >= chapters.length) {
      return;
    }

    setState(() {
      isLoadingChapter = true;
      errorMessage = null;
    });

    try {
      final chapterNumber = int.parse(
        chapters[index]['chapter_number'].toString(),
      );

      final data = await context.read<BookStore>().getChapter(
        editionId: editionId!,
        chapterNumber: chapterNumber,
      );

      if (!mounted) return;

      setState(() {
        currentChapter = data;
        pageIndex = index;
        isLoadingChapter = false;
      });

      _saveProgress();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage = error.toString();
        isLoadingChapter = false;
      });
    }
  }

  // ==========================================
  // Save Reading Progress
  // ==========================================

  void _saveProgress() {
    final current = book;

    if (current == null || chapters.isEmpty) return;

    final progress = (pageIndex + 1) / chapters.length;

    context.read<BookStore>().saveProgress(current, progress);
  }

  // ==========================================
  // Chapter Navigation
  // ==========================================

  Future<void> _goTo(int index) async {
    if (isLoadingChapter || index < 0 || index >= chapters.length) {
      return;
    }

    await _loadChapter(index);
  }

  // ==========================================
  // Finish Reading
  // ==========================================

  void _finish(Book current) {
    context.read<BookStore>().saveProgress(current, 1.0);

    showMessage(
      context,
      'You finished "${current.title}".',
      icon: Icons.emoji_events_rounded,
      actionLabel: 'Order a copy',
      onAction: () => BookActions.order(context, current),
    );
  }

  // ==========================================
  // Build Screen
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final current = book;

    if (current == null) {
      return const BookNotFoundScreen();
    }

    if (isLoading) {
      return Scaffold(
        backgroundColor: paperColor,
        appBar: AppBar(title: Text(current.title), backgroundColor: paperColor),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (noPreview) {
      return _NoPreview(book: current);
    }

    if (errorMessage != null && currentChapter == null) {
      return Scaffold(
        backgroundColor: paperColor,
        appBar: AppBar(title: Text(current.title), backgroundColor: paperColor),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 48,
                  color: Colors.redAccent,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Unable to load book content',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () {
                    setState(() {
                      isLoading = true;
                      errorMessage = null;
                    });
                    _loadReadingContent();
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

    final chapter = currentChapter;

    if (chapter == null || chapters.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final progress = (pageIndex + 1) / chapters.length;
    final isLast = pageIndex == chapters.length - 1;

    final chapterTitle =
        chapter['title']?.toString() ?? 'Chapter ${pageIndex + 1}';

    final chapterText = chapter['body_text']?.toString() ?? '';

    return Scaffold(
      backgroundColor: paperColor,

      appBar: AppBar(
        backgroundColor: paperColor,

        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(current.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(
              current.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: BvColors.muted),
            ),
          ],
        ),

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

      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                    child: PageBody(
                      maxWidth: 720,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: BvColors.paper,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: BvColors.border),
                        ),

                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CHAPTER ${pageIndex + 1} OF ${chapters.length}',
                              style: const TextStyle(
                                color: Color(0xFF8A6A1F),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.6,
                              ),
                            ),

                            const SizedBox(height: 12),

                            Text(chapterTitle, style: BvText.section),

                            const SizedBox(height: 22),

                            SizedBox(
                              width: double.infinity,
                              child: SelectableText(
                                chapterText,
                                textAlign: TextAlign.left,
                                style: TextStyle(
                                  fontSize: 17.5,
                                  height: 1.85,
                                  fontFamily: headingFont,
                                  color: BvColors.ink,
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            Text(
                              '${chapter['word_count'] ?? 0} words',
                              style: const TextStyle(
                                fontSize: 12,
                                color: BvColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  if (isLoadingChapter)
                    Container(
                      color: paperColor.withValues(alpha: 0.7),
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: PageBody(
                maxWidth: 720,
                child: Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: pageIndex == 0 || isLoadingChapter
                          ? null
                          : () => _goTo(pageIndex - 1),

                      icon: const Icon(Icons.chevron_left_rounded),
                      label: const Text('Previous'),
                    ),

                    Expanded(
                      child: Text(
                        '${(progress * 100).round()}% read',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),

                    FilledButton.icon(
                      onPressed: isLoadingChapter
                          ? null
                          : isLast
                          ? () => _finish(current)
                          : () => _goTo(pageIndex + 1),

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
}

// ==========================================
// No Readable Edition
// ==========================================

class _NoPreview extends StatelessWidget {
  const _NoPreview({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(book.title)),
      body: EmptyState(
        icon: Icons.menu_book_outlined,
        title: 'No readable edition available',
        message:
            'The content of "${book.title}" is not currently available '
            'for in-app reading.',
        actionLabel: 'Order a printed copy',
        onAction: () => BookActions.order(context, book),
      ),
    );
  }
}
