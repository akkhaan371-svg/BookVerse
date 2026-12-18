import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/book_store.dart';

class AdminBooksScreen extends StatefulWidget {
  const AdminBooksScreen({super.key});

  @override
  State<AdminBooksScreen> createState() => _AdminBooksScreenState();
}

class _AdminBooksScreenState extends State<AdminBooksScreen> {
  final _search = TextEditingController();

  List<Map<String, dynamic>> _books = [];
  List<Map<String, dynamic>> _categories = [];

  bool _loading = true;
  bool _saving = false;
  String? _error;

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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final api = context.read<BookStore>().adminApi;

      final categories = await api.getAdminCategories();
      final books = await api.getAdminBooks(
        query: _search.text.trim(),
        offset: _offset,
        limit: _limit,
      );

      if (!mounted) return;

      setState(() {
        _books = books;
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

  String _categoryName(dynamic id) {
    for (final category in _categories) {
      if (category['id'] == id) {
        return category['name'].toString();
      }
    }
    return 'Unknown category';
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _edit([Map<String, dynamic>? book]) async {
    if (_categories.isEmpty) {
      _message('Create a category first.');
      return;
    }

    final api = context.read<BookStore>().adminApi;

    final title = TextEditingController(text: book?['title']?.toString() ?? '');
    final author = TextEditingController(
      text: book?['author']?.toString() ?? '',
    );
    final summary = TextEditingController(
      text: book?['summary']?.toString() ?? '',
    );
    final price = TextEditingController(
      text: book?['price']?.toString() ?? '0.00',
    );
    final cover = TextEditingController(
      text: book?['cover_ref']?.toString() ?? '',
    );
    final order = TextEditingController(
      text: book?['catalogue_order']?.toString() ?? '0',
    );

    final formKey = GlobalKey<FormState>();

    int categoryId = (book?['category_id'] ?? _categories.first['id']) as int;

    if (!_categories.any((c) => c['id'] == categoryId)) {
      categoryId = _categories.first['id'] as int;
    }

    String access = book?['access_type']?.toString() ?? 'free';

    if (!['free', 'preview', 'orderOnly'].contains(access)) {
      access = 'free';
    }

    bool featured = book?['featured'] == true;
    bool active = book?['is_active'] != false;

    Map<String, dynamic>? payload;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(book == null ? 'Add Book' : 'Edit Book'),
          content: SizedBox(
            width: 550,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: title,
                      maxLength: 400,
                      decoration: const InputDecoration(
                        labelText: 'Book title',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Title is required'
                          : null,
                    ),
                    TextFormField(
                      controller: author,
                      decoration: const InputDecoration(labelText: 'Author'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Author is required'
                          : null,
                    ),
                    TextFormField(
                      controller: summary,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Book summary',
                      ),
                    ),
                    TextFormField(
                      controller: price,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Price'),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (!RegExp(r'^\d{1,8}(\.\d{1,2})?$').hasMatch(text)) {
                          return 'Enter a valid non-negative price';
                        }
                        return null;
                      },
                    ),
                    TextFormField(
                      controller: cover,
                      decoration: const InputDecoration(
                        labelText: 'Cover reference',
                        hintText: 'assets/covers/bv001.jpg',
                      ),
                    ),
                    TextFormField(
                      controller: order,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Catalogue order',
                      ),
                      validator: (value) => int.tryParse(value ?? '') == null
                          ? 'Enter an integer'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButton<int>(
                      value: categoryId,
                      isExpanded: true,
                      items: _categories.map((category) {
                        return DropdownMenuItem<int>(
                          value: category['id'] as int,
                          child: Text(
                            category['name'].toString(),
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          update(() => categoryId = value);
                        }
                      },
                    ),
                    DropdownButton<String>(
                      value: access,
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem(
                          value: 'free',
                          child: Text('Free reading'),
                        ),
                        DropdownMenuItem(
                          value: 'preview',
                          child: Text('Preview'),
                        ),
                        DropdownMenuItem(
                          value: 'orderOnly',
                          child: Text('Order only'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          update(() => access = value);
                        }
                      },
                    ),
                    SwitchListTile(
                      title: const Text('Featured book'),
                      value: featured,
                      onChanged: (value) => update(() => featured = value),
                    ),
                    SwitchListTile(
                      title: const Text('Active book'),
                      value: active,
                      onChanged: (value) => update(() => active = value),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;

                payload = {
                  'title': title.text.trim(),
                  'author': author.text.trim(),
                  'summary': summary.text.trim(),
                  'price': price.text.trim(),
                  'cover_ref': cover.text.trim(),
                  'category_id': categoryId,
                  'access_type': access,
                  'featured': featured,
                  'is_active': active,
                  'catalogue_order': int.parse(order.text),
                };

                Navigator.pop(dialogContext);
              },
              child: const Text('Save Book'),
            ),
          ],
        ),
      ),
    );

