import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../mock/mock_books.dart';
import '../mock/mock_users.dart';
import '../models/activity.dart';
import '../models/app_user.dart';
import '../models/book.dart';
import '../models/order.dart';

/// Sort choices on the Browse screen.
enum SortOption {
  recommended('Recommended'),
  titleAZ('Title A–Z'),
  priceLow('Price: low to high'),
  priceHigh('Price: high to low');

  const SortOption(this.label);
  final String label;
}

/// The single shared "brain" of BookVerse (like FinanceStore in the teacher
/// project). Screens read data from it and call its methods; every method
/// that changes data calls notifyListeners() so the UI rebuilds.
///
/// Privacy rule: only the SIGNED-IN user's shelf, cart, orders and history are
/// ever loaded into memory. Logging out clears them, so one demo user can never
/// see another user's data.
class BookStore extends ChangeNotifier {
  static const String allCategories = 'All';
  static const double freeDeliveryFrom = 50;
  static const double standardDelivery = 4.99;
  static const int maxCopies = 10;

  // Keys used for local storage (shared_preferences).
  static const String _usersKey = 'bookverse_users';
  static const String _sessionKey = 'bookverse_session';
  static String _libraryKey(String userId) => 'bookverse_library_$userId';

  SharedPreferences? _prefs;

  /// The whole catalogue (180 books) from lib/mock/mock_books.dart.
  final List<Book> books = MockBooks.all;
  final List<String> categories = MockBooks.categories;

  // ---------------- Accounts ----------------
  final List<AppUser> _users = [];
  AppUser? currentUser;
  bool get isLoggedIn => currentUser != null;
  String get firstName => (currentUser?.name ?? 'Reader').split(' ').first;

  // ---------------- The signed-in user's library ----------------
  final List<String> _shelf = []; // book IDs, newest first
  final Map<String, int> _cart = {}; // book ID -> number of copies
  final List<BookOrder> _orders = []; // newest first
  final List<ActivityEntry> _history = []; // newest first
  final Map<String, double> _progress = {}; // book ID -> 0.0 .. 1.0

  // ---------------- Navigation and Browse screen state ----------------
  int tabIndex = 0;
  String browseQuery = '';
  String browseCategory = allCategories;
  SortOption sortOption = SortOption.recommended;

  /// Increases every time another screen opens Browse with a new search, so
  /// the Browse search box knows it must show the new text.
  int browseVersion = 0;

  // ======================================================================
  // Startup
  // ======================================================================

