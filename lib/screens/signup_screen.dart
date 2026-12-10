import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../providers/book_store.dart';
import '../widgets/bookverse_widgets.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final formKey = GlobalKey<FormState>();

  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();

  bool showPassword = false;
  bool loading = false;
  String? errorText;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AuthLayout(
    child: Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Create your library card', style: BvText.title),

          const SizedBox(height: 6),

          const Text(
            'Join BookVerse to save books, track your reading and place demo orders.',
            style: TextStyle(color: BvColors.muted, height: 1.4),
          ),

          const SizedBox(height: 24),

          // Full name
          TextFormField(
            controller: name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            decoration: const InputDecoration(
              labelText: 'Full name',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            validator: (value) {
              final text = value?.trim() ?? '';

              if (text.isEmpty) {
                return 'Please enter your name.';
              }

              if (text.length < 2) {
                return 'Name must be at least 2 characters.';
              }

              return null;
            },
          ),

          const SizedBox(height: 14),

          // Email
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

          // Password
          TextFormField(
            controller: password,
            obscureText: !showPassword,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(
              labelText: 'Password',
              helperText: 'At least 10 characters, including a number.',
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
              final text = value ?? '';

              if (text.length < 10) {
                return 'Password must be at least 10 characters.';
              }

              if (text.length > 128) {
                return 'Password cannot exceed 128 characters.';
              }

              if (!text.contains(RegExp(r'[0-9]'))) {
                return 'Add at least one number.';
              }

              return null;
            },
          ),

          const SizedBox(height: 14),

          // Confirm password
          TextFormField(
            controller: confirmPassword,
            obscureText: !showPassword,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            onFieldSubmitted: (_) => _signUp(),
            decoration: const InputDecoration(
              labelText: 'Confirm password',
              prefixIcon: Icon(Icons.lock_reset_rounded),
            ),
            validator: (value) {
              if (value != password.text) {
                return 'Passwords do not match.';
              }

              return null;
            },
          ),

          // Backend error
          if (errorText != null) ...[
            const SizedBox(height: 14),
            AuthErrorBox(text: errorText!),
          ],

          const SizedBox(height: 20),

          // Register button
          FilledButton(
            onPressed: loading ? null : _signUp,
            child: loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : const Text('Create account'),
          ),

          const SizedBox(height: 12),

          // Login navigation
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Already a member?',
                style: TextStyle(color: BvColors.muted),
              ),
              TextButton(
                onPressed: loading
                    ? null
                    : () {
                        Navigator.pushReplacementNamed(context, '/login');
                      },
                child: const Text('Log in'),
              ),
            ],
          ),

          const SizedBox(height: 8),

          const InfoNote(
            text:
                'Your account is registered with the BookVerse '
                'backend. Your authentication tokens are stored '
                'separately from your local reading library.',
            icon: Icons.shield_outlined,
          ),
        ],
      ),
    ),
  );

  // ======================================================================
  // REAL FASTAPI REGISTRATION
  // ======================================================================

  Future<void> _signUp() async {
    setState(() {
      errorText = null;
    });

    if (!formKey.currentState!.validate()) return;

    setState(() {
      loading = true;
    });

    final store = context.read<BookStore>();

    // Register account using the actual backend.
    final String? error = await store.signUp(
      name: name.text.trim(),
      email: email.text.trim(),
      password: password.text,
    );

    if (!mounted) return;

    // Show backend error if registration fails.
    if (error != null) {
      setState(() {
        loading = false;
        errorText = error;
      });

      return;
    }

    // Registration successful.
    Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);

    showMessage(
      context,
      'Welcome to BookVerse, ${store.firstName}! Your library card is ready.',
    );
  }
}
