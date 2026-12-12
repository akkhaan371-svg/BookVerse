import 'admin_orders_screen.dart';
import 'admin_categories_screen.dart';
import 'admin_audit_logs_screen.dart';
import 'admin_books_screen.dart';
import 'admin_users_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/book_store.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  Map<String, dynamic> _stats = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await context.read<BookStore>().adminApi.getAdminDashboard();

      if (!mounted) return;

      setState(() {
        _stats = data;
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

  Widget _statCard(String label, String key, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 12),
            Text(
              '${_stats[key] ?? 0}',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center),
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('BookVerse Admin'),
        actions: [
          IconButton(
            tooltip: 'Refresh dashboard',
            onPressed: _loading ? null : _loadDashboard,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: () async {
              await store.logOut();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 12),
                  Text(_error!),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _loadDashboard,
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadDashboard,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Welcome, ${store.firstName}',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('BookVerse Administration Dashboard'),
                  const SizedBox(height: 24),
                  const Text(
                    'System Overview',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),

                  const SizedBox(height: 24),
                  const Text(
                    'Management Center',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.people,
                        color: Colors.blue,
                        size: 32,
                      ),
                      title: const Text('Manage Users'),
                      subtitle: const Text(
                        'Search, edit and manage user accounts',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminUsersScreen(),
                          ),
                        );

                        if (mounted) {
                          _loadDashboard();
                        }
                      },
                    ),
                  ),

                  Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.menu_book,
                        color: Colors.green,
                        size: 32,
                      ),
                      title: const Text('Manage Books'),
                      subtitle: const Text(
                        'Add, edit and manage the book catalogue',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminBooksScreen(),
                          ),
                        );

                        if (mounted) {
                          _loadDashboard();
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 12),

                  Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.category,
                        color: Colors.purple,
                        size: 32,
                      ),
                      title: const Text('Manage Categories'),
                      subtitle: const Text('View and create book categories'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminCategoriesScreen(),
                          ),
                        );

                        if (mounted) {
                          _loadDashboard();
                        }
                      },
                    ),
                  ),

                  Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.history,
                        color: Colors.orange,
                        size: 32,
                      ),
                      title: const Text('Audit Logs'),
                      subtitle: const Text('Monitor administrator activities'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminAuditLogsScreen(),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 12),

                  Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.shopping_cart,
                        color: Colors.red,
                        size: 32,
                      ),
                      title: const Text('Manage Orders'),
                      subtitle: const Text(
                        'View orders and update demo status',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminOrdersScreen(),
                          ),
                        );
                        if (mounted) _loadDashboard();
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.extent(
                    maxCrossAxisExtent: 240,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.2,
                    children: [
                      _statCard(
                        'Total Users',
                        'total_users',
                        Icons.people,
                        Colors.blue,
                      ),
                      _statCard(
                        'Active Users',
                        'active_users',
                        Icons.person,
                        Colors.green,
                      ),
                      _statCard(
                        'Total Books',
                        'total_books',
                        Icons.menu_book,
                        Colors.orange,
                      ),
                      _statCard(
                        'Active Books',
                        'active_books',
                        Icons.library_books,
                        Colors.teal,
                      ),
                      _statCard(
                        'Categories',
                        'total_categories',
                        Icons.category,
                        Colors.purple,
                      ),
                      _statCard(
                        'Authors',
                        'total_authors',
                        Icons.edit,
                        Colors.indigo,
                      ),
                      _statCard(
                        'Editions',
                        'total_editions',
                        Icons.collections_bookmark,
                        Colors.brown,
                      ),
                      _statCard(
                        'Chapters',
                        'total_chapters',
                        Icons.article,
                        Colors.cyan,
                      ),
                      _statCard(
                        'Orders',
                        'total_orders',
                        Icons.shopping_cart,
                        Colors.red,
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}
