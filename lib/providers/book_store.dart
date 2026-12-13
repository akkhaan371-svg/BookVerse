import 'dart:async';
import '../mock/mock_books.dart';
import 'dart:convert';
import 'dart:math';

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
  titleAZ('Title AÃ¢â‚¬â€œZ'),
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
  BookStore({ApiService? api}) : _api = api ?? ApiService();

  final ApiService _api;

  ApiService get adminApi => _api;

  bool get isAdmin => currentUser?.role == 'admin';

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

      await _startSession(user);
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
      password: '',
      joinedOn:
          data['joined_on']?.toString() ??
          data['joinedOn']?.toString() ??
          DateTime.now().toIso8601String().substring(0, 10),
      role: data['role']?.toString() ?? 'reader',
    );
  }

  // ======================================================================
  // Login
  // ======================================================================

  Future<String?> logIn(String email, String password) async {
    try {
      final data = await _api.login(email: email.trim(), password: password);

      final user = _userFromApi(data);

      await _startSession(user);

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

      await _startSession(user);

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

  Future<void> deleteAccount(String password) async {
    final user = currentUser;
    if (user == null || isAdmin || _shelfSigningOut || _submittingOrder) {
      throw StateError('Account deletion is unavailable right now.');
    }
    _shelfSigningOut = true;
    try {
      await _cartOperation?.future;
      await _shelfOperation?.future;
      await _readingQueue;
      await _api.deleteAccount(password);
      currentUser = null;
      _clearLibrary();
      _resetBrowse();
      tabIndex = 0;
      try {
        await _api.clearTokens();
      } finally {
        for (final key in [
          _libraryKey(user.id),
          'bookverse_pending_order_${user.id}',
          'bookverse_cart_migrated_v1_${user.id}',
          'bookverse_shelf_migrated_v1_${user.id}',
          _legacySessionKey,
        ]) {
          await _prefs?.remove(key);
        }
      }
    } finally {
      _shelfSigningOut = false;
      notifyListeners();
    }
  }

  Future<void> logOut() async {
    if (_submittingOrder) throw StateError('Please wait for checkout.');
    _shelfSigningOut = true;
    await _readingQueue;
    await _cartOperation?.future;
    await _shelfOperation?.future;
    // Save the current user's library before clearing it.
    _saveLibrary();

    try {
      await _api.logout();
    } catch (error) {
      debugPrint('BookVerse logout error: $error');

      await _api.clearTokens();
    }

    currentUser = null;
    _shelfSigningOut = false;

    _clearLibrary();

    _resetBrowse();

    tabIndex = 0;

    await _prefs?.remove(_legacySessionKey);

    notifyListeners();
  }

  // ======================================================================
  // Start authenticated session
  // ======================================================================

  Future<void> _startSession(AppUser user) async {
    currentUser = user;

    _shelfSigningOut = false;
    _loadLibrary(user.id);
    try {
      await _restoreReading();
    } catch (error) {
      debugPrint('Reading synchronization unavailable: $error');
    }
    try {
      await refreshCart();
    } catch (_) {
      debugPrint('Cart synchronization failed; local cache retained.');
    }
    try {
      await refreshShelf();
    } catch (_) {
      debugPrint('Bookshelf synchronization failed; local cache retained.');
    }

    _resetBrowse();

    tabIndex = 0;

    try {
      await refreshOrders();
    } catch (error) {
      debugPrint('Order synchronization failed.');
    }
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

  Completer<void>? _shelfOperation;
  bool _shelfSigningOut = false;

  Future<void> _withShelfLock(Future<void> Function() action) async {
    if (_shelfSigningOut || _shelfOperation != null) {
      throw StateError('Please wait for the current bookshelf operation.');
    }
    final operation = Completer<void>();
    _shelfOperation = operation;
    try {
      await action();
    } finally {
      _shelfOperation = null;
      operation.complete();
    }
  }

  Future<void> _fetchShelf(String userId) async {
    final key = 'bookverse_shelf_migrated_v1_$userId';
    final remote = await _api.getShelf();
    final ids = remote.map((item) => item['id'] as String).toSet();
    if (_prefs?.getBool(key) != true) {
      for (final id in List<String>.of(_shelf)) {
        if (!ids.contains(id)) {
          await _api.saveShelfBook(id);
        }
      }
      final updated = await _api.getShelf();
      ids
        ..clear()
        ..addAll(updated.map((item) => item['id'] as String));
      final saved = await _prefs?.setBool(key, true);
      if (saved != true) throw StateError('Unable to save migration marker.');
    }
    if (currentUser?.id != userId) throw StateError('Session changed.');
    _shelf
      ..clear()
      ..addAll(ids);
    _changed();
  }

  Future<void> refreshShelf() async {
    final userId = currentUser?.id;
    if (userId == null) return;
    await _withShelfLock(() => _fetchShelf(userId));
  }

  Future<bool> addToShelf(Book book) async {
    final userId = currentUser?.id;
    var added = false;
    await _withShelfLock(() async {
      if (userId != null) {
        await _fetchShelf(userId);
      }
      if (isOnShelf(book)) return;
      if (userId != null) {
        await _api.saveShelfBook(book.id);
      }
      if (currentUser?.id != userId) throw StateError('Session changed.');
      _shelf.insert(0, book.id);
      _log(ActivityType.addedToShelf, book);
      _changed();
      added = true;
    });
    return added;
  }

  Future<void> removeFromShelf(Book book) async {
    final userId = currentUser?.id;
    await _withShelfLock(() async {
      if (userId != null) {
        await _fetchShelf(userId);
        await _api.deleteShelfBook(book.id);
      }
      if (currentUser?.id != userId) throw StateError('Session changed.');
      _shelf.remove(book.id);
      _log(ActivityType.removedFromShelf, book);
      _changed();
    });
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

  Completer<void>? _cartOperation;
  bool get cartBusy => _cartOperation != null || _submittingOrder;

  Future<void> _withCartLock(Future<void> Function() action) async {
    if (cartBusy || _shelfSigningOut) {
      throw StateError('Please wait for the current cart operation.');
    }
    final operation = Completer<void>();
    _cartOperation = operation;
    try {
      await action();
    } finally {
      _cartOperation = null;
      operation.complete();
      notifyListeners();
    }
  }

  Future<void> _fetchCart(String userId) async {
    final key = 'bookverse_cart_migrated_v1_$userId';
    final remote = await _api.getCart();
    final quantities = <String, int>{
      for (final item in remote)
        (item['book'] as Map)['id'] as String: (item['quantity'] as num)
            .toInt(),
    };
    if (_prefs?.getBool(key) != true) {
      for (final entry in Map<String, int>.of(_cart).entries) {
        if (!quantities.containsKey(entry.key)) {
          await _api.saveCartQuantity(entry.key, entry.value);
          quantities[entry.key] = entry.value;
        }
      }
      if (await _prefs?.setBool(key, true) != true) {
        throw StateError('Unable to save cart migration marker.');
      }
    }
    if (currentUser?.id != userId) throw StateError('Session changed.');
    _cart
      ..clear()
      ..addAll(quantities);
    _changed();
  }

  Future<void> refreshCart() async {
    final id = currentUser?.id;
    if (id == null) return;
    await _withCartLock(() => _fetchCart(id));
  }

  Future<int> addToCart(Book book) async {
    var quantity = 0;
    await _withCartLock(() async {
      final id = currentUser?.id;
      if (id != null) await _fetchCart(id);
      final current = quantityInCart(book);
      if (current >= maxCopies) return;
      quantity = current + 1;
      if (id != null) await _api.saveCartQuantity(book.id, quantity);
      if (currentUser?.id != id) throw StateError('Session changed.');
      _cart[book.id] = quantity;
      _changed();
    });
    return quantity;
  }

  Future<void> setQuantity(Book book, int quantity) async {
    await _withCartLock(() async {
      final id = currentUser?.id;
      final next = quantity.clamp(0, maxCopies).toInt();
      if (id != null) {
        await _fetchCart(id);
        await _api.saveCartQuantity(book.id, next);
      }
      if (currentUser?.id != id) throw StateError('Session changed.');
      if (next == 0) {
        _cart.remove(book.id);
      } else {
        _cart[book.id] = next;
      }
      _changed();
    });
  }

  Future<void> removeFromCart(Book book) => setQuantity(book, 0);

  // ======================================================================
  // Orders (local demo only Ã¢â‚¬â€ no payment is taken)
  // ======================================================================

  List<BookOrder> get orders => List.unmodifiable(_orders);

  Future<void> refreshOrders() async {
    final userId = currentUser?.id;
    if (userId == null) return;

    final loaded = <BookOrder>[];
    var offset = 0;

    while (true) {
      final records = await _api.getOrders(offset: offset, limit: 100);

      loaded.addAll(records.map(BookOrder.fromJson));

      if (records.length < 100) break;
      offset += records.length;
    }

    if (currentUser?.id != userId) return;

    _orders
      ..clear()
      ..addAll(loaded);

    notifyListeners();
  }

  bool _submittingOrder = false;

  Future<BookOrder?> placeOrder({
    required String name,
    required String email,
    required String phone,
    required String address,
    required String city,
    required String country,
    required String paymentMethod,
  }) async {
    final userId = currentUser?.id;
    final lines = cartLines;

    if (userId == null) {
      throw StateError('Please log in before placing an order.');
    }

    if (lines.isEmpty) {
      throw StateError('Your shopping cart is empty.');
    }

    if (cartBusy || _shelfSigningOut) {
      throw StateError('Please wait for the current cart operation.');
    }

    _submittingOrder = true;

    try {
      await _fetchCart(userId);
      if (jsonEncode(
            cartLines.map((l) => [l.book.id, l.quantity]).toList()
              ..sort((a, b) => a[0].toString().compareTo(b[0].toString())),
          ) !=
          jsonEncode(
            lines.map((l) => [l.book.id, l.quantity]).toList()
              ..sort((a, b) => a[0].toString().compareTo(b[0].toString())),
          )) {
        throw StateError('Cart changed. Review your cart before checkout.');
      }
      final payload = <String, dynamic>{
        'customer_name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'address': address.trim(),
        'city': city.trim(),
        'country': country.trim(),
        'payment_method': paymentMethod,
        'items': [
          for (final line in lines)
            {'book_id': line.book.id, 'quantity': line.quantity},
        ],
      };

      final prefs = _prefs;
      if (prefs == null) {
        throw StateError('Local storage is unavailable.');
      }

      final pendingKey = 'bookverse_pending_order_$userId';
      final fingerprint = jsonEncode(payload);
      final saved = prefs.getString(pendingKey);

      String requestId;

      if (saved != null) {
        final pending = jsonDecode(saved) as Map;

        if (pending['payload'] != fingerprint) {
          throw StateError(
            'A previous order is awaiting confirmation. '
            'Retry with the original checkout details.',
          );
        }

        requestId = pending['request_id'] as String;
      } else {
        final random = Random.secure();

        requestId = List.generate(
          16,
          (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
        ).join();

        final stored = await prefs.setString(
          pendingKey,
          jsonEncode({'request_id': requestId, 'payload': fingerprint}),
        );

        if (!stored) {
          throw StateError('Unable to save order request.');
        }
      }

      if (currentUser?.id != userId) {
        throw StateError('Your login session changed during checkout.');
      }

      payload['request_id'] = requestId;

      final response = await _api.createOrder(payload);
      final order = BookOrder.fromJson(response);

      if (currentUser?.id != userId) {
        throw StateError('Your login session changed during checkout.');
      }

      final alreadySaved = _orders.any(
        (item) => item.orderNumber == order.orderNumber,
      );

      if (!alreadySaved) {
        _orders.insert(0, order);

        for (final line in lines) {
          _log(ActivityType.ordered, line.book);
        }
      }

      try {
        await _fetchCart(userId);
      } catch (_) {
        // Order is confirmed; do not report it as failed due to a refresh.
        _cart.clear();
        debugPrint(
          'Order confirmed; refresh cart to retrieve remaining items.',
        );
      }
      _changed();
      await prefs.remove(pendingKey);

      return order;
    } finally {
      _submittingOrder = false;
    }
  }

  // ======================================================================
  // Reading progress and history
  // ======================================================================

  Future<void> _readingQueue = Future<void>.value();

  void _queueReading(String method, String path, [Map<String, dynamic>? body]) {
    final userId = currentUser?.id;
    if (userId == null || _shelfSigningOut) return;
    _readingQueue = _readingQueue
        .then((_) async {
          if (currentUser?.id != userId) return;
          await _api.readingWrite(method, path, body);
        })
        .catchError((Object error) {
          debugPrint('Reading synchronization failed: $error');
        });
  }

  Future<void> _restoreReading() async {
    final progress = await _api.readingData('progress');
    final history = await _api.readingData('history');
    final bookmarks = await _api.readingData('bookmarks');
    _progress.clear();
    for (final item in progress) {
      _progress[item['book_id'] as String] = (item['progress'] as num)
          .toDouble();
    }
    _history
      ..clear()
      ..addAll(
        history.map(
          (item) => ActivityEntry.fromJson({
            'type': item['activity_type'],
            'bookId': item['book_id'],
            'bookTitle': item['book_title'],
            'time': item['occurred_at'],
          }),
        ),
      );
    _bookmarks.clear();
    for (final item in bookmarks) {
      _bookmarks.putIfAbsent(item['book_id'] as String, () => []).add(item);
    }
    _changed();
  }

  List<ActivityEntry> get history => List.unmodifiable(_history);

  // ==========================================
  // Bookmarks
  // ==========================================

  final Map<String, List<Map<String, dynamic>>> _bookmarks = {};

  List<Map<String, dynamic>> bookmarksFor(Book book) {
    return List.unmodifiable(_bookmarks[book.id] ?? const []);
  }

  bool isBookmarked(Book book, int chapterNumber) {
    return (_bookmarks[book.id] ?? []).any(
      (item) => item['chapter_number'] == chapterNumber,
    );
  }

  void toggleBookmark(
    Book book, {
    required int chapterNumber,
    required String chapterTitle,
  }) {
    final items = _bookmarks.putIfAbsent(book.id, () => []);

    final existingIndex = items.indexWhere(
      (item) => item['chapter_number'] == chapterNumber,
    );

    if (existingIndex >= 0) {
      items.removeAt(existingIndex);
      _queueReading(
        'DELETE',
        'bookmarks/${Uri.encodeComponent(book.id)}/$chapterNumber',
      );
    } else {
      _queueReading(
        'PUT',
        'bookmarks/${Uri.encodeComponent(book.id)}/$chapterNumber',
        {'chapter_title': chapterTitle},
      );
      items.add({
        'chapter_number': chapterNumber,
        'chapter_title': chapterTitle,
        'saved_at': DateTime.now().toIso8601String(),
      });
    }

    _changed();
  }

  void removeBookmark(Book book, int chapterNumber) {
    _queueReading(
      'DELETE',
      'bookmarks/${Uri.encodeComponent(book.id)}/$chapterNumber',
    );
    _bookmarks[book.id]?.removeWhere(
      (item) => item['chapter_number'] == chapterNumber,
    );
    _changed();
  }

  double progressFor(Book book) => _progress[book.id] ?? 0.0;

  void saveProgress(Book book, double value) {
    _progress[book.id] = value < 0 ? 0.0 : (value > 1 ? 1.0 : value);
    _queueReading('PUT', 'progress/${Uri.encodeComponent(book.id)}', {
      'progress': _progress[book.id],
    });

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
    _queueReading('DELETE', 'history');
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

    _queueReading('POST', 'history/${Uri.encodeComponent(book.id)}', {
      'activity_type': type.name,
    });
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
    _bookmarks.clear();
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
      'bookmarks': _bookmarks,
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

      final savedBookmarks = data['bookmarks'] as Map<String, dynamic>? ?? {};

      for (final entry in savedBookmarks.entries) {
        final items = entry.value;

        if (items is List) {
          _bookmarks[entry.key] = items
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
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
