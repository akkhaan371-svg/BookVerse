import 'book.dart';

/// One row in the cart: a book and how many copies the reader wants.
class CartLine {
  const CartLine({required this.book, required this.quantity});
  final Book book;
  final int quantity;
  double get total => book.price * quantity;
}

/// A purchased book inside a saved order. We copy the title and price so an
/// old order still shows what the reader paid even if the catalogue changes.
class OrderItem {
  const OrderItem({
    required this.bookId,
    required this.title,
    required this.author,
    required this.price,
    required this.quantity,
  });

  final String bookId;
  final String title;
  final String author;
  final double price;
  final int quantity;
  double get total => price * quantity;

  Map<String, dynamic> toJson() => {
    'bookId': bookId,
    'title': title,
    'author': author,
    'price': price,
    'quantity': quantity,
  };

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
    bookId: json['bookId'] as String? ?? '',
    title: json['title'] as String? ?? 'Unknown book',
    author: json['author'] as String? ?? '',
    price: (json['price'] as num?)?.toDouble() ?? 0,
    quantity: (json['quantity'] as num?)?.toInt() ?? 1,
  );
}

/// A demo order. No real payment, shipping or email ever happens.
class BookOrder {
  const BookOrder({
    required this.orderNumber,
    required this.placedOn,
    required this.items,
    required this.subtotal,
    required this.delivery,
    required this.total,
    required this.customerName,
    required this.email,
    required this.phone,
    required this.address,
    required this.city,
    required this.country,
    required this.paymentMethod,
    required this.status,
  });

  final String orderNumber;
  final DateTime placedOn;
  final List<OrderItem> items;
  final double subtotal;
  final double delivery;
  final double total;
  final String customerName;
  final String email;
  final String phone;
  final String address;
  final String city;
  final String country;
  final String paymentMethod;
  final String status;

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  Map<String, dynamic> toJson() => {
    'orderNumber': orderNumber,
    'placedOn': placedOn.toIso8601String(),
    'items': items.map((item) => item.toJson()).toList(),
    'subtotal': subtotal,
    'delivery': delivery,
    'total': total,
    'customerName': customerName,
    'email': email,
    'phone': phone,
    'address': address,
    'city': city,
    'country': country,
    'paymentMethod': paymentMethod,
    'status': status,
  };

  factory BookOrder.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List? ?? [];
    return BookOrder(
      orderNumber: json['orderNumber'] as String? ?? 'BV-UNKNOWN',
      placedOn: DateTime.tryParse(json['placedOn'] as String? ?? '') ?? DateTime.now(),
      items: rawItems.whereType<Map<String, dynamic>>().map(OrderItem.fromJson).toList(),
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
      delivery: (json['delivery'] as num?)?.toDouble() ?? 0,
      total: (json['total'] as num?)?.toDouble() ?? 0,
      customerName: json['customerName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      address: json['address'] as String? ?? '',
      city: json['city'] as String? ?? '',
      country: json['country'] as String? ?? '',
      paymentMethod: json['paymentMethod'] as String? ?? '',
      status: json['status'] as String? ?? 'Demo order placed',
    );
  }
}
