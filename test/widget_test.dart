import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bookverse/app.dart';
import 'package:bookverse/mock/mock_books.dart';
import 'package:bookverse/mock/mock_users.dart';
import 'package:bookverse/providers/book_store.dart';

/// Creates a fresh store backed by an in-memory (fake) shared_preferences.
Future<BookStore> freshStore() async {
  final store = BookStore();
  await store.load();
  return store;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'catalogue has 150+ books, 20+ categories and a real cover for every book',
    () {
      expect(MockBooks.all.length, greaterThanOrEqualTo(150));
      expect(MockBooks.categories.length, greaterThanOrEqualTo(20));
      final ids = MockBooks.all.map((book) => book.id).toSet();
      expect(ids.length, MockBooks.all.length, reason: 'IDs must be unique');
      for (final book in MockBooks.all) {
        expect(MockBooks.categories, contains(book.category));
        expect(book.cover, isNotEmpty);
        expect(book.price, greaterThan(0));
        expect(
          File(book.cover).existsSync(),
          isTrue,
          reason: 'Missing cover ${book.cover}',
        );
      }
    },
  );

  test('demo users keep separate shelves, carts and orders', () async {
    final store = await freshStore();
    final ali = MockUsers.accounts[0];
    final nabi = MockUsers.accounts[1];
    final book = MockBooks.all.first;

    expect(store.logIn(ali.email, 'wrong-password'), isNotNull);
    expect(store.logIn(ali.email, ali.password), isNull);
    expect(store.addToShelf(book), isTrue);
    expect(
      store.addToShelf(book),
      isFalse,
      reason: 'no duplicates on the shelf',
    );
    store.addToCart(book);
    store.addToCart(book);
    expect(store.cartCount, 2);
    await store.logOut();
    expect(store.shelfBooks, isEmpty);

    expect(store.logIn(nabi.email, nabi.password), isNull);
    expect(store.shelfBooks, isEmpty, reason: "Nabi must not see Ali's shelf");
    expect(store.cartCount, 0);
    await store.logOut();

    // A brand-new store (like restarting the app) restores Ali's data.
    final restarted = await freshStore();
    expect(restarted.logIn(ali.email, ali.password), isNull);
    expect(restarted.shelfBooks.single.id, book.id);
    expect(restarted.cartCount, 2);
  });

  test('sign up rejects duplicate emails and logs the new reader in', () async {
    final store = await freshStore();
    expect(
      store.signUp(
        name: 'Test Reader',
        email: MockUsers.accounts[0].email,
        password: 'abc123',
      ),
      isNotNull,
    );
    expect(
      store.signUp(
        name: 'Test Reader',
        email: 'test@example.com',
        password: 'abc123',
      ),
      isNull,
    );
    expect(store.currentUser?.name, 'Test Reader');
  });

  test('placing an order empties the cart and saves the order', () async {
    final store = await freshStore();
    store.logIn(MockUsers.accounts[0].email, MockUsers.accounts[0].password);
    final book = MockBooks.all.first; // $6.99 -> delivery is charged
    store.addToCart(book);
    expect(store.deliveryCharge, BookStore.standardDelivery);
    final order = await store.placeOrder(
      name: 'Ali Khan',
      email: 'ali@example.com',
      phone: '+92 300 1234567',
      address: '12 Library Road',
      city: 'Islamabad',
      country: 'Pakistan',
      paymentMethod: 'Cash on Delivery',
    );
    expect(order, isNotNull);
    expect(
      order!.total,
      closeTo(book.price + BookStore.standardDelivery, 0.001),
    );
    expect(store.cartCount, 0);
    expect(store.orders, hasLength(1));
  });

  test('search and category filter', () async {
    final store = await freshStore();
    store.openBrowse(category: 'Hadith');
    expect(store.filteredBooks, isNotEmpty);
    expect(
      store.filteredBooks.every((book) => book.category == 'Hadith'),
      isTrue,
    );
    store.openBrowse(query: 'austen');
    expect(
      store.filteredBooks.every((book) => book.author == 'Jane Austen'),
      isTrue,
    );
    store.openBrowse(query: 'zzzz-no-such-book');
    expect(store.filteredBooks, isEmpty);
  });

  testWidgets(
    'login screen shows branding and a demo login opens the library',
    (tester) async {
      final store = await freshStore();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(value: store, child: const BookVerseApp()),
      );
      expect(find.text('Welcome back, reader'), findsOneWidget);
      expect(find.text('Open a Book.\nExplore a Universe.'), findsOneWidget);

      final demoChip = find.text(MockUsers.accounts[0].name);
      await tester.ensureVisible(demoChip);
      await tester.tap(demoChip);
      await tester.pump();
      final loginButton = find.widgetWithText(FilledButton, 'Log in');
      await tester.ensureVisible(loginButton);
      await tester.tap(loginButton);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(store.isLoggedIn, isTrue);
      expect(find.text('Find Your Next\nFavourite Book.'), findsOneWidget);
    },
  );
}
