import 'dart:io';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bookverse/app.dart';
import 'package:bookverse/mock/mock_books.dart';
import 'package:bookverse/providers/book_store.dart';
import 'package:bookverse/services/api_service.dart';

class FakeBackend {
  final users = <String, Map<String, dynamic>>{};
  final shelves = <String, Set<String>>{};
  final carts = <String, Map<String, int>>{};
  final orders = <String, List<Map<String, dynamic>>>{};
  FakeBackend() {
    addUser('ali@example.com', 'Ali');
    addUser('nabi@example.com', 'Nabi');
  }
  void addUser(String email, String name) {
    users[email] = {
      'id': email,
      'name': name,
      'email': email,
      'role': 'reader',
    };
  }

  Map<String, dynamic> bookJson(String id) {
    final b = MockBooks.all.firstWhere((b) => b.id == id);
    return {
      'id': b.id,
      'title': b.title,
      'author': b.author,
      'summary': b.summary,
      'cover_ref': b.cover,
      'price': b.price,
      'access_type': b.access.name,
      'featured': b.featured,
      'category_id': MockBooks.categories.indexOf(b.category) + 1,
    };
  }

  http.Response reply(Object data, [int status = 200]) => http.Response(
    jsonEncode(data),
    status,
    headers: {'content-type': 'application/json'},
  );
  http.Response handle(http.Request r) {
    final path = r.url.path;
    final method = r.method;
    final body = r.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(r.body) as Map<String, dynamic>;
    if (path == '/categories') {
      return reply([
        for (var i = 0; i < MockBooks.categories.length; i++)
          {'id': i + 1, 'name': MockBooks.categories[i], 'display_order': i},
      ]);
    }
    if (path == '/books') {
      final offset = int.parse(r.url.queryParameters['offset'] ?? '0');
      return reply(
        MockBooks.all
            .skip(offset)
            .take(100)
            .map((b) => bookJson(b.id))
            .toList(),
      );
    }
    if (path == '/auth/login' || path == '/auth/register') {
      final email = body['email'] as String;
      if (path.endsWith('register')) {
        if (users.containsKey(email)) {
          return reply({'detail': 'Email already registered'}, 409);
        }
        addUser(email, body['name'] as String);
      } else if (!users.containsKey(email) ||
          body['password'] != 'TestPass123!') {
        return reply({'detail': 'Invalid credentials'}, 401);
      }
      return reply({
        'user': users[email],
        'tokens': {'access_token': email, 'refresh_token': email},
      });
    }
    if (path == '/auth/logout') return reply({'message': 'Logged out'});
    final auth = r.headers['authorization'] ?? '';
    final email = auth.replaceFirst('Bearer ', '');
    if (!users.containsKey(email)) {
      return reply({'detail': 'Unauthorized'}, 401);
    }
    final shelf = shelves.putIfAbsent(email, () => <String>{});
    final cart = carts.putIfAbsent(email, () => <String, int>{});
    final history = orders.putIfAbsent(email, () => <Map<String, dynamic>>[]);
    if (path == '/auth/me') return reply(users[email]!);
    if (path == '/library/shelf') return reply(shelf.map(bookJson).toList());
    if (path.startsWith('/library/shelf/')) {
      final id = r.url.pathSegments.last;
      if (method == 'POST') {
        shelf.add(id);
      } else {
        shelf.remove(id);
      }
      return reply({});
    }
    if (path == '/library/cart') {
      return reply([
        for (final e in cart.entries)
          {'book': bookJson(e.key), 'quantity': e.value},
      ]);
    }
    if (path.startsWith('/library/cart/')) {
      final id = r.url.pathSegments.last;
      if (method == 'DELETE') {
        cart.remove(id);
      } else {
        cart[id] = body['quantity'] as int;
      }
      return reply({});
    }
    if ([
          '/library/progress',
          '/library/history',
          '/library/bookmarks',
        ].contains(path) &&
        method == 'GET') {
      return reply([]);
    }
    if (path.startsWith('/library/history/') && method == 'POST') {
      return reply({});
    }
    if (path == '/orders' && method == 'GET') return reply(history);
    if (path == '/orders' && method == 'POST') {
      expect(body['request_id'], matches(RegExp(r'^[a-f0-9]{32}$')));
      final items = <Map<String, dynamic>>[];
      double subtotal = 0;
      for (final line in body['items'] as List) {
        final id = line['book_id'] as String;
        final qty = line['quantity'] as int;
        expect(cart[id], qty);
        final b = MockBooks.all.firstWhere((b) => b.id == id);
        subtotal += b.price * qty;
        items.add({
          'bookId': id,
          'title': b.title,
          'author': b.author,
          'price': b.price,
          'quantity': qty,
        });
        cart.remove(id);
      }
      final delivery = subtotal >= 50 ? 0.0 : 4.99;
      final order = <String, dynamic>{
        'orderNumber': 'TEST-${history.length + 1}',
        'placedOn': '2026-01-01T00:00:00Z',
        'items': items,
        'subtotal': subtotal,
        'delivery': delivery,
        'total': subtotal + delivery,
        'customerName': body['customer_name'],
        'email': body['email'],
        'phone': body['phone'],
        'address': body['address'],
        'city': body['city'],
        'country': body['country'],
        'paymentMethod': body['payment_method'],
        'status': 'Demo order placed',
      };
      history.add(order);
      return reply(order, 201);
    }
    throw StateError('Unexpected mock request: $method $path');
  }