    title.dispose();
    author.dispose();
    summary.dispose();
    price.dispose();
    cover.dispose();
    order.dispose();

    final data = payload;

    if (data == null || !mounted) return;

    setState(() => _saving = true);

    try {
      if (book == null) {
        await api.createAdminBook(data);
      } else {
        await api.updateAdminBook(book['id'].toString(), data);
      }

      _message('Book saved successfully.');
      if (mounted) await _load();
    } catch (error) {
      _message(error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleBook(Map<String, dynamic> book) async {
    final api = context.read<BookStore>().adminApi;
    final active = book['is_active'] == true;
    final action = active ? 'Deactivate' : 'Reactivate';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('$action Book'),
        content: Text('$action "${book['title']}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(action),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);

    try {
      if (active) {
        await api.deactivateAdminBook(book['id'].toString());
      } else {
        await api.updateAdminBook(book['id'].toString(), {'is_active': true});
      }

      _message('Book status updated.');
      if (mounted) await _load();
    } catch (error) {
      _message(error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<BookStore>();
    final busy = _loading || _saving;

    if (!store.isAdmin) {
      return const Scaffold(
        body: Center(child: Text('Administrator access required.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Books'),
        actions: [
          IconButton(
            tooltip: 'Refresh books',
            onPressed: busy ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: busy ? null : () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('Add Book'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                labelText: 'Search title or author',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: busy
                      ? null
                      : () {
                          _offset = 0;
                          _load();
                        },
                ),
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) {
                if (busy) return;
                _offset = 0;
                _load();
              },
            ),
          ),
          if (_saving) const LinearProgressIndicator(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(child: Text(_error!))
                : _books.isEmpty
                ? const Center(child: Text('No books found.'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
                    itemCount: _books.length,
                    itemBuilder: (context, index) {
                      final book = _books[index];
                      final active = book['is_active'] == true;

                      return Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.menu_book),
                          ),
                          title: Text(
                            book['title'].toString(),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${book['author']}\n'
                            '${_categoryName(book['category_id'])}'
                            ' | ${book['access_type']}\n'
                            'Price: ${book['price']}'
                            ' | ${active ? "Active" : "Inactive"}'
                            '${book['featured'] == true ? " | Featured" : ""}',
                          ),
                          trailing: PopupMenuButton<String>(
                            enabled: !busy,
                            onSelected: (value) {
                              if (value == 'edit') {
                                _edit(book);
                              } else {
                                _toggleBook(book);
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit Book'),
                              ),
                              PopupMenuItem(
                                value: 'status',
                                child: Text(
                                  active ? 'Deactivate' : 'Reactivate',
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: busy || _offset == 0
                      ? null
                      : () {
                          _offset -= _limit;
                          _load();
                        },
                ),
                Text('Page ${(_offset ~/ _limit) + 1}'),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: busy || _books.length < _limit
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
