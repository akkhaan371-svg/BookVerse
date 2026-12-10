import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'providers/book_store.dart';

/// App entry point.
///
/// 1. Make sure Flutter is ready before we use plugins (shared_preferences).
/// 2. Create the one BookStore and load saved accounts and libraries.
/// 3. Give the store to every screen with ChangeNotifierProvider.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = BookStore();
  await store.load();
  runApp(
    ChangeNotifierProvider.value(
      value: store,
      child: BookVerseApp(startSignedIn: store.isLoggedIn),
    ),
  );
}
