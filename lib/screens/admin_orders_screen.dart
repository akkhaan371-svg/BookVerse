import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/book_store.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});
  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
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

  String _money(dynamic value) =>
      '\$${(value as num? ?? 0).toStringAsFixed(2)}';

  Future<void> _load({int offset = 0}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await context.read<BookStore>().adminApi.getAdminOrders(
        query: _search.text,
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
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _details(Map<String, dynamic> row) async {
    if (_busy) return;
    final api = context.read<BookStore>().adminApi;
    setState(() => _busy = true);
    try {
      final order = await api.getAdminOrder((row['id'] as num).toInt());
      if (!mounted) return;
      final items = order['items'] as List? ?? [];
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('${order['orderNumber']}'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final key in [
                    'customerName',
                    'email',
                    'phone',
                    'address',
                    'city',
                    'country',
                    'placedOn',
                    'paymentMethod',
                    'status',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('$key: ${order[key] ?? ''}'),
                    ),
                  const Divider(),
                  for (final item in items)
                    Text(
                      '${item['title']} x ${item['quantity']} - ${_money(item['price'])} each',
                    ),
                  const Divider(),
                  Text('Subtotal: ${_money(order['subtotal'])}'),
                  Text('Delivery: ${_money(order['delivery'])}'),
                  Text('Total: ${_money(order['total'])}'),
                  const Text('Demo order only. No real shipment or payment.'),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _update(Map<String, dynamic> row) async {
    if (_busy) return;
    final choices = _next[row['status_code']] ?? const <String>[];
    if (choices.isEmpty) return;
    setState(() => _busy = true);
    var changed = false;
    try {
      final selected = await showDialog<String>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: const Text('Choose new demo order status'),
          children: [
            for (final status in choices)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, status),
                child: Text(_labels[status]!),
              ),
          ],
        ),
      );
      if (!mounted || selected == null) return;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirm status change'),
          content: Text(
            'Change order ${row['orderNumber']} to ${_labels[selected]}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Back'),
            ),
            ElevatedButton(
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Order status updated.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (mounted && changed) await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (!context.watch<BookStore>().isAdmin) {
      return const Scaffold(
        body: Center(child: Text('Administrator access required.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Orders'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _busy ? null : () => _load(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _search,
                  enabled: !_busy,
                  onSubmitted: (_) => _load(),
                  decoration: InputDecoration(
                    labelText: 'Search order number or customer',
                    suffixIcon: IconButton(
                      onPressed: _busy ? null : () => _load(),
                      icon: const Icon(Icons.search),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButton<String>(
                  value: _status,
                  isExpanded: true,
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
          if (_error != null)
            Padding(padding: const EdgeInsets.all(12), child: Text(_error!)),
          Expanded(
            child: _orders.isEmpty && !_busy
                ? const Center(child: Text('No orders found.'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _orders.length,
                    itemBuilder: (context, index) {
                      final row = _orders[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${row['orderNumber']}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${row['customerName']} - ${_money(row['total'])}',
                              ),
                              Text(
                                '${row['status']} | ${row['paymentMethod']}',
                              ),
                              Wrap(
                                spacing: 8,
                                children: [
                                  TextButton(
                                    onPressed: _busy
                                        ? null
                                        : () => _details(row),
                                    child: const Text('View details'),
                                  ),
                                  TextButton(
                                    onPressed:
                                        _busy ||
                                            (_next[row['status_code']] ?? [])
                                                .isEmpty
                                        ? null
                                        : () => _update(row),
                                    child: const Text('Update status'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: _busy || _offset == 0
                    ? null
                    : () => _load(offset: _offset - _limit),
                child: const Text('Previous'),
              ),
              Text('Page ${_offset ~/ _limit + 1}'),
              TextButton(
                onPressed: _busy || _orders.length < _limit
                    ? null
                    : () => _load(offset: _offset + _limit),
                child: const Text('Next'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
