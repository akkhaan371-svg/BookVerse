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
          TextFormField(
            controller: name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Full name',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'Please enter your name.';
              if (text.length < 2) return 'Name must be at least 2 characters.';
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Email address',
              hintText: 'you@example.com',
              prefixIcon: Icon(Icons.alternate_email_rounded),
            ),
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'Please enter your email address.';
              if (!emailPattern.hasMatch(text)) {
                return 'Enter a valid email, e.g. name@example.com.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: password,
            obscureText: !showPassword,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Password',
              helperText: 'At least 6 characters, including a number.',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: showPassword ? 'Hide password' : 'Show password',
                onPressed: () => setState(() => showPassword = !showPassword),
                icon: Icon(
                  showPassword
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                ),
              ),
            ),
            validator: (value) {
              final text = value ?? '';
              if (text.length < 6) {
                return 'Password must be at least 6 characters.';
              }
              if (!text.contains(RegExp(r'[0-9]'))) {
                return 'Add at least one number.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: confirmPassword,
            obscureText: !showPassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _signUp(),
            decoration: const InputDecoration(
              labelText: 'Confirm password',
              prefixIcon: Icon(Icons.lock_reset_rounded),
            ),
            validator: (value) =>
                value != password.text ? 'Passwords do not match.' : null,
          ),
          if (errorText != null) ...[
            const SizedBox(height: 14),
            AuthErrorBox(text: errorText!),
          ],
          const SizedBox(height: 20),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Already a member?',
                style: TextStyle(color: BvColors.muted),
              ),
              TextButton(
                onPressed: () =>
                    Navigator.pushReplacementNamed(context, '/login'),
                child: const Text('Log in'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const InfoNote(
            text:
                'This is a local demo account for a student project. It is saved only on '
                'this device and is not verified with Google or any email service. '
                'Please use a demo password, never a real one.',
            icon: Icons.shield_outlined,
          ),
        ],
      ),
    ),
  );

  Future<void> _signUp() async {
    setState(() => errorText = null);
    if (!formKey.currentState!.validate()) return;
    setState(() => loading = true);
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    final store = context.read<BookStore>();
    final error = store.signUp(
      name: name.text,
      email: email.text,
      password: password.text,
    );
    if (error != null) {
      setState(() {
        loading = false;
        errorText = error;
      });
      return;
    }
    Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
    showMessage(
      context,
      'Welcome to BookVerse, ${store.firstName}! Your library card is ready.',
    );
  }
}
