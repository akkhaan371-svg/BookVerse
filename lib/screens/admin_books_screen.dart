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

  String _priceLabel(dynamic value) {
    final amount = value is num
        ? value
        : num.tryParse(value?.toString() ?? '') ?? 0;
    return 'PKR ${amount.toStringAsFixed(2)}';
  }

  Widget _infoChip({
    required String label,
    required Color color,
    required Color background,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stateMessage({
    required IconData icon,
    required String title,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF0F8),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(icon, size: 34, color: const Color(0xFF294675)),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1D2D4F),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF687386), height: 1.45),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.refresh),
                label: Text(actionLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<BookStore>();
    final busy = _loading || _saving;
    final pageNumber = (_offset ~/ _limit) + 1;

    if (!store.isAdmin) {
      return const Scaffold(
        body: Center(
          child: Text(
            'Administrator access required.',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Manage Books',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh book list',
            onPressed: busy ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: busy ? null : () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text(
          'Add Book',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) {
                    if (busy) return;
                    _offset = 0;
                    _load();
                  },
                  decoration: InputDecoration(
                    hintText: 'Search by book title or author',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _search.text.isEmpty
                        ? IconButton(
                            tooltip: 'Search',
                            onPressed: busy
                                ? null
                                : () {
                                    _offset = 0;
                                    _load();
                                  },
                            icon: const Icon(Icons.arrow_forward),
                          )
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: busy
                                ? null
                                : () {
                                    _search.clear();
                                    _offset = 0;
                                    _load();
                                  },
                            icon: const Icon(Icons.close),
                          ),
                    filled: true,
                    fillColor: const Color(0xFFF7F8FB),
                    contentPadding: const EdgeInsets.symmetric(vertical: 15),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE1E5EC)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE1E5EC)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: Color(0xFF35558A),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.library_books_outlined,
                      size: 17,
                      color: Color(0xFF687386),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      _search.text.trim().isEmpty
                          ? 'Books in catalogue'
                          : 'Search results',
                      style: const TextStyle(
                        color: Color(0xFF687386),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Page $pageNumber',
                      style: const TextStyle(
                        color: Color(0xFF687386),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_saving) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? _stateMessage(
                    icon: Icons.cloud_off_outlined,
                    title: 'Could not load books',
                    message:
                        'Please check your connection and try loading the catalogue again.',
                    actionLabel: 'Try again',
                    onAction: _load,
                  )
                : _books.isEmpty
                ? _stateMessage(
                    icon: Icons.menu_book_outlined,
                    title: 'No books found',
                    message: _search.text.trim().isEmpty
                        ? 'There are no books on this page yet. Add a book to start building your catalogue.'
                        : 'Try another title or author, or clear the search to view all books.',
                    actionLabel: _search.text.isNotEmpty
                        ? 'Clear search'
                        : null,
                    onAction: _search.text.isNotEmpty
                        ? () {
                            _search.clear();
                            _offset = 0;
                            _load();
                          }
                        : null,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 92),
                    itemCount: _books.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 9),
                    itemBuilder: (context, index) {
                      final book = _books[index];
                      final active = book['is_active'] == true;
                      final featured = book['featured'] == true;
                      final title =
                          book['title']?.toString() ?? 'Untitled book';
                      final author =
                          book['author']?.toString() ?? 'Unknown author';
                      final category = _categoryName(book['category_id']);
                      final access =
                          book['access_type']?.toString() ?? 'Not set';

                      return Card(
                        elevation: 0,
                        margin: EdgeInsets.zero,
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Color(0xFFE5E8EE)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 13,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 48,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEAF0F8),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Icon(
                                  Icons.menu_book_rounded,
                                  color: Color(0xFF294675),
                                  size: 25,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        height: 1.25,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF1D2D4F),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      author,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFF596579),
                                      ),
                                    ),
                                    const SizedBox(height: 9),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        _infoChip(
                                          label: category,
                                          color: const Color(0xFF42536D),
                                          background: const Color(0xFFF0F3F8),
                                        ),
                                        _infoChip(
                                          label: active ? 'Active' : 'Inactive',
                                          color: active
                                              ? const Color(0xFF18734E)
                                              : const Color(0xFF9B3D43),
                                          background: active
                                              ? const Color(0xFFE7F5ED)
                                              : const Color(0xFFFBEAEC),
                                          icon: active
                                              ? Icons.check_circle_outline
                                              : Icons.pause_circle_outline,
                                        ),
                                        if (featured)
                                          _infoChip(
                                            label: 'Featured',
                                            color: const Color(0xFF8A6417),
                                            background: const Color(0xFFFFF4D8),
                                            icon: Icons.star_outline,
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 9),
                                    Row(
                                      children: [
                                        Text(
                                          _priceLabel(book['price']),
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF1D2D4F),
                                          ),
                                        ),
                                        const SizedBox(width: 9),
                                        Flexible(
                                          child: Text(
                                            access == 'orderOnly'
                                                ? 'Order only'
                                                : access == 'preview'
                                                ? 'Preview'
                                                : access == 'free'
                                                ? 'Free reading'
                                                : access,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Color(0xFF687386),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuButton<String>(
                                tooltip: 'Book actions',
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
                                    child: Row(
                                      children: [
                                        Icon(Icons.edit_outlined, size: 18),
                                        SizedBox(width: 9),
                                        Text('Edit book'),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'status',
                                    child: Row(
                                      children: [
                                        Icon(
                                          active
                                              ? Icons.visibility_off_outlined
                                              : Icons.visibility_outlined,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 9),
                                        Text(
                                          active ? 'Deactivate' : 'Reactivate',
                                        ),
                                      ],
                                    ),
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
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE8EBF0))),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Previous page',
                    onPressed: busy || _offset == 0
                        ? null
                        : () {
                            _offset -= _limit;
                            _load();
                          },
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text(
                    'Page $pageNumber',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF34445F),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next page',
                    onPressed: busy || _books.length < _limit
                        ? null
                        : () {
                            _offset += _limit;
                            _load();
                          },
                    icon: const Icon(Icons.chevron_right),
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
