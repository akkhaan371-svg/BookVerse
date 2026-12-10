import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/format.dart';
import '../models/order.dart';
import '../providers/book_store.dart';
import '../widgets/book_card.dart';
import '../widgets/bookverse_widgets.dart';

/// All demo orders of the signed-in reader, newest first.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) => Consumer<BookStore>(
    builder: (context, store, child) {
      final orders = store.orders;
      return Scaffold(
        appBar: AppBar(title: const Text('My Orders')),
        body: orders.isEmpty
            ? EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No orders yet',
                message:
                    'When you place a demo order at checkout it will be listed here.',
                actionLabel: 'Browse books',
                onAction: () => BookActions.goToTab(context, 1),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                children: [
                  PageBody(
                    maxWidth: 860,
                    child: Column(
                      children: [
                        for (final order in orders) ...[
                          _OrderCard(order: order),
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

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final BookOrder order;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: ExpansionTile(
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      leading: const CircleAvatar(
        backgroundColor: BvColors.goldSoft,
        child: Icon(Icons.receipt_long_rounded, color: BvColors.navy),
      ),
      title: Text(
        order.orderNumber,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Text(
        '${dateTimeLabel(order.placedOn)} · ${order.itemCount} item(s) · ${usd(order.total)}',
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: BvColors.success.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          order.status,
          style: const TextStyle(
            color: BvColors.success,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: 8),
        for (final item in order.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(child: Text('${item.title} × ${item.quantity}')),
                Text(
                  usd(item.total),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        const SizedBox(height: 6),
        _line('Subtotal', usd(order.subtotal)),
        _line('Delivery', order.delivery == 0 ? 'Free' : usd(order.delivery)),
        _line('Total', usd(order.total)),
        const SizedBox(height: 10),
        _line(
          'Deliver to',
          '${order.customerName}\n${order.address}\n${order.city}, ${order.country}',
        ),
        _line('Contact', '${order.email} · ${order.phone}'),
        _line('Payment', order.paymentMethod),
        const SizedBox(height: 8),
        const InfoNote(
          text: 'Demo order: no payment was taken and nothing will be shipped.',
        ),
      ],
    ),
  );

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 96,
          child: Text(label, style: const TextStyle(color: BvColors.muted)),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