  BookStore store() => BookStore(
    api: ApiService(
      client: MockClient((r) async => handle(r)),
      baseUrl: 'https://bookverse.test',
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeBackend backend;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    backend = FakeBackend();
  });
  Future<BookStore> freshStore() async {
    final store = backend.store();
    await store.load();
    expect(store.isCatalogueFromBackend, isTrue, reason: store.catalogueError);
    return store;
  }

  test('catalogue and cover assets', () {
    expect(MockBooks.all.length, greaterThanOrEqualTo(150));
    expect(MockBooks.categories.length, greaterThanOrEqualTo(20));
    expect(MockBooks.all.map((b) => b.id).toSet().length, MockBooks.all.length);
    for (final b in MockBooks.all) {
      expect(MockBooks.categories, contains(b.category));
      expect(b.price, greaterThan(0));
      expect(File(b.cover).existsSync(), isTrue, reason: b.cover);
    }
  });
  test('separate user libraries and restart', () async {
    final s = await freshStore();
    final b = s.books.first;
    expect(await s.logIn('ali@example.com', 'wrong'), 'Invalid credentials');
    expect(await s.logIn('ali@example.com', 'TestPass123!'), isNull);
    expect(await s.addToShelf(b), isTrue);
    expect(await s.addToShelf(b), isFalse);
    await s.addToCart(b);
    await s.addToCart(b);
    expect(s.cartCount, 2);
    await s.logOut();
    expect(s.shelfBooks, isEmpty);
    expect(await s.logIn('nabi@example.com', 'TestPass123!'), isNull);
    expect(s.shelfBooks, isEmpty);
    expect(s.cartCount, 0);
    expect(s.orders, isEmpty);
    await s.logOut();
    final restarted = await freshStore();
    expect(await restarted.logIn('ali@example.com', 'TestPass123!'), isNull);
    expect(restarted.shelfBooks.single.id, b.id);
    expect(restarted.cartCount, 2);
    await restarted.logOut();
  });
  test('registration and duplicate email', () async {
    final s = await freshStore();
    expect(
      await s.signUp(
        name: 'Test Reader',
        email: 'ali@example.com',
        password: 'TestPass123!',
      ),
      'Email already registered',
    );
    expect(
      await s.signUp(
        name: 'Test Reader',
        email: 'test@example.com',
        password: 'TestPass123!',
      ),
      isNull,
    );
    expect(s.currentUser?.name, 'Test Reader');
    await s.logOut();
  });
  test('checkout clears cart and restores order', () async {
    final s = await freshStore();
    expect(await s.logIn('ali@example.com', 'TestPass123!'), isNull);
    final b = s.books.firstWhere((b) => b.price > 0 && b.price < 50);
    await s.addToCart(b);
    expect(s.deliveryCharge, BookStore.standardDelivery);
    final order = await s.placeOrder(
      name: 'Test Reader',
      email: 'ali@example.com',
      phone: '03001234567',
      address: '12 Test Road',
      city: 'Islamabad',
      country: 'Pakistan',
      paymentMethod: 'Cash on Delivery',
    );
    expect(order, isNotNull);
    expect(order!.total, closeTo(b.price + BookStore.standardDelivery, 0.001));
    expect(s.cartCount, 0);
    expect(s.orders, hasLength(1));
    await s.logOut();
    expect(await s.logIn('nabi@example.com', 'TestPass123!'), isNull);
    expect(s.orders, isEmpty);
    await s.logOut();
    expect(await s.logIn('ali@example.com', 'TestPass123!'), isNull);
    expect(s.orders.single.orderNumber, order.orderNumber);
    expect(s.cartCount, 0);
    await s.logOut();
  });
  test('search and category filter', () async {
    final s = await freshStore();
    s.openBrowse(category: 'Hadith');
    expect(s.filteredBooks, isNotEmpty);
    expect(s.filteredBooks.every((b) => b.category == 'Hadith'), isTrue);
    s.openBrowse(query: 'austen');
    expect(s.filteredBooks, isNotEmpty);
    expect(
      s.filteredBooks.every((b) => b.author.toLowerCase().contains('austen')),
      isTrue,
    );
    s.openBrowse(query: 'zzzz-no-such-book');
    expect(s.filteredBooks, isEmpty);
  });
  testWidgets('login screen and branding', (tester) async {
    final s = backend.store();
    await tester.runAsync(() async {
      await s.load();
    });
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ChangeNotifierProvider.value(value: s, child: const BookVerseApp()),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Welcome back, reader'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
    expect(s.isLoggedIn, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
