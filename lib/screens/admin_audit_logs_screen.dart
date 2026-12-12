import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/book_store.dart';

class AdminAuditLogsScreen extends StatefulWidget {
  const AdminAuditLogsScreen({super.key});

  @override
  State<AdminAuditLogsScreen> createState() => _AdminAuditLogsScreenState();
}

class _AdminAuditLogsScreenState extends State<AdminAuditLogsScreen> {
  List<Map<String, dynamic>> _logs = [];

  bool _loading = true;
  String? _error;

  int _offset = 0;
  static const _limit = 30;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final logs = await context.read<BookStore>().adminApi.getAdminAuditLogs(
        offset: _offset,
        limit: _limit,
      );

      if (!mounted) return;

      setState(() {
        _logs = logs;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  String _formatAction(dynamic action) {
    return (action ?? 'Unknown action')
        .toString()
        .replaceAll('_', ' ')
        .toUpperCase();
  }

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');

    if (date == null) return 'Unknown date';

    return date.toLocal().toString().split('.').first;
  }

  String _formatDetails(dynamic details) {
    if (details == null) return 'No additional details.';

    try {
      return const JsonEncoder.withIndent('  ').convert(details);
    } catch (_) {
      return details.toString();
    }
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
        title: const Text('Audit Logs'),
        actions: [
          IconButton(
            tooltip: 'Refresh audit logs',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Administrator Activity History',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(child: Text(_error!))
                : _logs.isEmpty
                ? const Center(
                    child: Text('No administrator activities recorded yet.'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _logs.length,
                    itemBuilder: (context, index) {
                      final log = _logs[index];

                      return Card(
                        child: ExpansionTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.history),
                          ),
                          title: Text(_formatAction(log['action'])),
                          subtitle: Text(
                            '${log['entity_type']}'
                            ' | ${_formatDate(log['created_at'])}',
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Log ID: ${log['id']}'),
                                  Text(
                                    'Administrator ID: '
                                    '${log['admin_user_id']}',
                                  ),
                                  Text('Entity ID: ${log['entity_id']}'),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Activity Details',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  SelectableText(
                                    _formatDetails(log['details']),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _loading || _offset == 0
                      ? null
                      : () {
                          _offset -= _limit;
                          _load();
                        },
                ),
                Text('Page ${(_offset ~/ _limit) + 1}'),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _loading || _logs.length < _limit
                      ? null
                      : () {
                          _offset += _limit;
                          _load();
                        },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
