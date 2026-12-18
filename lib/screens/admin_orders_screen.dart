import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../providers/book_store.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  static const _navy = Color(0xFF142542);
  static const _gold = Color(0xFFC6A34A);
  static const _background = Color(0xFFF7F8FC);
  static const _muted = Color(0xFF718096);

  final _search = TextEditingController();

  static const _labels = <String, String>{
    '': 'All statuses',
    'demo_order_placed': 'Demo order placed',
    'confirmed': 'Confirmed',
    'processing': 'Processing',
    'shipped': 'Shipped',
    'delivered': 'Delivered',
    'cancelled': 'Cancelled',
  };

  static const _next = <String, List<String>>{
    'demo_order_placed': ['confirmed', 'cancelled'],
    'confirmed': ['processing', 'cancelled'],
    'processing': ['shipped', 'cancelled'],
    'shipped': ['delivered'],
  };

  List<Map<String, dynamic>> _orders = [];

  String _status = '';
  String? _error;

  bool _busy = false;

  int _offset = 0;

  static const _limit = 30;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  // All displayed order amounts use the application's PKR formatter.
  String _money(dynamic value) {
    final amount = value is num
        ? value
        : num.tryParse(value?.toString() ?? '') ?? 0;

    return pkr(amount);
  }

  String _statusLabel(Map<String, dynamic> order) {
    final code = order['status_code']?.toString() ?? '';

    return _labels[code] ?? order['status']?.toString() ?? 'Unknown';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'confirmed':
      case 'delivered':
        return const Color(0xFF18865C);

      case 'processing':
      case 'shipped':
        return const Color(0xFF2866B1);

      case 'cancelled':
        return const Color(0xFFC03945);

      case 'demo_order_placed':
        return const Color(0xFFAC781D);

      default:
        return _muted;
    }
  }

  Future<void> _load({int offset = 0}) async {
    if (_busy) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final data = await context.read<BookStore>().adminApi.getAdminOrders(
        query: _search.text.trim(),
        status: _status,
        offset: offset,
        limit: _limit,
      );

      if (!mounted) return;

      setState(() {
        _orders = data;
        _offset = offset;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  // ------------------------------------------------------------
  // ORDER DETAILS
  // ------------------------------------------------------------

  Future<void> _details(Map<String, dynamic> row) async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      final order = await context.read<BookStore>().adminApi.getAdminOrder(
        (row['id'] as num).toInt(),
      );

      if (!mounted) return;

      final items = order['items'] as List? ?? [];

      setState(() => _busy = false);

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog(
          insetPadding: const EdgeInsets.all(20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620, maxHeight: 750),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Dialog heading
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 22, 16, 16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF0F8),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.receipt_long_rounded,
                          color: _navy,
                          size: 25,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Order Details',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: _navy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${order['orderNumber'] ?? 'Order'}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: _navy,
                              ),
                            ),
                          ],
                        ),
                      ),

                      IconButton(
                        tooltip: 'Close details',
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close),
                      ),
                      IconButton(
                        tooltip: 'Close details',
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1),

                // Scrollable details
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Status
                        Row(
                          children: [
                            const Text(
                              'Order status',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: _navy,
                              ),
                            ),
                            const Spacer(),
                            _statusChip(
                              order['status_code']?.toString() ?? '',
                              order['status']?.toString() ?? '',
                            ),
                          ],
                        ),

                        const SizedBox(height: 22),

                        _sectionTitle(
                          'Customer Information',
                          Icons.person_outline_rounded,
                        ),

                        _detailCard([
                          _detailRow(
                            Icons.person_outline,
                            'Customer name',
                            order['customerName'],
                          ),
                          _detailRow(
                            Icons.email_outlined,
                            'Email address',
                            order['email'],
                          ),
                          _detailRow(
                            Icons.phone_outlined,
                            'Phone number',
                            order['phone'],
                          ),
                        ]),

                        const SizedBox(height: 20),

                        _sectionTitle(
                          'Delivery Address',
                          Icons.location_on_outlined,
                        ),

                        _detailCard([
                          _detailRow(
                            Icons.home_outlined,
                            'Street address',
                            order['address'],
                          ),
                          _detailRow(
                            Icons.location_city_outlined,
                            'City',
                            order['city'],
                          ),
                          _detailRow(
                            Icons.public_outlined,
                            'Country',
                            order['country'],
                          ),
                        ]),

                        const SizedBox(height: 20),

                        _sectionTitle(
                          'Order Information',
                          Icons.shopping_bag_outlined,
                        ),

                        _detailCard([
                          _detailRow(
                            Icons.calendar_today_outlined,
                            'Order date',
                            _dateLabel(order['placedOn']),
                          ),
                          _detailRow(
                            Icons.payment_outlined,
                            'Payment method',
                            order['paymentMethod'],
                          ),
                        ]),

                        const SizedBox(height: 20),

                        _sectionTitle('Items Ordered', Icons.menu_book_rounded),

                        _detailCard([
                          if (items.isEmpty)
                            const Text(
                              'No order items available.',
                              style: TextStyle(color: _muted),
                            ),

                          for (final item in items) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 42,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEAF0F8),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.menu_book_rounded,
                                      color: _navy,
                                    ),
                                  ),

                                  const SizedBox(width: 12),

                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${item['title'] ?? 'Book'}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: _navy,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          'Quantity: ${item['quantity'] ?? 0}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: _muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  Text(
                                    _money(
                                      (item['price'] as num? ?? 0) *
                                          (item['quantity'] as num? ?? 0),
                                    ),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: _navy,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (item != items.last) const Divider(height: 1),
                          ],
                        ]),

                        const SizedBox(height: 20),

                        _sectionTitle(
                          'Payment Summary',
                          Icons.account_balance_wallet_outlined,
                        ),

                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F4F9),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              _priceRow('Subtotal', _money(order['subtotal'])),
                              const SizedBox(height: 12),
                              _priceRow(
                                'Delivery charges',
                                _money(order['delivery']),
                              ),
                              const Divider(height: 25),
                              _priceRow(
                                'Total amount',
                                _money(order['total']),
                                bold: true,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF5DF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: Color(0xFF936A1E),
                                size: 20,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Demo order only. No real shipment or payment is processed.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.5,
                                    color: Color(0xFF76571B),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const Divider(height: 1),

                Padding(
                  padding: const EdgeInsets.all(14),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: _navy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Close Details'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to load order details: $e')),
        );
      }
    } finally {
      if (mounted && _busy) {
        setState(() => _busy = false);
      }
    }
  }

  // ------------------------------------------------------------
  // UPDATE ORDER STATUS
  // ------------------------------------------------------------

  Future<void> _update(Map<String, dynamic> row) async {
    if (_busy) return;

    final code = row['status_code']?.toString() ?? '';
    final choices = _next[code] ?? const <String>[];

    if (choices.isEmpty) return;

    setState(() => _busy = true);

    var changed = false;

    try {
      final selected = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Update Order Status'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Choose the next status for order ${row['orderNumber']}.'),
              const SizedBox(height: 15),
              for (final status in choices)
                ListTile(
                  leading: Icon(
                    Icons.radio_button_unchecked,
                    color: _statusColor(status),
                  ),
                  title: Text(_labels[status]!),
                  onTap: () => Navigator.pop(ctx, status),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );

      if (!mounted || selected == null) return;

      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirm Status Change'),
          content: Text('Change this order to "${_labels[selected]}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Go Back'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      );

      if (!mounted || confirm != true) return;

      await context.read<BookStore>().adminApi.updateAdminOrderStatus(
        (row['id'] as num).toInt(),
        selected,
      );

      changed = true;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order status changed to ${_labels[selected]}.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }

    if (mounted && changed) {
      await _load(offset: _offset);
    }
  }

  // ------------------------------------------------------------
  // REUSABLE UI COMPONENTS
  // ------------------------------------------------------------

  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: _gold, size: 20),
          const SizedBox(width: 9),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: _navy,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailCard(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE7EAF0)),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(children: children),
    );
  }

  Widget _detailRow(IconData icon, String label, dynamic value) {
    final text = value?.toString().trim() ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _muted, size: 19),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
                const SizedBox(height: 3),
                Text(
                  text.isEmpty ? 'Not provided' : text,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _navy,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _priceRow(String label, String amount, {bool bold = false}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: bold ? _navy : _muted,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              fontSize: bold ? 15 : 13,
            ),
          ),
        ),
        Text(
          amount,
          style: TextStyle(
            color: _navy,
            fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
            fontSize: bold ? 17 : 13,
          ),
        ),
      ],
    );
  }

  Widget _statusChip(String code, String fallback) {
    final color = _statusColor(code);

    final label = _labels[code] ?? (fallback.isNotEmpty ? fallback : 'Unknown');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  String _dateLabel(dynamic value) {
    if (value == null) return 'Not provided';

    final date = DateTime.tryParse(value.toString());

    return date == null ? value.toString() : dateTimeLabel(date.toLocal());
  }

  Widget _orderCard(Map<String, dynamic> row) {
    final code = row['status_code']?.toString() ?? '';

    final status = _statusLabel(row);

    final canUpdate = (_next[code] ?? []).isNotEmpty;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 13),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE8EBF1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Order ID and status
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ORDER NUMBER',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      SelectableText(
                        '${row['orderNumber'] ?? 'N/A'}',
                        style: const TextStyle(
                          color: _navy,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                _statusChip(code, status),
              ],
            ),

            const Divider(height: 25),

            // Customer and amount
            Row(
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor: const Color(0xFFEAF0F8),
                  child: Text(
                    (row['customerName']?.toString().isNotEmpty == true)
                        ? row['customerName'].toString()[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: _navy,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(width: 11),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${row['customerName'] ?? 'Unknown customer'}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _navy,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${row['paymentMethod'] ?? 'Payment not specified'}',
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'ORDER TOTAL',
                      style: TextStyle(
                        fontSize: 9,
                        color: _muted,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _money(row['total']),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: _navy,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : () => _details(row),
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('View Details'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _navy,
                      side: const BorderSide(color: Color(0xFFD9DFE9)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: FilledButton.icon(
                    onPressed: _busy || !canUpdate ? null : () => _update(row),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Update Status'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _navy,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFE5E8EE),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // MAIN SCREEN
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (!context.watch<BookStore>().isAdmin) {
      return const Scaffold(
        body: Center(child: Text('Administrator access required.')),
      );
    }

    return Scaffold(
      backgroundColor: _background,

      appBar: AppBar(
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Manage Orders',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh orders',
            onPressed: _busy ? null : () => _load(),
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: Column(
        children: [
          // Search and filters
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(17),
            color: Colors.white,
            child: Column(
              children: [
                TextField(
                  controller: _search,
                  enabled: !_busy,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _load(),
                  decoration: InputDecoration(
                    hintText: 'Search order number or customer',
                    prefixIcon: const Icon(Icons.search_rounded, color: _muted),
                    suffixIcon: IconButton(
                      tooltip: 'Search orders',
                      onPressed: _busy ? null : () => _load(),
                      icon: const Icon(Icons.arrow_forward_rounded),
                    ),
                    filled: true,
                    fillColor: _background,
                    contentPadding: const EdgeInsets.symmetric(vertical: 15),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE5E8EF)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: _gold, width: 1.5),
                    ),
                  ),
                ),

                const SizedBox(height: 13),

                DropdownButtonFormField<String>(
                  initialValue: _status,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Filter by order status',
                    prefixIcon: const Icon(
                      Icons.filter_list_rounded,
                      color: _navy,
                    ),
                    filled: true,
                    fillColor: _background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE5E8EF)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE5E8EF)),
                    ),
                  ),
                  items: [
                    for (final entry in _labels.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                  ],
                  onChanged: _busy
                      ? null
                      : (value) {
                          setState(() => _status = value ?? '');
                          _load();
                        },
                ),
              ],
            ),
          ),

          if (_busy) const LinearProgressIndicator(),

          // Page heading
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Order Management',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Review customer orders and manage their status.',
                        style: TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh list',
                  onPressed: _busy ? null : () => _load(),
                  icon: const Icon(Icons.sync_rounded, color: _navy),
                ),
              ],
            ),
          ),

          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Material(
                color: const Color(0xFFFFEEEE),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                      TextButton(
                        onPressed: _busy ? null : () => _load(),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Orders list
          Expanded(
            child: _orders.isEmpty && !_busy
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(22),
                          decoration: const BoxDecoration(
                            color: Color(0xFFEAF0F8),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.receipt_long_outlined,
                            size: 42,
                            color: _navy,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No orders found',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _navy,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Try changing your search or status filter.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _muted),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: () {
                            _search.clear();
                            setState(() => _status = '');
                            _load();
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Reset Filters'),
                        ),
                      ],
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final horizontalPadding = constraints.maxWidth > 850
                          ? 28.0
                          : 16.0;

                      return ListView.builder(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          5,
                          horizontalPadding,
                          18,
                        ),
                        itemCount: _orders.length,
                        itemBuilder: (context, index) {
                          return _orderCard(_orders[index]);
                        },
                      );
                    },
                  ),
          ),

          // Pagination
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE8EBF1))),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Previous page',
                    onPressed: _busy || _offset == 0
                        ? null
                        : () => _load(offset: _offset - _limit),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),

                  Text(
                    'Page ${_offset ~/ _limit + 1}',
                    style: const TextStyle(
                      color: _navy,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  IconButton(
                    tooltip: 'Next page',
                    onPressed: _busy || _orders.length < _limit
                        ? null
                        : () => _load(offset: _offset + _limit),
                    icon: const Icon(Icons.chevron_right_rounded),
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
