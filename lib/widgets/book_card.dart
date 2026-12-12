import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/format.dart';
import '../models/book.dart';
import '../providers/book_store.dart';
import 'bookverse_widgets.dart';

/// The four book actions used everywhere in the app. Keeping them in one
/// place means a card, the details page and My Shelf all behave the same.
abstract final class BookActions {
  /// "More About This Book": opens the full details page.
  static void openDetails(BuildContext context, Book book) {
    context.read<BookStore>().recordOpened(book);
    Navigator.pushNamed(context, '/book', arguments: book.id);
  }

  /// "Start Reading": opens the reading screen with the sample or preview.
  static void startReading(BuildContext context, Book book) {
    context.read<BookStore>().recordReading(book);
    Navigator.pushNamed(context, '/read', arguments: book.id);
  }

  /// "Add to Shelf" (or remove it again when it is already saved).
  static Future<void> toggleShelf(BuildContext context, Book book) async {
    final store = context.read<BookStore>();
    final removing = store.isOnShelf(book);
    try {
      if (removing) {
        await store.removeFromShelf(book);
      } else {
        await store.addToShelf(book);
      }
      if (!context.mounted) return;
      showMessage(
        context,
        removing
            ? 'Removed “${book.title}” from My Shelf.'
            : 'Saved “${book.title}” to My Shelf.',
        icon: removing
            ? Icons.bookmark_remove_rounded
            : Icons.bookmark_added_rounded,
      );
    } catch (error) {
      if (context.mounted) {
        showMessage(context, 'Unable to update shelf. $error');
      }
    }
  }

  /// Switches the main tab (Home, Browse, Shelf, Cart, Profile) and closes any
  /// pages opened on top, so it also works from a pushed screen.
  static void goToTab(BuildContext context, int index) {
    context.read<BookStore>().setTab(index);
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  /// "Order": adds one printed copy to the cart.
  static Future<void> order(BuildContext context, Book book) async {
    final navigator = Navigator.of(context);
    final store = context.read<BookStore>();
    int quantity;
    try {
      quantity = await store.addToCart(book);
    } catch (error) {
      if (context.mounted) {
        showMessage(context, 'Unable to update cart. $error');
      }
      return;
    }
    if (!context.mounted) return;
    if (quantity == 0) {
      showMessage(
        context,
        'You can order up to ${BookStore.maxCopies} copies of one book.',
        icon: Icons.info_rounded,
      );
      return;
    }
    showMessage(
      context,
      quantity == 1
          ? '“${book.title}” added to your cart.'
          : 'Another copy added — $quantity in your cart.',
      icon: Icons.shopping_bag_rounded,
      actionLabel: 'View cart',
      onAction: () => navigator.pushNamed('/cart'),
    );
  }
}

/// A book card: cover, title, author, category, price and quick actions.
class BookCard extends StatelessWidget {
  const BookCard({required this.book, super.key});
  final Book book;

  @override
  Widget build(BuildContext context) => Consumer<BookStore>(
    builder: (context, store, child) {
      final onShelf = store.isOnShelf(book);
      final extraLanguages = book.languages.length - 1;
      return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => BookActions.openDetails(context, book),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(child: CoverImage(book: book)),
                      Positioned(
                        left: 8,
                        top: 8,
                        child: AccessBadge(access: book.access, small: true),
                      ),
                      Positioned(
                        right: 6,
                        top: 6,
                        child: _RoundIconButton(
                          icon: onShelf
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          tooltip: onShelf
                              ? 'Remove from My Shelf'
                              : 'Add to My Shelf',
                          onTap: () => BookActions.toggleShelf(context, book),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: Text(
                    book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      height: 1.25,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  book.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: BvColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 3),
                Text(
                  '${book.category} · ${book.languages.first}'
                  '${extraLanguages > 0 ? ' +$extraLanguages' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF8A6A1F),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      usd(book.price),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: BvColors.navy,
                      ),
                    ),
                    const Spacer(),
                    IconButton.filled(
                      tooltip: 'Order this book',
                      onPressed: () => BookActions.order(context, book),
                      style: IconButton.styleFrom(
                        backgroundColor: BvColors.navy,
                        foregroundColor: BvColors.gold,
                        minimumSize: const Size(34, 34),
                        fixedSize: const Size(34, 34),
                        padding: EdgeInsets.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(
                        Icons.add_shopping_cart_rounded,
                        size: 17,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: Colors.white.withValues(alpha: 0.94),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 18, color: BvColors.navy),
        ),
      ),
    ),
  );
}

/// A horizontal, scrollable row of book cards (Featured, Recommended ...).
class BookRow extends StatelessWidget {
  const BookRow({required this.books, super.key});
  final List<Book> books;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 370,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: books.length,
      separatorBuilder: (context, index) => const SizedBox(width: 12),
      itemBuilder: (context, index) =>
          SizedBox(width: 168, child: BookCard(book: books[index])),
    ),
  );
}

/// A responsive grid: more columns appear automatically on wider screens.
class BookGrid extends StatelessWidget {
  const BookGrid({
    required this.books,
    this.padding = const EdgeInsets.fromLTRB(16, 4, 16, 24),
    this.shrinkWrap = false,
    super.key,
  });
  final List<Book> books;
  final EdgeInsetsGeometry padding;

  /// Use shrinkWrap = true only when the grid sits inside another scroll view.
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) => GridView.builder(
    padding: padding,
    shrinkWrap: shrinkWrap,
    physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 200,
      mainAxisExtent: 370,
      crossAxisSpacing: 14,
      mainAxisSpacing: 18,
    ),
    itemCount: books.length,
    itemBuilder: (context, index) => BookCard(book: books[index]),
  );
}
