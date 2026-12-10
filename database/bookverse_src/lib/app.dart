import 'package:material_ui/material_ui.dart';

import 'core/app_theme.dart';
import 'screens/about_screen.dart';
import 'screens/app_shell.dart';
import 'screens/book_details_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/checkout_screen.dart';
import 'screens/history_screen.dart';
import 'screens/login_screen.dart';
import 'screens/orders_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/reading_screen.dart';
import 'screens/shelf_screen.dart';
import 'screens/signup_screen.dart';

/// MaterialApp, theme and named routes (same pattern as the teacher's app.dart).
class BookVerseApp extends StatelessWidget {
  const BookVerseApp({this.startSignedIn = false, super.key});

  /// True when main() restored a saved session: start on the library,
  /// otherwise start on the login screen.
  final bool startSignedIn;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BookVerse — Online Books Library',
      debugShowCheckedModeBanner: false,
      theme: buildBookVerseTheme(),
      home: startSignedIn ? const AppShell() : const LoginScreen(),
      routes: {
        '/login': (_) => const LoginScreen(),
        '/signup': (_) => const SignupScreen(),
        '/home': (_) => const AppShell(),
        '/shelf': (_) => const ShelfScreen(),
        '/history': (_) => const HistoryScreen(),
        '/cart': (_) => const CartScreen(),
        '/checkout': (_) => const CheckoutScreen(),
        '/orders': (_) => const OrdersScreen(),
        '/profile': (_) => const ProfileScreen(),
        '/about': (_) => const AboutScreen(),
      },
      // Routes that need a book ID as an argument.
      onGenerateRoute: (settings) {
        final bookId = settings.arguments is String
            ? settings.arguments as String
            : '';
        if (settings.name == '/book') {
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => BookDetailsScreen(bookId: bookId),
          );
        }
        if (settings.name == '/read') {
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => ReadingScreen(bookId: bookId),
          );
        }
        return null;
      },
    );
  }
}
