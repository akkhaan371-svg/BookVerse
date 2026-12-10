import '../mock/mock_books.dart';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity.dart';
import '../models/app_user.dart';
import '../models/book.dart';
import '../models/order.dart';
import '../services/api_service.dart';

/// Sort choices on the Browse screen.
enum SortOption {
  recommended('Recommended'),
  titleAZ('Title Aâ€“Z'),
  priceLow('Price: low to high'),
  priceHigh('Price: high to low');

  const SortOption(this.label);
  final String label;
}

/// Shared state manager for BookVerse.
class BookStore extends ChangeNotifier {
  static const String allCategories = 'All';
  static const double freeDeliveryFrom = 50;
  static const double standardDelivery = 4.99;
  static const int maxCopies = 10;

  // Legacy local authentication keys.
  // Old locally stored passwords are removed during startup.
  static const String _legacyUsersKey = 'bookverse_users';
  static const String _legacySessionKey = 'bookverse_session';

  static String _libraryKey(String userId) => 'bookverse_library_$userId';

  SharedPreferences? _prefs;

  // Real FastAPI service.
  final ApiService _api = ApiService();

  // Existing local catalogue.
  // Catalogue loaded from FastAPI.
  List<Book> books = List<Book>.of(MockBooks.all);
  List<String> categories = List<String>.of(MockBooks.categories);

  bool isCatalogueLoading = false;
  bool isCatalogueFromBackend = false;
  String? catalogueError;
  // ---------------- Authentication ----------------

  AppUser? currentUser;

  bool get isLoggedIn => currentUser != null;

  String get firstName => (currentUser?.name ?? 'Reader').split(' ').first;

  // ---------------- Library ----------------

  final List<String> _shelf = [];

  final Map<String, int> _cart = {};

  final List<BookOrder> _orders = [];

  final List<ActivityEntry> _history = [];

  final Map<String, double> _progress = {};

  // ---------------- Navigation ----------------

  int tabIndex = 0;

  String browseQuery = '';

  String browseCategory = allCategories;

  SortOption sortOption = SortOption.recommended;

  int browseVersion = 0;

  // ======================================================================
  // Startup and session restoration
  // ======================================================================

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();

    // Remove old local account data containing plain-text passwords.
    await _prefs?.remove(_legacyUsersKey);
    await _prefs?.remove(_legacySessionKey);

    // Load live catalogue from FastAPI.
    await loadCatalogue();

    try {
      // Validate and restore the real backend session.
      final data = await _api.getCurrentUser();

      final user = _userFromApi(data);

      _startSession(user);
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        await _api.clearTokens();
      }

      currentUser = null;
      _clearLibrary();

