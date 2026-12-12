import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/format.dart';
import '../models/order.dart';
import '../providers/book_store.dart';
import '../widgets/book_card.dart';
import '../widgets/bookverse_widgets.dart';

/// The signed-in reader's cart. Each book appears once; the number of copies
/// is changed with the - and + buttons (no duplicate rows).
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) => Consumer<BookStore>(
    builder: (context, store, child) {
      final lines = store.cartLines;
      return Scaffold(
        appBar: AppBar(
          actions: [
            IconButton(
              tooltip: 'Refresh cart',
              icon: const Icon(Icons.refresh),
              onPressed: () async {
                try {
                  await store.refreshCart();
                } catch (error) {
                  if (context.mounted) {
                    showMessage(context, 'Unable to refresh cart. $error');
                  }
                }
              },
            ),
          ],
          title: Text(
            lines.isEmpty ? 'My Cart' : 'My Cart (${store.cartCount})',
          ),
        ),
        body: lines.isEmpty
            ? EmptyState(
                icon: Icons.shopping_bag_outlined,
                title: 'Your cart is empty',
                message:
                    'Tap “Order” on any book to add a printed copy to your cart.',
                actionLabel: 'Browse books',
                onAction: () => BookActions.goToTab(context, 1),
              )
            : LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  final list = Column(
                    children: [
                      for (final line in lines) ...[
                        _CartTile(line: line, store: store),
                        const SizedBox(height: 12),
                      ],
                    ],
                  );
                  final summary = CartSummary(
                    store: store,
                    showCheckoutButton: true,
                  );
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    children: [
                      PageBody(
                        child: wide
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: list),
                                  const SizedBox(width: 24),
                                  SizedBox(width: 360, child: summary),
                                ],
                              )
                            : Column(children: [list, summary]),
                      ),
                    ],
                  );
                },
              ),
      );
    },
  );
}

class _CartTile extends StatelessWidget {
  const _CartTile({required this.line, required this.store});
  final CartLine line;
  final BookStore store;

  @override
  Widget build(BuildContext context) {
    final book = line.book;
    return BvCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => BookActions.openDetails(context, book),
            child: SizedBox(
              width: 64,
              height: 96,
              child: CoverImage(book: book, radius: 8),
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
                const SizedBox(height: 4),
                Text(
                  '${usd(book.price)} each',
                  style: const TextStyle(fontSize: 12.5),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _StepButton(
                      icon: Icons.remove_rounded,
                      tooltip: 'One copy less',
                      onPressed: () {
                        if (line.quantity == 1) {
                          _remove(context);
                        } else {
                          _change(context, line.quantity - 1);
                        }
                      },
                    ),
                    SizedBox(
                      width: 40,
                      child: Text(
                        '${line.quantity}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    _StepButton(
                      icon: Icons.add_rounded,
                      tooltip: 'One more copy',
                      onPressed: () {
                        if (line.quantity >= BookStore.maxCopies) {
                          showMessage(
                            context,
                            'You can order up to ${BookStore.maxCopies} copies of one book.',
                            icon: Icons.info_rounded,
                          );
                        } else {
                          _change(context, line.quantity + 1);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                usd(line.total),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: BvColors.navy,
                ),
              ),
              const SizedBox(height: 18),
              IconButton(
                tooltip: 'Remove from cart',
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
    );
  }

  Future<void> _change(BuildContext context, int quantity) async {
    try {
      await store.setQuantity(line.book, quantity);
    } catch (error) {
      if (context.mounted) {
        showMessage(context, 'Unable to update cart. $error');
      }
    }
  }

  Future<void> _remove(BuildContext context) async {
    final confirmed = await confirmAction(
      context,
      title: 'Remove from cart?',
      message: '“${line.book.title}” will be removed from your cart.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await store.removeFromCart(line.book);
    } catch (error) {
      if (context.mounted) {
        showMessage(context, 'Unable to remove item. $error');
      }
      return;
    }
    if (!context.mounted) return;
    showMessage(
      context,
      'Removed “${line.book.title}” from your cart.',
      icon: Icons.remove_shopping_cart_outlined,
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => IconButton.outlined(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      side: const BorderSide(color: BvColors.border),
      minimumSize: const Size(36, 36),
      fixedSize: const Size(36, 36),
      padding: EdgeInsets.zero,
    ),
    icon: Icon(icon, size: 18),
  );
}

/// Subtotal, delivery and total. Also used on the checkout page.
class CartSummary extends StatelessWidget {
  const CartSummary({
    required this.store,
    this.showCheckoutButton = false,
    super.key,
  });
  final BookStore store;
  final bool showCheckoutButton;

  @override
  Widget build(BuildContext context) {
    final missingForFree = BookStore.freeDeliveryFrom - store.cartSubtotal;
    return BvCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Order summary', style: BvText.section),
          const SizedBox(height: 14),
          _SummaryRow(label: 'Items', value: '${store.cartCount}'),
          _SummaryRow(label: 'Subtotal', value: usd(store.cartSubtotal)),
          _SummaryRow(
            label: 'Delivery',
            value: store.deliveryCharge == 0
                ? 'Free'
                : usd(store.deliveryCharge),
          ),
          Text(
            missingForFree > 0
                ? 'Add ${usd(missingForFree)} more for free delivery.'
                : 'You qualify for free delivery.',
            style: const TextStyle(
              color: BvColors.success,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Divider(height: 26),
          _SummaryRow(label: 'Total', value: usd(store.cartTotal), bold: true),
          if (showCheckoutButton) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: store.cartBusy || store.cartLines.isEmpty
                  ? null
                  : () => Navigator.pushNamed(context, '/checkout'),
              icon: const Icon(Icons.lock_outline_rounded),
              label: const Text('Proceed to Checkout'),
            ),
          ],
          const SizedBox(height: 12),
          const InfoNote(
            text:
                'Demo store: prices are in US dollars and no real payment is taken.',
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });
  final String label;
  final String value;
  final bool bold;
  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: bold ? 18 : 14.5,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      color: bold ? BvColors.navy : BvColors.ink,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
