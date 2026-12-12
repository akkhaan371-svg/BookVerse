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
  static const _limit = 30;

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
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _editUser(Map<String, dynamic> user) async {
    final store = context.read<BookStore>();
    final userId = user['id'].toString();

    if (store.currentUser?.id.toString() == userId) {
      return;
    }

    String role = user['role'] == 'admin' ? 'admin' : 'reader';

    bool active = user['is_active'] == true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: const Text('Edit User'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${user['name']}'),
              Text('${user['email']}'),
              const SizedBox(height: 20),
              DropdownButton<String>(
                value: role,
                isExpanded: true,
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
              SwitchListTile(
                title: const Text('Active account'),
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
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save Changes'),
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
        const SnackBar(content: Text('User updated successfully.')),
      );

      await _loadUsers();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<BookStore>();

    if (!store.isAdmin) {
      return const Scaffold(
        body: Center(child: Text('Administrator access required.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Users'),
        actions: [
          IconButton(
            tooltip: 'Refresh users',
            onPressed: _loading || _saving ? null : _loadUsers,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                labelText: 'Search name or email',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: _loading || _saving
                      ? null
                      : () {
                          _offset = 0;
                          _loadUsers();
                        },
                ),
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) {
                if (_loading || _saving) return;
                _offset = 0;
                _loadUsers();
              },
            ),
          ),
          if (_saving) const LinearProgressIndicator(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(child: Text(_error!))
                : _users.isEmpty
                ? const Center(child: Text('No users found.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _users.length,
                    itemBuilder: (context, index) {
                      final user = _users[index];
                      final active = user['is_active'] == true;
                      final admin = user['role'] == 'admin';
                      final ownAccount =
                          store.currentUser?.id.toString() ==
                          user['id'].toString();

                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(16),
                          leading: CircleAvatar(
                            child: Icon(
                              admin ? Icons.admin_panel_settings : Icons.person,
                            ),
                          ),
                          title: Text(
                            '${user['name']}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${user['email']}\n'
                            '${admin ? "Administrator" : "Reader"}'
                            ' | ${active ? "Active" : "Inactive"}'
                            '${ownAccount ? " | You" : ""}',
                          ),
                          isThreeLine: true,
                          trailing: IconButton(
                            tooltip: ownAccount
                                ? 'Your administrator account'
                                : 'Edit user',
                            icon: Icon(
                              ownAccount ? Icons.lock_outline : Icons.edit,
                            ),
                            onPressed: ownAccount || _saving
                                ? null
                                : () => _editUser(user),
                          ),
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
                  onPressed: _offset == 0 || _loading || _saving
                      ? null
                      : () {
                          _offset -= _limit;
                          _loadUsers();
                        },
                ),
                Text('Page ${(_offset ~/ _limit) + 1}'),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _users.length < _limit || _loading || _saving
                      ? null
                      : () {
                          _offset += _limit;
                          _loadUsers();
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
