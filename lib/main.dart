import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'providers/book_store.dart';
import 'widgets/bookverse_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _Startup());
}

class _Startup extends StatefulWidget {
  const _Startup();
  @override
  State<_Startup> createState() => _StartupState();
}

class _StartupState extends State<_Startup> {
  final BookStore _store = BookStore();
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await _store.load();
      if (mounted) setState(() => _ready = true);
    } catch (error) {
      debugPrint('BookVerse startup failed: $error');
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) {
      return ChangeNotifierProvider.value(
        value: _store,
        child: BookVerseApp(startSignedIn: _store.isLoggedIn),
      );
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BookVerse',
      home: Scaffold(
        backgroundColor: const Color(0xFF0B1F3A),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BookVerseLogo(size: 132, showName: false, light: true),
                  const SizedBox(height: 24),
                  const Text(
                    'BookVerse',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Playfair',
                      fontSize: 38,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Open a Book. Explore a Universe.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFFD4A72C), fontSize: 16),
                  ),
                  const SizedBox(height: 36),
                  if (_failed) ...[
                    const Text(
                      'Unable to initialize BookVerse.',
                      style: TextStyle(color: Colors.white),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() => _failed = false);
                        _load();
                      },
                      child: const Text(
                        'Retry',
                        style: TextStyle(color: Color(0xFFD4A72C)),
                      ),
                    ),
                  ] else ...[
                    const CircularProgressIndicator(color: Color(0xFFD4A72C)),
                    const SizedBox(height: 16),
                    const Text(
                      'Loading BookVerse...',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
