import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../providers/book_store.dart';
import '../widgets/bookverse_widgets.dart';

/// Checks that text looks like an email address.
final RegExp emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final formKey = GlobalKey<FormState>();

  final email = TextEditingController();
  final password = TextEditingController();

  bool showPassword = false;
  bool loading = false;
  String? errorText;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AuthLayout(
    child: Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Welcome back, reader', style: BvText.title),

          const SizedBox(height: 6),

          const Text(
            'Log in to return to your shelf, your reading and your orders.',
            style: TextStyle(color: BvColors.muted, height: 1.4),
          ),

          const SizedBox(height: 24),

          // Email field
          TextFormField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'Email address',
              hintText: 'you@example.com',
              prefixIcon: Icon(Icons.alternate_email_rounded),
            ),
            validator: (value) {
              final text = value?.trim() ?? '';

              if (text.isEmpty) {
                return 'Please enter your email address.';
              }

              if (!emailPattern.hasMatch(text)) {
                return 'Enter a valid email, e.g. name@example.com.';
              }

              return null;
            },
          ),

          const SizedBox(height: 14),

          // Password field
          TextFormField(
            controller: password,
            obscureText: !showPassword,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => _logIn(),
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: showPassword ? 'Hide password' : 'Show password',
                onPressed: () {
                  setState(() {
                    showPassword = !showPassword;
                  });
                },
                icon: Icon(
                  showPassword
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                ),
              ),
            ),
            validator: (value) {
              if ((value ?? '').isEmpty) {
                return 'Please enter your password.';
              }

              return null;
            },
          ),

          // Backend error message
          if (errorText != null) ...[
            const SizedBox(height: 14),
            AuthErrorBox(text: errorText!),
          ],

          const SizedBox(height: 20),

          // Login button
          FilledButton(
            onPressed: loading ? null : _logIn,
            child: loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : const Text('Log in'),
          ),

          const SizedBox(height: 12),

          // Signup navigation
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'New to BookVerse?',
                style: TextStyle(color: BvColors.muted),
              ),
              TextButton(
                onPressed: loading
                    ? null
                    : () {
                        Navigator.pushReplacementNamed(context, '/signup');
                      },
                child: const Text('Create an account'),
              ),
            ],
          ),

          const Divider(height: 28),

          const InfoNote(
            text:
                'Your BookVerse account is authenticated securely '
                'through the BookVerse API. Your password is not '
                'saved in the local library.',
            icon: Icons.shield_outlined,
          ),
        ],
      ),
    ),
  );

  // ======================================================================
  // REAL BACKEND LOGIN
  // ======================================================================

  Future<void> _logIn() async {
    setState(() {
      errorText = null;
    });

    if (!formKey.currentState!.validate()) return;

    setState(() {
      loading = true;
    });

    final store = context.read<BookStore>();

    // Authenticate with FastAPI.
    final error = await store.logIn(email.text.trim(), password.text);

    if (!mounted) return;

    // Display backend error.
    if (error != null) {
      setState(() {
        loading = false;
        errorText = error;
      });

      return;
    }

    // Login successful.
    Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);

    showMessage(context, 'Welcome back, ${store.firstName}! Happy reading.');
  }
}

/// Red message box for login/sign-up errors.
class AuthErrorBox extends StatelessWidget {
  const AuthErrorBox({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: BvColors.danger.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: BvColors.danger.withValues(alpha: 0.4)),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.error_outline_rounded,
          color: BvColors.danger,
          size: 20,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: const TextStyle(color: BvColors.danger)),
        ),
      ],
    ),
  );
}
