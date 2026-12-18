import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/book_store.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _search = TextEditingController();

  List<Map<String, dynamic>> _users = [];

  bool _loading = true;
  bool _saving = false;
  String? _error;

  int _offset = 0;
  static const int _limit = 30;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final users = await context.read<BookStore>().adminApi.getAdminUsers(
        query: _search.text.trim(),
        offset: _offset,
        limit: _limit,
      );

      if (!mounted) return;

      setState(() {
        _users = users;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _editUser(Map<String, dynamic> user) async {
    final store = context.read<BookStore>();
    final userId = user['id'].toString();

    if (store.currentUser?.id.toString() == userId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You cannot modify your own administrator account.'),
        ),
      );
      return;
    }

    String role = user['role'] == 'admin' ? 'admin' : 'reader';
    bool active = user['is_active'] == true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: const Text(
            'Edit User Account',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user['name']?.toString() ?? 'Unknown user',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                user['email']?.toString() ?? '',
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 20),

              const Text(
                'Account role',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),

              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                items: const [
                  DropdownMenuItem(value: 'reader', child: Text('Reader')),
                  DropdownMenuItem(
                    value: 'admin',
                    child: Text('Administrator'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    updateDialog(() => role = value);
                  }
                },
              ),

              const SizedBox(height: 12),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Account active',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Allow this user to access BookVerse.'),
                value: active,
                onChanged: (value) {
                  updateDialog(() => active = value);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(dialogContext, true),
              icon: const Icon(Icons.save_outlined),
              label: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    if (role == user['role'] && active == user['is_active']) {
      return;
    }

    setState(() => _saving = true);

    try {
      await store.adminApi.updateAdminUser(
        userId,
        role: role,
        isActive: active,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User account updated successfully.')),
      );

      await _loadUsers();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to update user: $e')));
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _roleBadge(String role) {
    final isAdmin = role == 'admin';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isAdmin ? const Color(0xFFEDE7F6) : const Color(0xFFE3F2FD),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isAdmin ? 'Administrator' : 'Reader',
        style: TextStyle(
          color: isAdmin ? const Color(0xFF5E35B1) : const Color(0xFF1565C0),
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _statusBadge(bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.circle,
            size: 8,
            color: active ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
          ),
          const SizedBox(width: 6),
          Text(
            active ? 'Active' : 'Inactive',
            style: TextStyle(
              color: active ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTable(BookStore store) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(const Color(0xFFF1F3F8)),
          headingRowHeight: 54,
          dataRowMinHeight: 68,
          dataRowMaxHeight: 76,
          columnSpacing: 30,
          horizontalMargin: 20,
          columns: const [
            DataColumn(label: Text('ID')),
            DataColumn(label: Text('USER NAME')),
            DataColumn(label: Text('EMAIL ADDRESS')),
            DataColumn(label: Text('ROLE')),
            DataColumn(label: Text('ACCOUNT STATUS')),
            DataColumn(label: Text('ACTIONS')),
          ],
          rows: List.generate(_users.length, (index) {
            final user = _users[index];

            final id = user['id'].toString();
            final role = user['role']?.toString() ?? 'reader';
            final active = user['is_active'] == true;

            final ownAccount = store.currentUser?.id.toString() == id;

            final name = user['name']?.toString() ?? 'Unknown user';
            final email = user['email']?.toString() ?? 'Not available';

            return DataRow(
              cells: [
                DataCell(Text(id)),
                DataCell(
                  SizedBox(
                    width: 140,
                    child: Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                DataCell(
                  SizedBox(
                    width: 190,
                    child: Text(email, overflow: TextOverflow.ellipsis),
                  ),
                ),
                DataCell(_roleBadge(role)),
                DataCell(_statusBadge(active)),
                DataCell(
                  ownAccount
                      ? const Tooltip(
                          message: 'Your administrator account',
                          child: Icon(Icons.lock_outline, color: Colors.grey),
                        )
                      : IconButton(
                          tooltip: 'Edit $name',
                          onPressed: _saving ? null : () => _editUser(user),
                          icon: const Icon(Icons.edit_outlined),
                          color: const Color(0xFF172B4D),
                        ),
                ),
              ],
            );
          }),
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

    final busy = _loading || _saving;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Manage Users',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh user list',
            onPressed: busy ? null : _loadUsers,
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'User Management',
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                const Text(
                  'View and manage reader accounts, roles and access.',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 22),

                TextField(
                  controller: _search,
                  enabled: !_saving,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) {
                    _offset = 0;
                    _loadUsers();
                  },
                  decoration: InputDecoration(
                    hintText: 'Search by name or email...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      tooltip: 'Search users',
                      onPressed: busy
                          ? null
                          : () {
                              _offset = 0;
                              _loadUsers();
                            },
                      icon: const Icon(Icons.arrow_forward),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.people_outline, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Showing ${_users.length} users',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    Text(
                      _users.length == _limit
                          ? 'More may be available'
                          : 'End of results',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                if (_saving) const LinearProgressIndicator(),

                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(50),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(30),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 42,
                            color: Colors.red,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Unable to load users',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text(_error!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: _loadUsers,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Try Again'),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (_users.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Column(
                      children: [
                        Icon(
                          Icons.people_outline,
                          size: 48,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No users found',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Try another name or email address.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                else
                  _buildTable(store),

                const SizedBox(height: 20),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Previous page',
                      onPressed: busy || _offset == 0
                          ? null
                          : () {
                              _offset -= _limit;
                              _loadUsers();
                            },
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text(
                      'Page ${(_offset ~/ _limit) + 1}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      tooltip: 'Next page',
                      onPressed: busy || _users.length < _limit
                          ? null
                          : () {
                              _offset += _limit;
                              _loadUsers();
                            },
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
