import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/format.dart';
import '../mock/mock_books.dart';
import '../mock/mock_reading.dart';
import '../models/book.dart';
import '../providers/book_store.dart';
import '../widgets/book_card.dart';
import '../widgets/bookverse_widgets.dart';

/// Full details for one book, opened with:
/// Navigator.pushNamed(context, '/book', arguments: book.id)
class BookDetailsScreen extends StatelessWidget {
  const BookDetailsScreen({required this.bookId, super.key});
  final String bookId;

  @override
  Widget build(BuildContext context) => Consumer<BookStore>(
    builder: (context, store, child) {
      final book = store.findBook(bookId);
      if (book == null) return const BookNotFoundScreen();
      final similar = store.similarTo(book);
      return Scaffold(
        appBar: AppBar(
          title: Text(book.category),
          actions: [
            IconButton(
              tooltip: 'Cart',
              onPressed: () => Navigator.pushNamed(context, '/cart'),
              icon: Badge(
                isLabelVisible: store.cartCount > 0,
                backgroundColor: BvColors.gold,
                textColor: BvColors.navyDark,
                label: Text('${store.cartCount}'),
                child: const Icon(Icons.shopping_bag_outlined),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 760;
            final cover = SizedBox(
              width: wide ? 300 : 210,
              child: AspectRatio(
                aspectRatio: 2 / 3,
                child: CoverImage(book: book, radius: 16),
              ),
            );
            final info = _BookInfo(book: book, store: store);
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: PageBody(
                maxWidth: 1050,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          cover,
                          const SizedBox(width: 36),
                          Expanded(child: info),
                        ],
                      )
                    else ...[
                      Center(child: cover),
                      const SizedBox(height: 24),
                      info,
                    ],
                    if (similar.isNotEmpty) ...[
                      SectionTitle(
                        'More in ${book.category}',
                        subtitle: 'Readers of this book also browse these',
                      ),
                      BookRow(books: similar),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      );
    },
  );
}

class _BookInfo extends StatelessWidget {
  const _BookInfo({required this.book, required this.store});
  final Book book;
  final BookStore store;

  @override
  Widget build(BuildContext context) {
    final onShelf = store.isOnShelf(book);
    final inCart = store.quantityInCart(book);
    final progress = store.progressFor(book);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: BvColors.goldSoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    MockBooks.categoryIcons[book.category],
                    size: 14,
                    color: BvColors.navy,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    book.category,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            AccessBadge(access: book.access),
          ],
        ),
        const SizedBox(height: 14),
        Text(book.title, style: BvText.title.copyWith(fontSize: 30)),
        const SizedBox(height: 6),
        Text(
          'by ${book.author}',
          style: const TextStyle(fontSize: 16, color: BvColors.muted),
        ),
        const SizedBox(height: 16),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 10,
          children: [
            Text(
              usd(book.price),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: BvColors.navy,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(
                inCart > 0
                    ? 'Printed copy · $inCart in your cart'
                    : 'Printed copy · demo price in USD',
                style: const TextStyle(color: BvColors.muted),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(book.summary, style: const TextStyle(fontSize: 15.5, height: 1.6)),
        const SizedBox(height: 18),
        _FactRow(
          icon: Icons.translate_rounded,
          label: 'Languages',
          value: book.languages.join(', '),
        ),
        _FactRow(
          icon: Icons.sell_outlined,
          label: 'Themes',
          value: book.tags.join(' · '),
        ),
        _FactRow(
          icon: Icons.verified_outlined,
          label: 'Availability',
          value: book.access.description,
        ),
        if (progress > 0)
          _FactRow(
            icon: Icons.auto_stories_outlined,
            label: 'Your progress',
            value: '${(progress * 100).round()}% of the preview read',
          ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: () => BookActions.toggleShelf(context, book),
              style: onShelf
                  ? FilledButton.styleFrom(
                      backgroundColor: BvColors.goldSoft,
                      foregroundColor: BvColors.navy,
                    )
                  : null,
              icon: Icon(
                onShelf
                    ? Icons.bookmark_remove_rounded
                    : Icons.bookmark_add_rounded,
              ),
              label: Text(onShelf ? 'Remove from Shelf' : 'Add to Shelf'),
            ),
            FilledButton.icon(
              onPressed: () => BookActions.startReading(context, book),
              style: FilledButton.styleFrom(
                backgroundColor: BvColors.gold,
                foregroundColor: BvColors.navyDark,
              ),
              icon: const Icon(Icons.chrome_reader_mode_rounded),
              label: Text(progress > 0 ? 'Continue Reading' : 'Start Reading'),
            ),
            OutlinedButton.icon(
              onPressed: () => _showMoreAbout(context, book, store),
              icon: const Icon(Icons.info_outline_rounded),
              label: const Text('More About This Book'),
            ),
            FilledButton.icon(
              onPressed: () => BookActions.order(context, book),
              style: FilledButton.styleFrom(backgroundColor: BvColors.forest),
              icon: const Icon(Icons.add_shopping_cart_rounded),
              label: Text('Order · ${usd(book.price)}'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const InfoNote(
          text:
              'Order adds a printed copy to your cart. BookVerse checkout is a demo — '
              'no payment is taken and nothing is shipped.',
        ),
      ],
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: BvColors.gold),
        const SizedBox(width: 10),
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        Expanded(
          child: Text(value, style: const TextStyle(color: BvColors.ink)),
        ),
      ],
    ),
  );
}

/// "More About This Book": a bottom sheet with every catalogue fact.
void _showMoreAbout(BuildContext context, Book book, BookStore store) {
  final String sample;
  if (book.isQuran) {
    sample =
        'Surah Al-Fatiha in Arabic with the Pickthall (1930) English meaning';
  } else if (MockReading.publicDomainOpenings.containsKey(book.id)) {
    sample = 'Opening lines of the public-domain text';
  } else if (book.canRead) {
    sample =
        'BookVerse demo preview (written for this app, not the book’s text)';
  } else {
    sample = 'No in-app preview';
  }
  final facts = [
    ('Catalogue ID', book.id),
    ('Title', book.title),
    ('Author', book.author),
    ('Category', book.category),
    ('Languages', book.languages.join(', ')),
    ('Themes', book.tags.join(', ')),
    ('Availability', '${book.access.label} — ${book.access.description}'),
    ('Price', '${usd(book.price)} (printed copy, demo price)'),
    ('Reading sample', sample),
    ('Your progress', '${(store.progressFor(book) * 100).round()}%'),
    ('On My Shelf', store.isOnShelf(book) ? 'Yes' : 'No'),
    (
      'Cover',
      book.cover.startsWith('http')
          ? 'Online image'
          : 'BookVerse-designed cover (${book.cover})',
    ),
  ];
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (sheetContext) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('More about this book', style: BvText.section),
              const SizedBox(height: 4),
              Text(
                book.summary,
                style: const TextStyle(color: BvColors.muted, height: 1.5),
              ),
              const SizedBox(height: 16),
              for (final fact in facts)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 130,
                        child: Text(
                          fact.$1,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Expanded(child: Text(fact.$2)),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Shown if a route receives an unknown book ID.
class BookNotFoundScreen extends StatelessWidget {
  const BookNotFoundScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: EmptyState(
      icon: Icons.menu_book_rounded,
      title: 'Book not found',
      message: 'This book is not in the BookVerse catalogue any more.',
      actionLabel: 'Go back',
      onAction: () => Navigator.maybePop(context),
    ),
  );
}
