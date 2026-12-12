import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/format.dart';
import '../models/order.dart';
import '../providers/book_store.dart';
import '../widgets/book_card.dart';
import '../widgets/bookverse_widgets.dart';
import 'cart_screen.dart';
import 'login_screen.dart';

/// Demo checkout: collects delivery details and a payment choice, then saves
/// a demo order. No card numbers, CVVs or bank details are ever collected.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  // (name, description, icon) for each demo payment method.
  static const List<(String, String, IconData)> paymentMethods = [
    (
      'Cash on Delivery',
      'Pay the courier in cash when your books arrive.',
      Icons.payments_outlined,
    ),
    (
      'Card on Delivery (Demo)',
      'Pay by card to the courier. No card details are collected in this app.',
      Icons.credit_card_rounded,
    ),
    (
      'Bank Transfer (Demo)',
      'Shown for practice only — no bank details are collected or shown.',
      Icons.account_balance_outlined,
    ),
  ];

  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  final city = TextEditingController();
  final country = TextEditingController();
  String paymentMethod = paymentMethods.first.$1;
  bool placing = false;
  BookOrder? placedOrder;

  @override
  void initState() {
    super.initState();
    // Pre-fill the reader's name and email from their account.
    final user = context.read<BookStore>().currentUser;
    name.text = user?.name ?? '';
    email.text = user?.email ?? '';
  }

  @override
  void dispose() {
    for (final controller in [name, email, phone, address, city, country]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Consumer<BookStore>(
    builder: (context, store, child) {
      final order = placedOrder;
      if (order != null) return _OrderPlacedView(order: order);
      final lines = store.cartLines;
      if (lines.isEmpty) {
        return Scaffold(
          appBar: AppBar(title: const Text('Checkout')),
          body: EmptyState(
            icon: Icons.shopping_bag_outlined,
            title: 'Your cart is empty',
            message: 'Add a book to your cart before checking out.',
            actionLabel: 'Browse books',
            onAction: () => BookActions.goToTab(context, 1),
          ),
        );
      }
      return Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            final form = _buildForm();
            final summary = Column(
              children: [
                _OrderItems(lines: lines),
                const SizedBox(height: 16),
                CartSummary(store: store),
              ],
            );
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              children: [
                PageBody(
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: form),
                            const SizedBox(width: 24),
                            SizedBox(width: 380, child: summary),
                          ],
                        )
                      : Column(
                          children: [form, const SizedBox(height: 16), summary],
                        ),
                ),
              ],
            );
          },
        ),
      );
    },
  );

  Widget _buildForm() => BvCard(
    padding: const EdgeInsets.all(22),
    child: Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Delivery details', style: BvText.section),
          const SizedBox(height: 16),
          _field(name, 'Full name', Icons.person_outline_rounded, (value) {
            return (value ?? '').trim().length < 2
                ? 'Please enter the full name.'
                : null;
          }),
          _field(email, 'Email address', Icons.alternate_email_rounded, (
            value,
          ) {
            final text = (value ?? '').trim();
            return emailPattern.hasMatch(text)
                ? null
                : 'Enter a valid email address.';
          }, keyboard: TextInputType.emailAddress),
          _field(phone, 'Phone number', Icons.phone_outlined, (value) {
            final text = (value ?? '').trim();
            final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
            if (!RegExp(r'^\+?[0-9 \-]+$').hasMatch(text) ||
                digits.length < 7 ||
                digits.length > 15) {
              return 'Enter a valid phone number (7–15 digits), e.g. +92 300 1234567.';
            }
            return null;
          }, keyboard: TextInputType.phone),
          _field(address, 'Delivery address', Icons.home_outlined, (value) {
            return (value ?? '').trim().length < 8
                ? 'Please enter the full street address.'
                : null;
          }, lines: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _field(city, 'City', Icons.location_city_outlined, (
                  value,
                ) {
                  return (value ?? '').trim().isEmpty ? 'Enter a city.' : null;
                }),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _field(country, 'Country', Icons.public_rounded, (
                  value,
                ) {
                  return (value ?? '').trim().isEmpty
                      ? 'Enter a country.'
                      : null;
                }),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text('Payment method', style: BvText.section),
          const SizedBox(height: 10),
          for (final method in paymentMethods) _paymentTile(method),
          const SizedBox(height: 6),
          const InfoNote(
            text:
                'Demo checkout: no money is charged, no card or bank details are collected, '
                'and nothing is shipped.',
            icon: Icons.shield_outlined,
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: placing ? null : _placeOrder,
            icon: placing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_circle_outline_rounded),
            label: Text(placing ? 'Placing demo order…' : 'Place demo order'),
          ),
        ],
      ),
    ),
  );

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon,
    String? Function(String?) validator, {
    TextInputType? keyboard,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: lines,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      validator: validator,
    ),
  );

  Widget _paymentTile((String, String, IconData) method) {
    final selected = paymentMethod == method.$1;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => paymentMethod = method.$1),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected
                ? BvColors.goldSoft.withValues(alpha: 0.5)
                : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? BvColors.gold : BvColors.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(method.$3, color: BvColors.navy),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      method.$1,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      method.$2,
                      style: const TextStyle(
                        color: BvColors.muted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? BvColors.navy : BvColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _placeOrder() async {
    if (placing) return;

    if (!formKey.currentState!.validate()) {
      showMessage(
        context,
        'Please fix the highlighted fields.',
        icon: Icons.error_outline_rounded,
      );
      return;
    }

    final store = context.read<BookStore>();
    setState(() => placing = true);

    try {
      final confirmed = await confirmAction(
        context,
        title: 'Place this demo order?',
        message:
            '${store.cartCount} item(s) - '
            '${usd(store.cartTotal)} - $paymentMethod. '
            'No real payment will be taken.',
        confirmLabel: 'Place order',
      );

      if (!confirmed || !mounted) return;

      final order = await store.placeOrder(
        name: name.text,
        email: email.text,
        phone: phone.text,
        address: address.text,
        city: city.text,
        country: country.text,
        paymentMethod: paymentMethod,
      );

      if (!mounted) return;

      if (order == null) {
        showMessage(
          context,
          'Unable to place order. Please try again.',
          icon: Icons.error_outline_rounded,
        );
        return;
      }

      setState(() => placedOrder = order);

      showMessage(
        context,
        'Demo order ${order.orderNumber} placed.',
        icon: Icons.celebration_rounded,
      );
    } catch (error) {
      if (!mounted) return;

      showMessage(context, error.toString(), icon: Icons.error_outline_rounded);
    } finally {
      if (mounted) {
        setState(() => placing = false);
      }
    }
  }
}

