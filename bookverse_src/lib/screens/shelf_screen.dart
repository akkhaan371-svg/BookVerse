import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/book.dart';
import '../providers/book_store.dart';
import '../widgets/book_card.dart';
import '../widgets/bookverse_widgets.dart';

/// Books the signed-in reader saved with "Add to Shelf".
class ShelfScreen extends StatelessWidget {
  const ShelfScreen({super.key});

  @override
  Widget build(BuildContext context) => Consumer<BookStore>(
    builder: (context, store, child) {
      final books = store.shelfBooks;
      return Scaffold(
        appBar: AppBar(title: const Text('My Shelf')),
        body: books.isEmpty
            ? EmptyState(
                icon: Icons.bookmarks_outlined,
                title: 'Your shelf is empty',
                message:
                    'Tap the bookmark on any book, or “Add to Shelf” on its page, to keep it here.',
                actionLabel: 'Browse books',
                onAction: () => BookActions.goToTab(context, 1),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                children: [
                  PageBody(
                    maxWidth: 900,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${books.length} ${books.length == 1 ? 'book' : 'books'} saved',
                          style: const TextStyle(
                            color: BvColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (final book in books) ...[
                          _ShelfTile(
                            book: book,
                            progress: store.progressFor(book),
                          ),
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
              Text(
                book.author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: BvColors.muted),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  AccessBadge(access: book.access, small: true),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      book.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: BvColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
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
                  '${(progress * 100).round()}% of the preview read',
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
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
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
                    style: OutlinedButton.styleFrom(
                      minimumSize: compactSize,
                      padding: compactPadding,
                    ),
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
    context.read<BookStore>().removeFromShelf(book);
    showMessage(
      context,
      'Removed “${book.title}” from My Shelf.',
      icon: Icons.bookmark_remove_rounded,
    );
  }
}
