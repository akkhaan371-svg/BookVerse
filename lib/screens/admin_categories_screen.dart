import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/book_store.dart';

class AdminCategoriesScreen extends StatefulWidget {
  const AdminCategoriesScreen({super.key});

  @override
  State<AdminCategoriesScreen> createState() => _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState extends State<AdminCategoriesScreen> {
  static const Color _navy = Color(0xFF142541);
  static const Color _gold = Color(0xFFB28B35);
  static const Color _muted = Color(0xFF778195);
  static const Color _background = Color(0xFFFAF8F1);

  List<Map<String, dynamic>> _categories = [];

  bool _loading = true;
  bool _saving = false;
  bool _showAll = false;

  String? _error;
  String _searchQuery = '';

  final TextEditingController _searchController = TextEditingController();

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
      final categories = await context
          .read<BookStore>()
          .adminApi
          .getAdminCategories();

      categories.sort((a, b) {
        final first = int.tryParse('${a['display_order']}') ?? 0;
        final second = int.tryParse('${b['display_order']}') ?? 0;

        return first.compareTo(second);
      });

      if (!mounted) return;

      setState(() {
        _categories = categories;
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

  int _bookCount(String categoryName) {
    final store = context.read<BookStore>();

    return store.books.where((book) => book.category == categoryName).length;
  }

  List<Map<String, dynamic>> get _filteredCategories {
    final query = _searchQuery.trim().toLowerCase();

    return _categories.where((category) {
      final name = category['name']?.toString().toLowerCase() ?? '';

      return name.contains(query);
    }).toList();
  }

  Future<void> _addCategory() async {
    final api = context.read<BookStore>().adminApi;

    String name = '';
    String order = '0';

    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Create New Category',
          style: TextStyle(
            color: _navy,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Add a new category to organize your book catalogue.',
                style: TextStyle(color: _muted, fontSize: 13),
              ),
              const SizedBox(height: 20),

              TextFormField(
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Category name',
                  hintText: 'e.g. Biography',
                  prefixIcon: const Icon(Icons.category_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (value) => name = value,
                validator: (value) {
                  final text = value?.trim() ?? '';

                  if (text.isEmpty) {
                    return 'Please enter a category name';
                  }

                  if (_categories.any(
                    (category) =>
                        category['name'].toString().toLowerCase() ==
                        text.toLowerCase(),
                  )) {
                    return 'This category already exists';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 16),

              TextFormField(
                initialValue: '0',
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Display order',
                  hintText: '0',
                  prefixIcon: const Icon(Icons.sort),
                  helperText: 'Lower numbers appear earlier in the catalogue.',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (value) => order = value,
                validator: (value) {
                  final number = int.tryParse(value ?? '');

                  if (number == null || number < 0) {
                    return 'Enter a valid non-negative number';
                  }

                  return null;
                },
              ),
            ],
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: _navy,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Create Category'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);

    try {
      await api.createAdminCategory(
        name: name.trim(),
        displayOrder: int.parse(order),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Category created successfully.'),
          behavior: SnackBarBehavior.floating,
        ),
      );

      await _load();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to create category: $error'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEAE7DD)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: const Color(0xFFEAF0FF),
              child: Icon(icon, color: _navy, size: 21),
            ),
            const SizedBox(width: 10),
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

  Widget _categoryCard(Map<String, dynamic> category, int index) {
    final name = category['name']?.toString() ?? 'Unnamed';
    final id = category['id']?.toString() ?? 'N/A';
    final order = category['display_order']?.toString() ?? '0';
    final count = _bookCount(name);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: Color(0xFFEAE7DD)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF0FF),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.auto_stories_outlined,
                color: _navy,
                size: 23,
              ),
            ),

            const SizedBox(width: 13),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      color: _navy,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    'ID: $id  •  Display order: $order',
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),

                  const SizedBox(height: 7),

                  Row(
                    children: [
                      const Icon(
                        Icons.menu_book_outlined,
                        size: 14,
                        color: _gold,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$count ${count == 1 ? 'book' : 'books'}',
                        style: const TextStyle(
                          color: _gold,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            const Icon(Icons.chevron_right, color: _muted),
          ],
        ),
      ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? action,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 55, color: _muted),
            const SizedBox(height: 15),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                color: _navy,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 13),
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

    final filtered = _filteredCategories;

    final visibleCategories = _showAll || _searchQuery.isNotEmpty
        ? filtered
        : filtered.take(_initialLimit).toList();

    final totalBooks = store.books.length;

    return Scaffold(
      backgroundColor: _background,

      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: _navy,
        elevation: 0,
        title: const Text(
          'Manage Categories',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: _navy,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh categories',
            onPressed: _loading || _saving ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 8),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading || _saving ? null : _addCategory,
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text(
          'Add Category',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: _navy))
                : _error != null
                ? _emptyState(
                    icon: Icons.cloud_off_outlined,
                    title: 'Unable to load categories',
                    subtitle: _error!,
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
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                      children: [
                        // Overview
                        const Text(
                          'Category Overview',
                          style: TextStyle(
                            color: _navy,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Row(
                          children: [
                            _statCard(
                              title: 'Total Categories',
                              value: '${_categories.length}',
                              icon: Icons.category_outlined,
                            ),
                            const SizedBox(width: 12),
                            _statCard(
                              title: 'Catalogue Books',
                              value: '$totalBooks',
                              icon: Icons.menu_book_outlined,
                            ),
                          ],
                        ),

                        const SizedBox(height: 25),

                        // Search
                        const Text(
                          'Your Categories',
                          style: TextStyle(
                            color: _navy,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 5),

                        const Text(
                          'Search and explore your book categories.',
                          style: TextStyle(color: _muted, fontSize: 12),
                        ),

                        const SizedBox(height: 15),

                        TextField(
                          controller: _searchController,
                          onChanged: (value) {
                            setState(() {
                              _searchQuery = value;
                              _showAll = false;
                            });
                          },
                          decoration: InputDecoration(
                            hintText: 'Search category name...',
                            hintStyle: const TextStyle(
                              color: _muted,
                              fontSize: 13,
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
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 16,
                            ),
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

                        const SizedBox(height: 16),

                        // Category list
                        if (_categories.isEmpty)
                          _emptyState(
                            icon: Icons.category_outlined,
                            title: 'No categories yet',
                            subtitle:
                                'Create your first category to organize your books.',
                            action: ElevatedButton.icon(
                              onPressed: _addCategory,
                              icon: const Icon(Icons.add),
                              label: const Text('Add Category'),
                            ),
                          )
                        else if (filtered.isEmpty)
                          _emptyState(
                            icon: Icons.search_off,
                            title: 'No matching categories',
                            subtitle:
                                'Try another category name or clear your search.',
                            action: TextButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                              child: const Text('Clear Search'),
                            ),
                          )
                        else ...[
                          Row(
                            children: [
                              Text(
                                _searchQuery.isEmpty
                                    ? 'Showing ${visibleCategories.length} of ${filtered.length}'
                                    : '${filtered.length} matching categories',
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              if (_searchQuery.isEmpty)
                                Text(
                                  'Sorted by display order',
                                  style: TextStyle(color: _muted, fontSize: 10),
                                ),
                            ],
                          ),

                          const SizedBox(height: 10),

                          ...visibleCategories.asMap().entries.map(
                            (entry) => _categoryCard(entry.value, entry.key),
                          ),

                          // See All / Show Less
                          if (_searchQuery.isEmpty &&
                              filtered.length > _initialLimit)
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
                                      : 'See All ${filtered.length} Categories',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: _navy,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
          ),

          if (_saving)
            const LinearProgressIndicator(color: _gold, minHeight: 3),
        ],
      ),
    );
  }
}
