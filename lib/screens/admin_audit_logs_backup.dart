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
  static const Color _navy = Color(0xFF142541);
  static const Color _gold = Color(0xFFB28B35);
  static const Color _muted = Color(0xFF778195);
  static const Color _background = Color(0xFFFAF8F1);

  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _logs = [];

  bool _loading = true;
  String? _error;

  String _searchQuery = '';
  String _selectedAction = 'All activities';

  bool _showAll = false;

  int _offset = 0;
  static const int _limit = 30;
  static const int _initialLimit = 6;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;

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

    final local = date.toLocal();

    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';

    return '${local.day.toString().padLeft(2, '0')} '
        '${_month(local.month)} ${local.year} · '
        '$hour:$minute $period';
  }

  String _month(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return months[month - 1];
  }

  String _formatDetails(dynamic details) {
    if (details == null) return 'No additional details.';

    try {
      dynamic decoded = details;

      if (details is String) {
        try {
          decoded = jsonDecode(details);
        } catch (_) {
          return details;
        }
      }

      return const JsonEncoder.withIndent('  ').convert(decoded);
    } catch (_) {
      return details.toString();
    }
  }

  String _safeValue(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) {
      return 'Not available';
    }
    return value.toString();
  }

  IconData _actionIcon(String action) {
    final value = action.toLowerCase();

    if (value.contains('create') || value.contains('add')) {
      return Icons.add_circle_outline;
    }
    if (value.contains('delete') || value.contains('remove')) {
      return Icons.delete_outline;
    }
    if (value.contains('update') || value.contains('edit')) {
      return Icons.edit_outlined;
    }
    if (value.contains('login')) {
      return Icons.login;
    }
    if (value.contains('logout')) {
      return Icons.logout;
    }
    if (value.contains('order')) {
      return Icons.shopping_bag_outlined;
    }
    if (value.contains('book')) {
      return Icons.menu_book_outlined;
    }
    if (value.contains('user')) {
      return Icons.people_outline;
    }
    return Icons.history;
  }

  Color _actionColor(String action) {
    final value = action.toLowerCase();

    if (value.contains('delete') || value.contains('remove')) {
      return const Color(0xFFC03945);
    }
    if (value.contains('create') || value.contains('add')) {
      return const Color(0xFF18865C);
    }
    if (value.contains('update') || value.contains('edit')) {
      return const Color(0xFF2866B1);
    }

    return _gold;
  }

  List<String> get _actionTypes {
    final actions = _logs
        .map((log) => _formatAction(log['action']))
        .toSet()
        .toList();

    actions.sort();

    return ['All activities', ...actions];
  }

  List<Map<String, dynamic>> get _filteredLogs {
    final query = _searchQuery.trim().toLowerCase();

    return _logs.where((log) {
      final action = _formatAction(log['action']);
      final entity = _safeValue(log['entity_type']);
      final adminId = _safeValue(log['admin_user_id']);
      final entityId = _safeValue(log['entity_id']);

      final matchesSearch =
          query.isEmpty ||
          action.toLowerCase().contains(query) ||
          entity.toLowerCase().contains(query) ||
          adminId.toLowerCase().contains(query) ||
          entityId.toLowerCase().contains(query);

      final matchesAction =
          _selectedAction == 'All activities' || action == _selectedAction;

      return matchesSearch && matchesAction;
    }).toList();
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: const Color(0xFFEAE7DD)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: const Color(0xFFEAF0FF),
              child: Icon(icon, color: _navy, size: 21),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    title,
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _informationRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              _safeValue(value),
              style: const TextStyle(
                color: _navy,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _logCard(Map<String, dynamic> log) {
    final action = _formatAction(log['action']);
    final color = _actionColor(action);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 11),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: Color(0xFFEAE7DD)),
      ),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.11),
          child: Icon(_actionIcon(action), color: color, size: 21),
        ),
        title: Text(
          action,
          style: const TextStyle(
            color: _navy,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '${_safeValue(log['entity_type'])}  ·  '
            '${_formatDate(log['created_at'])}',
            style: const TextStyle(color: _muted, fontSize: 11),
          ),
        ),
        trailing: const Icon(Icons.keyboard_arrow_down_rounded, color: _muted),
        children: [
          const Divider(height: 18),

          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'ACTIVITY INFORMATION',
              style: TextStyle(
                color: _navy,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.7,
              ),
            ),
          ),

          const SizedBox(height: 14),

          _informationRow('Log ID', log['id']),
          _informationRow('Administrator ID', log['admin_user_id']),
          _informationRow('Action', action),
          _informationRow('Entity type', log['entity_type']),
          _informationRow('Entity ID', log['entity_id']),
          _informationRow('Date and time', _formatDate(log['created_at'])),

          const SizedBox(height: 7),

          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'ACTIVITY DETAILS',
              style: TextStyle(
                color: _navy,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.7,
              ),
            ),
          ),

          const SizedBox(height: 9),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F6F9),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: const Color(0xFFE5E8EF)),
            ),
            child: SelectableText(
              _formatDetails(log['details']),
              style: const TextStyle(
                fontSize: 12,
                height: 1.6,
                color: _navy,
                fontFamily: 'monospace',
              ),
            ),
          ),

          const SizedBox(height: 9),

          Row(
            children: [
              const Icon(Icons.verified_user_outlined, size: 15, color: _muted),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Read-only audit record',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
              ),
              IconButton(
                tooltip: 'Copy activity details',
                onPressed: () {
                  final details = _formatDetails(log['details']);

                  // Clipboard support is provided by Flutter.
                  // This button is intentionally omitted until
                  // a clipboard implementation is added.
                },
                icon: const Icon(Icons.info_outline, size: 18, color: _muted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String message,
    Widget? action,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 55, color: _muted),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: _navy,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: _muted),
            ),
            if (action != null) ...[const SizedBox(height: 16), action],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<BookStore>();

    if (!store.isAdmin) {
      return const Scaffold(
        body: Center(child: Text('Administrator access required.')),
      );
    }

    final filtered = _filteredLogs;

    final visibleLogs = _showAll
        ? filtered
        : filtered.take(_initialLimit).toList();

    final actionCounts = _logs
        .map((log) => _formatAction(log['action']))
        .toSet()
        .length;

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: _navy,
        elevation: 0,
        title: const Text(
          'Audit Logs',
          style: TextStyle(
            color: _navy,
            fontWeight: FontWeight.bold,
            fontSize: 21,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh audit logs',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: _navy))
                : _error != null
                ? _emptyState(
                    icon: Icons.cloud_off_outlined,
                    title: 'Unable to load audit logs',
                    message: _error!,
                    action: ElevatedButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try Again'),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 25),
                      children: [
                        const Text(
                          'Administrator Activity History',
                          style: TextStyle(
                            color: _navy,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 5),

                        const Text(
                          'Monitor and review administrative actions '
                          'performed in BookVerse.',
                          style: TextStyle(color: _muted, fontSize: 12),
                        ),

                        const SizedBox(height: 17),

                        Row(
                          children: [
                            _statCard(
                              title: 'Loaded Records',
                              value: '${_logs.length}',
                              icon: Icons.history,
                            ),
                            const SizedBox(width: 11),
                            _statCard(
                              title: 'Action Types',
                              value: '$actionCounts',
                              icon: Icons.category_outlined,
                            ),
                          ],
                        ),

                        const SizedBox(height: 25),

                        const Text(
                          'Activity Records',
                          style: TextStyle(
                            color: _navy,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        TextField(
                          controller: _searchController,
                          onChanged: (value) {
                            setState(() {
                              _searchQuery = value;
                              _showAll = false;
                            });
                          },
                          decoration: InputDecoration(
                            hintText: 'Search action, entity or ID...',
                            hintStyle: const TextStyle(
                              color: _muted,
                              fontSize: 12,
                            ),
                            prefixIcon: const Icon(Icons.search, color: _navy),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Clear search',
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {
                                        _searchQuery = '';
                                        _showAll = false;
                                      });
                                    },
                                    icon: const Icon(Icons.close),
                                  )
                                : null,
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(13),
                              borderSide: const BorderSide(
                                color: Color(0xFFE5E1D8),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(13),
                              borderSide: const BorderSide(
                                color: Color(0xFFE5E1D8),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(13),
                              borderSide: const BorderSide(
                                color: _navy,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        DropdownButtonFormField<String>(
                          initialValue: _selectedAction,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Filter activity type',
                            prefixIcon: const Icon(
                              Icons.filter_list,
                              color: _navy,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          items: _actionTypes.map((action) {
                            return DropdownMenuItem<String>(
                              value: action,
                              child: Text(
                                action,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13),
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value == null) return;

                            setState(() {
                              _selectedAction = value;
                              _showAll = false;
                            });
                          },
                        ),

                        const SizedBox(height: 17),

                        if (_logs.isEmpty)
                          _emptyState(
                            icon: Icons.history,
                            title: 'No activities recorded',
                            message:
                                'Administrator activities will appear here.',
                          )
                        else if (filtered.isEmpty)
                          _emptyState(
                            icon: Icons.search_off,
                            title: 'No matching activities',
                            message: 'Try changing your search or filter.',
                            action: TextButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                  _selectedAction = 'All activities';
                                });
                              },
                              child: const Text('Clear Filters'),
                            ),
                          )
                        else ...[
                          Row(
                            children: [
                              Text(
                                'Showing ${visibleLogs.length} '
                                'of ${filtered.length} records',
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              const Icon(
                                Icons.lock_outline,
                                size: 14,
                                color: _muted,
                              ),
                              const SizedBox(width: 5),
                              const Text(
                                'Read only',
                                style: TextStyle(color: _muted, fontSize: 11),
                              ),
                            ],
                          ),

                          const SizedBox(height: 10),

                          ...visibleLogs.map(_logCard),

                          if (filtered.length > _initialLimit)
                            Center(
                              child: TextButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _showAll = !_showAll;
                                  });
                                },
                                icon: Icon(
                                  _showAll
                                      ? Icons.expand_less
                                      : Icons.expand_more,
                                ),
                                label: Text(
                                  _showAll
                                      ? 'Show Less'
                                      : 'See All ${filtered.length} Activities',
                                  style: const TextStyle(
                                    color: _navy,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
          ),

          // Backend pagination
          if (!_loading && _error == null && _logs.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFEAE7DD))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Previous page',
                    onPressed: _offset == 0
                        ? null
                        : () {
                            setState(() {
                              _offset -= _limit;
                              _showAll = false;
                            });
                            _load();
                          },
                    icon: const Icon(Icons.chevron_left, color: _navy),
                  ),

                  Text(
                    'Page ${(_offset ~/ _limit) + 1}',
                    style: const TextStyle(
                      color: _navy,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  IconButton(
                    tooltip: 'Next page',
                    onPressed: _logs.length < _limit
                        ? null
                        : () {
                            setState(() {
                              _offset += _limit;
                              _showAll = false;
                            });
                            _load();
                          },
                    icon: const Icon(Icons.chevron_right, color: _navy),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
