import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/format.dart';
import '../models/activity.dart';
import '../providers/book_store.dart';
import '../widgets/book_card.dart';
import '../widgets/bookverse_widgets.dart';

/// Recent activity of the signed-in reader: opened, read, shelved, ordered.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  static IconData iconFor(ActivityType type) => switch (type) {
    ActivityType.opened => Icons.visibility_outlined,
    ActivityType.startedReading => Icons.auto_stories_outlined,
    ActivityType.resumedReading => Icons.replay_rounded,
    ActivityType.addedToShelf => Icons.bookmark_added_outlined,
    ActivityType.removedFromShelf => Icons.bookmark_remove_outlined,
    ActivityType.ordered => Icons.shopping_bag_outlined,
  };

  @override
  Widget build(BuildContext context) => Consumer<BookStore>(
    builder: (context, store, child) {
      final entries = store.history;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Reading History'),
          actions: [
            if (entries.isNotEmpty)
              TextButton.icon(
                onPressed: () => _clear(context),
                icon: const Icon(Icons.delete_sweep_outlined),
                label: const Text('Clear'),
              ),
            const SizedBox(width: 8),
          ],
        ),
        body: entries.isEmpty
            ? EmptyState(
                icon: Icons.history_rounded,
                title: 'No activity yet',
                message:
                    'Books you open, read, save or order will appear here.',
                actionLabel: 'Find a book',
                onAction: () => BookActions.goToTab(context, 1),
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                itemCount: entries.length,
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  final book = store.findBook(entry.bookId);
                  return PageBody(
                    maxWidth: 800,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          leading: book == null
                              ? CircleAvatar(
                                  backgroundColor: BvColors.goldSoft,
                                  child: Icon(
                                    iconFor(entry.type),
                                    color: BvColors.navy,
                                  ),
                                )
                              : SizedBox(
                                  width: 36,
                                  height: 54,
                                  child: CoverImage(book: book, radius: 6),
                                ),
                          title: Text(
                            entry.bookTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Row(
                            children: [
                              Icon(
                                iconFor(entry.type),
                                size: 15,
                                color: BvColors.gold,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  '${entry.type.label} · ${timeAgo(entry.time)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          trailing: book == null
                              ? null
                              : const Icon(Icons.chevron_right_rounded),
                          onTap: book == null
                              ? null
                              : () => BookActions.openDetails(context, book),
                        ),
                      ),
                    ),
                  );
                },
              ),
      );
    },
  );

  Future<void> _clear(BuildContext context) async {
    final confirmed = await confirmAction(
      context,
      title: 'Clear reading history?',
      message:
          'This removes your activity list. Your shelf, cart, orders and reading progress stay.',
      confirmLabel: 'Clear history',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    context.read<BookStore>().clearHistory();
    showMessage(context, 'Reading history cleared.');
  }
}
