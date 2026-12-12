import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/book.dart';
import '../providers/book_store.dart';
import '../widgets/book_card.dart';
import '../widgets/bookverse_widgets.dart';

class ShelfScreen extends StatelessWidget {
  const ShelfScreen({super.key});

  @override
  Widget build(BuildContext context) => Consumer<BookStore>(
    builder: (context, store, child) {
      final books = store.shelfBooks;

      final bookmarkedBooks = store.books
          .where((book) => store.bookmarksFor(book).isNotEmpty)
          .toList();

      return Scaffold(
        appBar: AppBar(
          title: const Text('My Shelf'),
          actions: [
            IconButton(
              tooltip: 'Refresh shelf',
              icon: const Icon(Icons.refresh),
              onPressed: () async {
                try {
                  await store.refreshShelf();
                } catch (error) {
                  if (context.mounted) {
                    showMessage(context, 'Unable to refresh shelf. $error');
                  }
                }
              },
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            PageBody(
              maxWidth: 900,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // MY BOOKS
                  Row(
                    children: [
                      const Icon(Icons.library_books_rounded),
                      const SizedBox(width: 10),
                      const Text(
                        'My Books',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${books.length} saved',
                        style: const TextStyle(color: BvColors.muted),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  if (books.isEmpty)
                    BvCard(
                      child: Column(
                        children: [
                          const Icon(
                            Icons.bookmarks_outlined,
                            size: 40,
                            color: BvColors.muted,
                          ),
                          const SizedBox(height: 10),
                          const Text('Your shelf is empty'),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: () => BookActions.goToTab(context, 1),
                            child: const Text('Browse Books'),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final book in books) ...[
                      _ShelfTile(book: book, progress: store.progressFor(book)),
                      const SizedBox(height: 12),
                    ],

                  const SizedBox(height: 28),

                  // BOOKMARKED CHAPTERS
                  Row(
                    children: [
                      const Icon(Icons.bookmark_rounded, color: BvColors.gold),
                      const SizedBox(width: 10),
                      const Text(
                        'Bookmarked Chapters',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${bookmarkedBooks.fold<int>(0, (total, book) => total + store.bookmarksFor(book).length)} saved',
                        style: const TextStyle(color: BvColors.muted),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  if (bookmarkedBooks.isEmpty)
                    BvCard(
                      child: Column(
                        children: [
                          const Icon(
                            Icons.bookmark_border_rounded,
                            size: 40,
                            color: BvColors.muted,
                          ),
                          const SizedBox(height: 10),
                          const Text('No bookmarked chapters yet.'),
                          const SizedBox(height: 6),
                          const Text(
                            'Bookmark chapters while reading to find them here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: BvColors.muted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final book in bookmarkedBooks) ...[
                      Text(
                        book.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),

                      for (final bookmark in store.bookmarksFor(book)) ...[
                        _BookmarkTile(book: book, bookmark: bookmark),
                        const SizedBox(height: 8),
                      ],

                      const SizedBox(height: 12),
                    ],
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

// ======================================================
// SAVED BOOK TILE
// ======================================================

class _ShelfTile extends StatelessWidget {
  const _ShelfTile({required this.book, required this.progress});

  final Book book;
  final double progress;

  static const compactSize = Size(0, 38);
  static const compactPadding = EdgeInsets.symmetric(horizontal: 14);

  @override
  Widget build(BuildContext context) => BvCard(
    padding: const EdgeInsets.all(12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => BookActions.openDetails(context, book),
          child: SizedBox(
            width: 76,
            height: 114,
            child: CoverImage(book: book, radius: 10),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                book.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              Text(book.author, style: const TextStyle(color: BvColors.muted)),
              const SizedBox(height: 8),

              if (progress > 0) ...[
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(4),
                  color: BvColors.gold,
                  backgroundColor: BvColors.border,
                ),
                const SizedBox(height: 4),
                Text(
                  '${(progress * 100).round()}% read',
                  style: const TextStyle(fontSize: 12),
                ),
              ] else
                const Text(
                  'Not started yet',
                  style: TextStyle(fontSize: 12, color: BvColors.muted),
                ),

              const SizedBox(height: 10),

              Wrap(
                spacing: 8,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: compactSize,
                      padding: compactPadding,
                    ),
                    onPressed: () => BookActions.startReading(context, book),
                    icon: const Icon(
                      Icons.chrome_reader_mode_rounded,
                      size: 18,
                    ),
                    label: Text(progress > 0 ? 'Continue' : 'Read'),
                  ),
                  OutlinedButton(
                    onPressed: () => BookActions.openDetails(context, book),
                    child: const Text('Details'),
                  ),
                  IconButton(
                    tooltip: 'Remove from shelf',
                    onPressed: () => _remove(context),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: BvColors.danger,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Future<void> _remove(BuildContext context) async {
    final confirmed = await confirmAction(
      context,
      title: 'Remove from shelf?',
      message:
          '“${book.title}” will be removed from My Shelf. Your reading progress is kept.',
      confirmLabel: 'Remove',
      destructive: true,
    );

    if (!confirmed || !context.mounted) return;

    try {
      await context.read<BookStore>().removeFromShelf(book);
    } catch (error) {
      if (context.mounted) {
        showMessage(context, 'Unable to remove book. $error');
      }
      return;
    }
    if (!context.mounted) return;

    showMessage(
      context,
      'Removed “${book.title}” from My Shelf.',
      icon: Icons.bookmark_remove_rounded,
    );
  }
}

// ======================================================
// BOOKMARK TILE
// ======================================================

class _BookmarkTile extends StatelessWidget {
  const _BookmarkTile({required this.book, required this.bookmark});

  final Book book;
  final Map<String, dynamic> bookmark;

  @override
  Widget build(BuildContext context) {
    final chapterNumber = (bookmark['chapter_number'] as num?)?.toInt() ?? 0;

    final chapterTitle =
        bookmark['chapter_title']?.toString() ?? 'Chapter $chapterNumber';

    return BvCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.bookmark_rounded, color: BvColors.gold, size: 25),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  chapterTitle,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${book.title} · Chapter $chapterNumber',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: BvColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Open book',
            onPressed: () => BookActions.startReading(context, book),
            icon: const Icon(Icons.menu_book_rounded),
          ),
          IconButton(
            tooltip: 'Remove bookmark',
            onPressed: () {
              context.read<BookStore>().removeBookmark(book, chapterNumber);

              showMessage(
                context,
                'Bookmark removed.',
                icon: Icons.bookmark_remove_rounded,
              );
            },
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: BvColors.danger,
            ),
          ),
        ],
      ),
    );
  }
}
