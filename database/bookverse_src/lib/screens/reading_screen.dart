import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../mock/mock_reading.dart';
import '../models/book.dart';
import '../providers/book_store.dart';
import '../widgets/book_card.dart';
import '../widgets/bookverse_widgets.dart';
import 'book_details_screen.dart';

/// A simple page-by-page reader for samples and previews.
/// Progress is saved per user, so "Continue Reading" opens the same page.
class ReadingScreen extends StatefulWidget {
  const ReadingScreen({required this.bookId, super.key});
  final String bookId;
  @override
  State<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends State<ReadingScreen> {
  static const paperColor = Color(0xFFF6F0E2);

  Book? book;
  List<ReadingPage> pages = [];
  int pageIndex = 0;

  @override
  void initState() {
    super.initState();
    final store = context.read<BookStore>();
    book = store.findBook(widget.bookId);
    final current = book;
    if (current == null) return;
    pages = MockReading.pagesFor(current);
    // Re-open on the page the reader reached last time.
    final saved = store.progressFor(current);
    if (pages.isNotEmpty && saved > 0 && saved < 1) {
      final index = (saved * pages.length).round() - 1;
      pageIndex = index < 0
          ? 0
          : (index >= pages.length ? pages.length - 1 : index);
    }
    // Save after the first frame (changing the store during build is not allowed).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _saveProgress();
    });
  }

  void _saveProgress() {
    final current = book;
    if (current == null || pages.isEmpty) return;
    context.read<BookStore>().saveProgress(
      current,
      (pageIndex + 1) / pages.length,
    );
  }

  void _goTo(int index) {
    setState(() => pageIndex = index);
    _saveProgress();
  }

  void _finish(Book current) {
    _saveProgress();
    showMessage(
      context,
      'You finished the preview of “${current.title}”.',
      icon: Icons.emoji_events_rounded,
      actionLabel: 'Order a copy',
      onAction: () => BookActions.order(context, current),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = book;
    if (current == null) return const BookNotFoundScreen();
    if (pages.isEmpty) return _NoPreview(book: current);

    final page = pages[pageIndex];
    final progress = (pageIndex + 1) / pages.length;
    final isLast = pageIndex == pages.length - 1;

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
              child: SingleChildScrollView(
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
                          'PAGE ${pageIndex + 1} OF ${pages.length}',
                          style: const TextStyle(
                            color: Color(0xFF8A6A1F),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.6,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(page.heading, style: BvText.section),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: Text(
                            page.text,
                            textDirection: page.isArabic
                                ? TextDirection.rtl
                                : TextDirection.ltr,
                            textAlign: page.isArabic
                                ? TextAlign.right
                                : TextAlign.left,
                            style: TextStyle(
                              fontSize: page.isArabic ? 26 : 17.5,
                              height: page.isArabic ? 2.1 : 1.75,
                              fontFamily: page.isArabic ? null : headingFont,
                              color: BvColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: PageBody(
                maxWidth: 720,
                child: Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: pageIndex == 0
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
                      onPressed: isLast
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

/// Shown for "order only" books that have no in-app preview.
class _NoPreview extends StatelessWidget {
  const _NoPreview({required this.book});
  final Book book;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(book.title)),
    body: EmptyState(
      icon: Icons.local_shipping_outlined,
      title: 'No preview for this title',
      message:
          '“${book.title}” is available to order only. Order a printed copy and it '
          'will appear in your demo orders.',
      actionLabel: 'Order a printed copy',
      onAction: () => BookActions.order(context, book),
    ),
  );
}