      debugPrint('BookVerse session restoration: ${error.message}');
    } catch (error) {
      // Keep tokens if the backend is temporarily unavailable.
      currentUser = null;
      _clearLibrary();

      debugPrint('BookVerse session restoration failed: $error');
    }

    notifyListeners();
  }

  // ======================================================================
  // Convert backend user response to Flutter AppUser
  // ======================================================================

  AppUser _userFromApi(Map<String, dynamic> data) {
    final id = data['id']?.toString() ?? '';

    if (id.isEmpty) {
      throw const FormatException('Backend returned an invalid user ID.');
    }

    return AppUser(
      id: id,
      name: data['name']?.toString() ?? 'Reader',
      email: data['email']?.toString() ?? '',
      // Never save the user's password locally.
      password: '',
      joinedOn: DateTime.now().toIso8601String().substring(0, 10),
    );
  }

  // ======================================================================
  // Login
  // ======================================================================

  Future<String?> logIn(String email, String password) async {
    try {
      final data = await _api.login(email: email.trim(), password: password);

      final user = _userFromApi(data);

      _startSession(user);

      notifyListeners();

      return null;
    } on ApiException catch (error) {
      return error.message;
    } catch (error) {
      debugPrint('BookVerse login error: $error');

      return 'Unable to connect to BookVerse. '
          'Check your internet connection and try again.';
    }
  }

  // ======================================================================
  // Registration
  // ======================================================================

  Future<String?> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final data = await _api.register(
        name: name.trim(),
        email: email.trim(),
        password: password,
      );

      final user = _userFromApi(data);

      _startSession(user);

      notifyListeners();

      return null;
    } on ApiException catch (error) {
      return error.message;
    } catch (error) {
      debugPrint('BookVerse signup error: $error');

      return 'Unable to connect to BookVerse. Please try again.';
    }
  }

  // ======================================================================
  // Logout
  // ======================================================================

  Future<void> logOut() async {
    // Save the current user's library before clearing it.
    _saveLibrary();

    try {
      await _api.logout();
    } catch (error) {
      debugPrint('BookVerse logout error: $error');

      await _api.clearTokens();
    }

    currentUser = null;

    _clearLibrary();

    _resetBrowse();

    tabIndex = 0;

    await _prefs?.remove(_legacySessionKey);

    notifyListeners();
  }

  // ======================================================================
  // Start authenticated session
  // ======================================================================

  void _startSession(AppUser user) {
    currentUser = user;

    _loadLibrary(user.id);

    _resetBrowse();

    tabIndex = 0;
  }
  // ==========================================
  // Backend Reading Integration
  // ==========================================

  Future<List<Map<String, dynamic>>> getBookEditions(String bookId) async {
    return _api.getBookEditions(bookId);
  }

  Future<List<Map<String, dynamic>>> getChapters(int editionId) async {
    return _api.getChapters(editionId);
  }

  Future<Map<String, dynamic>> getChapter({
    required int editionId,
    required int chapterNumber,
  }) async {
    return _api.getChapter(editionId: editionId, chapterNumber: chapterNumber);
  }

  // ======================================================================
  // Catalogue helpers
  // ======================================================================
  Future<void> loadCatalogue() async {
    isCatalogueLoading = true;
    catalogueError = null;

    notifyListeners();

    try {
      // Fetch categories from FastAPI.
      final categoryData = await _api.getCategories();

      // Sort categories by display order.
      categoryData.sort(
        (a, b) =>
            (a['display_order'] as int).compareTo(b['display_order'] as int),
      );

      // Map database category IDs to category names.
      final categoryMap = <int, String>{
        for (final item in categoryData)
          item['id'] as int: item['name'] as String,
      };

      // Fetch books from FastAPI.
      final bookData = await _api.getBooks();

      final loadedBooks = bookData.map((item) {
        final categoryId = item['category_id'] as int;

        final book = Book.fromJson(
          item,
          categoryName: categoryMap[categoryId] ?? 'Unknown',
        );

        // Preserve metadata not yet supplied by the backend.
        final matches = MockBooks.all.where((local) => local.id == book.id);

        final local = matches.isEmpty ? null : matches.first;

        return Book(
          id: book.id,
          title: book.title,
          author: book.author,
          category: book.category,
          cover: book.cover,
          summary: book.summary,
          languages: local?.languages ?? book.languages,
          tags: local?.tags ?? book.tags,
          price: book.price,
          access: book.access,
          featured: book.featured,
        );
      }).toList();

      // Update the catalogue only after both requests succeed.
      books = loadedBooks;

      categories = [
        allCategories,
        ...categoryMap.values.where((name) => name != allCategories),
      ];

      if (!categories.contains(browseCategory)) {
        browseCategory = allCategories;
      }

      isCatalogueFromBackend = true;

      debugPrint('BookVerse: Loaded ${books.length} books from FastAPI.');

      debugPrint('BookVerse: Loaded ${categoryMap.length} categories.');
    } catch (error) {
      catalogueError = error.toString();

      debugPrint('BookVerse catalogue loading failed: $error');

      // Keep the existing catalogue if the backend is unavailable.
    } finally {
      isCatalogueLoading = false;
      notifyListeners();
    }
  }

  Book? findBook(String id) {
    for (final book in books) {
      if (book.id == id) return book;
    }

    return null;
  }

  int countIn(String category) =>
      books.where((book) => book.category == category).length;

  List<Book> get featuredBooks =>
      books.where((book) => book.featured).take(12).toList();

  List<Book> get freeBooks =>
      books.where((book) => book.access == BookAccess.free).take(12).toList();

  List<Book> get recommendedBooks {
    final likedCategories = shelfBooks.map((book) => book.category).toSet();

    final picks = books
        .where(
          (book) => likedCategories.contains(book.category) && !isOnShelf(book),
        )
        .take(12)
        .toList();

    return picks.isNotEmpty ? picks : freeBooks;
  }

  List<Book> similarTo(Book book) => books
      .where((other) => other.category == book.category && other.id != book.id)
      .toList();

  // ======================================================================
  // Search, category filter and sorting
  // ======================================================================

  List<Book> get filteredBooks {
    final query = browseQuery.trim().toLowerCase();

    final results = books.where((book) {
      final inCategory =
          browseCategory == allCategories || book.category == browseCategory;

      final matchesSearch =
          query.isEmpty ||
          book.title.toLowerCase().contains(query) ||
          book.author.toLowerCase().contains(query) ||
          book.category.toLowerCase().contains(query) ||
          book.tags.any((tag) => tag.toLowerCase().contains(query));

      return inCategory && matchesSearch;
    }).toList();

    switch (sortOption) {
      case SortOption.recommended:
        results.sort((a, b) {
          if (a.featured != b.featured) {
            return a.featured ? -1 : 1;
          }

          return a.id.compareTo(b.id);
        });

      case SortOption.titleAZ:
        results.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );

      case SortOption.priceLow:
        results.sort((a, b) => a.price.compareTo(b.price));

      case SortOption.priceHigh:
        results.sort((a, b) => b.price.compareTo(a.price));
    }

    return results;
  }

  void openBrowse({String query = '', String category = allCategories}) {
    browseQuery = query;
    browseCategory = category;
    browseVersion++;
    tabIndex = 1;

    notifyListeners();
  }

  void setBrowseQuery(String value) {
    browseQuery = value;
    notifyListeners();
  }

  void setBrowseCategory(String category) {
    browseCategory = category;
    notifyListeners();
  }

  void setSortOption(SortOption option) {
    sortOption = option;
    notifyListeners();
  }

  void setTab(int index) {
    tabIndex = index;
    notifyListeners();
  }

  void _resetBrowse() {
    browseQuery = '';
    browseCategory = allCategories;
    sortOption = SortOption.recommended;
    browseVersion++;
  }

  // ======================================================================
  // My Shelf
  // ======================================================================

  List<Book> get shelfBooks => _shelf.map(findBook).whereType<Book>().toList();

  bool isOnShelf(Book book) => _shelf.contains(book.id);

  bool addToShelf(Book book) {
    if (isOnShelf(book)) return false;

    _shelf.insert(0, book.id);

    _log(ActivityType.addedToShelf, book);

    _changed();

    return true;
  }

  void removeFromShelf(Book book) {
    _shelf.remove(book.id);

    _log(ActivityType.removedFromShelf, book);

    _changed();
  }

  // ======================================================================
  // Cart
  // ======================================================================

  List<CartLine> get cartLines {
    final lines = <CartLine>[];

    for (final entry in _cart.entries) {
      final book = findBook(entry.key);

      if (book != null) {
        lines.add(CartLine(book: book, quantity: entry.value));
      }
    }

    return lines;
  }

  int get cartCount => _cart.values.fold(0, (sum, quantity) => sum + quantity);

  int quantityInCart(Book book) => _cart[book.id] ?? 0;

  double get cartSubtotal => cartLines.fold(0, (sum, line) => sum + line.total);

  double get deliveryCharge => _cart.isEmpty || cartSubtotal >= freeDeliveryFrom
      ? 0.0
      : standardDelivery;

  double get cartTotal => cartSubtotal + deliveryCharge;

  int addToCart(Book book) {
    final current = quantityInCart(book);

    if (current >= maxCopies) return 0;

    _cart[book.id] = current + 1;

    _changed();

    return current + 1;
  }

  void setQuantity(Book book, int quantity) {
    if (quantity <= 0) {
      _cart.remove(book.id);
    } else {
      _cart[book.id] = quantity > maxCopies ? maxCopies : quantity;
    }

    _changed();
  }

  void removeFromCart(Book book) => setQuantity(book, 0);

  // ======================================================================
  // Orders (local demo only â€” no payment is taken)
  // ======================================================================

  List<BookOrder> get orders => List.unmodifiable(_orders);

  BookOrder? placeOrder({
    required String name,
    required String email,
    required String phone,
    required String address,
    required String city,
    required String country,
    required String paymentMethod,
  }) {
    final lines = cartLines;

    if (currentUser == null || lines.isEmpty) return null;

    final now = DateTime.now();

    final order = BookOrder(
      orderNumber: 'BV-${now.millisecondsSinceEpoch.toString().substring(5)}',
      placedOn: now,
      items: [
        for (final line in lines)
          OrderItem(
            bookId: line.book.id,
            title: line.book.title,
            author: line.book.author,
            price: line.book.price,
            quantity: line.quantity,
          ),
      ],
      subtotal: cartSubtotal,
      delivery: deliveryCharge,
      total: cartTotal,
      customerName: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
      address: address.trim(),
      city: city.trim(),
      country: country.trim(),
      paymentMethod: paymentMethod,
      status: 'Demo order placed',
    );

    _orders.insert(0, order);

    for (final line in lines) {
      _log(ActivityType.ordered, line.book);
    }

    _cart.clear();

    _changed();

    return order;
  }

  // ======================================================================
  // Reading progress and history
  // ======================================================================

  List<ActivityEntry> get history => List.unmodifiable(_history);

  double progressFor(Book book) => _progress[book.id] ?? 0.0;

  void saveProgress(Book book, double value) {
    _progress[book.id] = value < 0 ? 0.0 : (value > 1 ? 1.0 : value);

    _changed();
  }

  void recordOpened(Book book) {
    _log(ActivityType.opened, book);

    _changed();
  }

  void recordReading(Book book) {
    _log(
      progressFor(book) > 0
          ? ActivityType.resumedReading
          : ActivityType.startedReading,
      book,
    );

    _changed();
  }

  void clearHistory() {
    _history.clear();

    _changed();
  }

  void _log(ActivityType type, Book book) {
    final now = DateTime.now();

    if (_history.isNotEmpty) {
      final last = _history.first;

      if (last.type == type &&
          last.bookId == book.id &&
          now.difference(last.time).inMinutes < 1) {
        return;
      }
    }

    _history.insert(
      0,
      ActivityEntry(
        type: type,
        bookId: book.id,
        bookTitle: book.title,
        time: now,
      ),
    );

    if (_history.length > 100) {
      _history.removeLast();
    }
  }

  // ======================================================================
  // Local library storage
  // ======================================================================

  void _changed() {
    _saveLibrary();
    notifyListeners();
  }

  void _clearLibrary() {
    _shelf.clear();
    _cart.clear();
    _orders.clear();
    _history.clear();
    _progress.clear();
  }

  /// Saves only the signed-in user's library.
  /// Authentication tokens are stored separately by ApiService.
  void _saveLibrary() {
    final user = currentUser;

    if (user == null) return;

    final data = {
      'shelf': _shelf,
      'cart': _cart,
      'orders': _orders.map((order) => order.toJson()).toList(),
      'history': _history.map((entry) => entry.toJson()).toList(),
      'progress': _progress,
    };

    _prefs?.setString(_libraryKey(user.id), jsonEncode(data));
  }

  /// Restores the signed-in user's local library.
  void _loadLibrary(String userId) {
    _clearLibrary();

    final raw = _prefs?.getString(_libraryKey(userId));

    if (raw == null || raw.isEmpty) return;

    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;

      for (final id in data['shelf'] as List? ?? []) {
        if (id is String && findBook(id) != null) {
          _shelf.add(id);
        }
      }

      final cart = data['cart'] as Map<String, dynamic>? ?? {};

      for (final entry in cart.entries) {
        final quantity = (entry.value as num?)?.toInt() ?? 0;

        if (findBook(entry.key) != null && quantity > 0) {
          _cart[entry.key] = quantity > maxCopies ? maxCopies : quantity;
        }
      }

      for (final item in data['orders'] as List? ?? []) {
        if (item is Map<String, dynamic>) {
          _orders.add(BookOrder.fromJson(item));
        }
      }

      for (final item in data['history'] as List? ?? []) {
        if (item is Map<String, dynamic>) {
          _history.add(ActivityEntry.fromJson(item));
        }
      }

      final progress = data['progress'] as Map<String, dynamic>? ?? {};

      for (final entry in progress.entries) {
        final value = entry.value;

        if (value is num) {
          _progress[entry.key] = value.toDouble();
        }
      }
    } catch (error) {
      debugPrint(
        'BookVerse: could not read saved data ($error). '
        'Starting fresh.',
      );

      _clearLibrary();
    }
  }
}