/// The books being ordered, shown above the totals.
class _OrderItems extends StatelessWidget {
  const _OrderItems({required this.lines});
  final List<CartLine> lines;
  @override
  Widget build(BuildContext context) => BvCard(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Your books',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 10),
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 38,
                  height: 57,
                  child: CoverImage(book: line.book, radius: 5),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${line.book.title} × ${line.quantity}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  usd(line.total),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

/// Confirmation page shown after the demo order is saved.
class _OrderPlacedView extends StatelessWidget {
  const _OrderPlacedView({required this.order});
  final BookOrder order;

  @override
  Widget build(BuildContext context) {
    final details = [
      ('Order number', order.orderNumber),
      ('Placed on', dateTimeLabel(order.placedOn)),
      ('Items', '${order.itemCount}'),
      ('Total', usd(order.total)),
      ('Payment', order.paymentMethod),
      (
        'Deliver to',
        '${order.customerName}, ${order.address}, ${order.city}, ${order.country}',
      ),
      ('Status', order.status),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order placed'),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          PageBody(
            maxWidth: 620,
            child: BvCard(
              padding: const EdgeInsets.all(26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: BvColors.success,
                    size: 64,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Demo order placed!',
                    textAlign: TextAlign.center,
                    style: BvText.title,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Thank you, ${order.customerName}. Your order is saved in My Orders.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: BvColors.muted),
                  ),
                  const SizedBox(height: 20),
                  for (final item in details)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 120,
                            child: Text(
                              item.$1,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Expanded(child: Text(item.$2)),
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                  const InfoNote(
                    text:
                        'This is a simulated purchase for a student project. No money has been '
                        'charged and no books will be shipped.',
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () =>
                        Navigator.pushReplacementNamed(context, '/orders'),
                    icon: const Icon(Icons.receipt_long_rounded),
                    label: const Text('View my orders'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => BookActions.goToTab(context, 1),
                    child: const Text('Continue browsing'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
