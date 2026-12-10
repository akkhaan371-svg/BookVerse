import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../mock/mock_users.dart';
import '../providers/book_store.dart';
import '../widgets/bookverse_widgets.dart';

/// Checks that text looks like an email address (name@site.com).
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
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _logIn(),
            decoration: InputDecoration(
              labelText: 'Password',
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
            validator: (value) => (value == null || value.isEmpty)
                ? 'Please enter your password.'
                : null,
          ),
          if (errorText != null) ...[
            const SizedBox(height: 14),
            AuthErrorBox(text: errorText!),
          ],
          const SizedBox(height: 20),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'New to BookVerse?',
                style: TextStyle(color: BvColors.muted),
              ),
              TextButton(
                onPressed: () =>
                    Navigator.pushReplacementNamed(context, '/signup'),
                child: const Text('Create an account'),
              ),
            ],
          ),
          const Divider(height: 28),
          const Text(
            'Try a demo reader',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final account in MockUsers.accounts)
                ActionChip(
                  avatar: CircleAvatar(
                    backgroundColor: BvColors.navy,
                    child: Text(
                      account.initials,
                      style: const TextStyle(
                        color: BvColors.gold,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  label: Text(account.name),
                  onPressed: () => setState(() {
                    email.text = account.email;
                    password.text = account.password;
                    errorText = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const InfoNote(
            text: MockUsers.disclosure,
            icon: Icons.shield_outlined,
          ),
        ],
      ),
    ),
  );

  Future<void> _logIn() async {
    setState(() => errorText = null);
    if (!formKey.currentState!.validate()) return;
    setState(() => loading = true);
    // A short pause so the loading spinner is visible (no server is called).
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    final store = context.read<BookStore>();
    final error = store.logIn(email.text, password.text);
    if (error != null) {
      setState(() {
        loading = false;
        errorText = error;
      });
      return;
    }
    Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
    showMessage(context, 'Welcome back, ${store.firstName}! Happy reading.');
  }
}

/// Red message box for login/sign-up errors (also used by SignupScreen).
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
