import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/book.dart';
import '../providers/book_store.dart';
import '../widgets/book_card.dart';
import '../widgets/bookverse_widgets.dart';
import 'reading_screen.dart';

/// Displays all bookmarked chapters from every book.
class BookmarksScreen extends StatelessWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<BookStore>(
      builder: (context, store, child) {
        final savedItems = <_SavedChapter>[];

        // Collect bookmarks from all books.
        for (final book in store.books) {
          final bookmarks = store.bookmarksFor(book);

          for (final bookmark in bookmarks) {
            final chapterNumber = int.tryParse(
              bookmark['chapter_number'].toString(),
            );

            if (chapterNumber == null) continue;

            savedItems.add(
              _SavedChapter(
                book: book,
                chapterNumber: chapterNumber,
                chapterTitle:
                    bookmark['chapter_title']?.toString() ??
                    'Chapter $chapterNumber',
                savedAt: bookmark['saved_at']?.toString() ?? '',
              ),
            );
          }
        }

        // Display newest bookmarks first.
        savedItems.sort((a, b) => b.savedAt.compareTo(a.savedAt));

        return Scaffold(
          appBar: AppBar(title: const Text('My Bookmarks')),
          body: savedItems.isEmpty
              ? EmptyState(
                  icon: Icons.bookmark_border_rounded,
                  title: 'No bookmarks yet',
                  message:
                      'Save your favourite chapters while reading. '
                      'They will appear here for quick access.',
                  actionLabel: 'Browse books',
                  onAction: () => BookActions.goToTab(context, 1),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: [
                    PageBody(
                      maxWidth: 900,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${savedItems.length} saved '
                            '${savedItems.length == 1 ? 'chapter' : 'chapters'}',
                            style: const TextStyle(
                              color: BvColors.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 16),

                          for (final item in savedItems) ...[
                            _BookmarkTile(item: item),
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
}

/// Represents one saved chapter.
class _SavedChapter {
  const _SavedChapter({
    required this.book,
    required this.chapterNumber,
    required this.chapterTitle,
    required this.savedAt,
  });

  final Book book;
  final int chapterNumber;
  final String chapterTitle;
  final String savedAt;
}

/// Individual bookmark card.
class _BookmarkTile extends StatelessWidget {
  const _BookmarkTile({required this.item});

  final _SavedChapter item;

  @override
  Widget build(BuildContext context) {
    return BvCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => BookActions.openDetails(context, item.book),
            child: SizedBox(
              width: 76,
              height: 112,
              child: CoverImage(book: item.book, radius: 10),
            ),
          ),
          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),

                Text(
                  item.book.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: BvColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    const Icon(
                      Icons.bookmark_rounded,
                      color: BvColors.gold,
                      size: 18,
                    ),
                    const SizedBox(width: 6),

                    Expanded(
                      child: Text(
                        'Chapter ${item.chapterNumber}: '
                        '${item.chapterTitle}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    // Open the exact bookmarked chapter.
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ReadingScreen(
                              bookId: item.book.id,
                              initialChapterNumber: item.chapterNumber,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.menu_book_rounded, size: 17),
                      label: const Text('Open chapter'),
                    ),

                    // Remove bookmark.
                    OutlinedButton.icon(
                      onPressed: () {
                        _removeBookmark(context);
                      },
                      icon: const Icon(Icons.delete_outline_rounded, size: 17),
                      label: const Text('Remove'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Removes a saved chapter bookmark.
  void _removeBookmark(BuildContext context) {
    context.read<BookStore>().removeBookmark(item.book, item.chapterNumber);

    showMessage(
      context,
      'Bookmark removed.',
      icon: Icons.bookmark_remove_rounded,
    );
  }
}