  /// Called once in main() before the app starts.
  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    _users
      ..clear()
      ..addAll(MockUsers.accounts);
    for (final saved in _readJsonList(_usersKey)) {
      final user = AppUser.fromJson(saved);
      if (user.email.isNotEmpty && _findUser(user.email) == null) {
        _users.add(user);
      }
    }
    // Restore the last signed-in user, if any.
    final savedUserId = _prefs?.getString(_sessionKey);
    for (final user in _users) {
      if (user.id == savedUserId) {
        _startSession(user);
        break;
      }
    }
    notifyListeners();
  }

  // ======================================================================
  // Login, sign up and log out (local demo only)
  // ======================================================================

  /// Returns null when login works, otherwise an error message to show.
  String? logIn(String email, String password) {
    final user = _findUser(email);
    if (user == null) {
      return 'No BookVerse account uses this email. Please sign up first.';
    }
    if (user.password != password) {
      return 'That password is not correct. Please try again.';
    }
    _startSession(user);
    notifyListeners();
    return null;
  }

  /// Creates a local demo account and signs in. Returns an error message if
  /// the email is already used.
  String? signUp({
    required String name,
    required String email,
    required String password,
  }) {
    if (_findUser(email) != null) {
      return 'An account with this email already exists. Please log in.';
    }
    final now = DateTime.now();
    final user = AppUser(
      id: 'BV-U${now.millisecondsSinceEpoch}',
      name: name.trim(),
      email: email.trim().toLowerCase(),
      password: password,
      joinedOn: now.toIso8601String().substring(0, 10),
    );
    _users.add(user);
    _prefs?.setString(
      _usersKey,
      jsonEncode(_users.map((item) => item.toJson()).toList()),
    );
    _startSession(user);
    notifyListeners();
    return null;
  }

  Future<void> logOut() async {
    _saveLibrary();
    currentUser = null;
    _clearLibrary();
    _resetBrowse();
    tabIndex = 0;
    await _prefs?.remove(_sessionKey);
    notifyListeners();
  }

  AppUser? _findUser(String email) {
    final wanted = email.trim().toLowerCase();
    for (final user in _users) {
      if (user.email.toLowerCase() == wanted) return user;
    }
    return null;
  }

  void _startSession(AppUser user) {
    currentUser = user;
    _prefs?.setString(_sessionKey, user.id);
    _loadLibrary(user.id);
    _resetBrowse();
    tabIndex = 0;
  }

  // ======================================================================
  // Catalogue helpers
  // ======================================================================

  /// Finds a book by ID. Returns null if it does not exist.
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

  /// Books from the same categories as the reader's shelf. New readers get
  /// free classics instead.
  List<Book> get recommendedBooks {
    final likedCategories = shelfBooks.map((book) => book.category).toSet();
    final picks = books
        .where((book) => likedCategories.contains(book.category) && !isOnShelf(book))
        .take(12)
        .toList();
    return picks.isNotEmpty ? picks : freeBooks;
  }

  List<Book> similarTo(Book book) => books
      .where((other) => other.category == book.category && other.id != book.id)
      .toList();

  // ======================================================================
  // Search, category filter and sorting (Browse screen)
  // ======================================================================

  List<Book> get filteredBooks {
    final query = browseQuery.trim().toLowerCase();
    final results = books.where((book) {
      final inCategory =
          browseCategory == allCategories || book.category == browseCategory;
      final matchesSearch = query.isEmpty ||
          book.title.toLowerCase().contains(query) ||
          book.author.toLowerCase().contains(query) ||
          book.category.toLowerCase().contains(query) ||
          book.tags.any((tag) => tag.toLowerCase().contains(query));
      return inCategory && matchesSearch;
    }).toList();

    switch (sortOption) {
      case SortOption.recommended:
        // Featured books first, then catalogue order.
        results.sort((a, b) {
          if (a.featured != b.featured) return a.featured ? -1 : 1;
          return a.id.compareTo(b.id);
        });
      case SortOption.titleAZ:
        results.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      case SortOption.priceLow:
        results.sort((a, b) => a.price.compareTo(b.price));
      case SortOption.priceHigh:
        results.sort((a, b) => b.price.compareTo(a.price));
    }
    return results;
  }

  /// Switches to the Browse tab with a search and/or category already chosen.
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

  /// Returns false if the book was already on the shelf (no duplicates).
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
      if (book != null) lines.add(CartLine(book: book, quantity: entry.value));
    }
    return lines;
  }

  /// Total number of copies in the cart (shown on the cart badge).
  int get cartCount => _cart.values.fold(0, (sum, quantity) => sum + quantity);
  int quantityInCart(Book book) => _cart[book.id] ?? 0;

  double get cartSubtotal => cartLines.fold(0, (sum, line) => sum + line.total);

  /// Free delivery from $50, otherwise a flat demo fee.
  double get deliveryCharge =>
      _cart.isEmpty || cartSubtotal >= freeDeliveryFrom ? 0.0 : standardDelivery;

  double get cartTotal => cartSubtotal + deliveryCharge;

  /// Adds one copy. Returns the new quantity, or 0 when the limit is reached.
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
  // Orders (demo only — no payment is taken)
  // ======================================================================

  List<BookOrder> get orders => List.unmodifiable(_orders);

  /// Turns the cart into a saved demo order and empties the cart.
  /// Returns null if nobody is signed in or the cart is empty.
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
      progressFor(book) > 0 ? ActivityType.resumedReading : ActivityType.startedReading,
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
    // Skip exact repeats within one minute so history stays readable.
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
      ActivityEntry(type: type, bookId: book.id, bookTitle: book.title, time: now),
    );
    if (_history.length > 100) _history.removeLast();
  }

  // ======================================================================
  // Local storage (shared_preferences)
  // ======================================================================

  /// Save, then tell the UI to rebuild.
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

  /// Saves the signed-in user's library as one JSON text value.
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

  /// Loads one user's library. Damaged data is ignored instead of crashing.
  void _loadLibrary(String userId) {
    _clearLibrary();
    final raw = _prefs?.getString(_libraryKey(userId));
    if (raw == null || raw.isEmpty) return;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      for (final id in data['shelf'] as List? ?? []) {
        if (id is String && findBook(id) != null) _shelf.add(id);
      }
      final cart = data['cart'] as Map<String, dynamic>? ?? {};
      for (final entry in cart.entries) {
        final quantity = (entry.value as num?)?.toInt() ?? 0;
        if (findBook(entry.key) != null && quantity > 0) {
          _cart[entry.key] = quantity > maxCopies ? maxCopies : quantity;
        }
      }
      for (final item in data['orders'] as List? ?? []) {
        if (item is Map<String, dynamic>) _orders.add(BookOrder.fromJson(item));
      }
      for (final item in data['history'] as List? ?? []) {
        if (item is Map<String, dynamic>) _history.add(ActivityEntry.fromJson(item));
      }
      final progress = data['progress'] as Map<String, dynamic>? ?? {};
      for (final entry in progress.entries) {
        final value = entry.value;
        if (value is num) _progress[entry.key] = value.toDouble();
      }
    } catch (error) {
      debugPrint('BookVerse: could not read saved data ($error). Starting fresh.');
      _clearLibrary();
    }
  }

  List<Map<String, dynamic>> _readJsonList(String key) {
    final raw = _prefs?.getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded.whereType<Map<String, dynamic>>().toList();
    } catch (error) {
      debugPrint('BookVerse: could not read $key ($error).');
      return [];
    }
  }
}
