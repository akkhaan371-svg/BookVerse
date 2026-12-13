import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/format.dart';
import '../providers/book_store.dart';
import '../widgets/bookverse_widgets.dart';

/// Asks for confirmation, logs out, and returns to the login screen with the
/// whole navigation history removed (so Back cannot reopen the library).
Future<void> confirmLogOut(BuildContext context) async {
  final confirmed = await confirmAction(
    context,
    title: 'Log out of BookVerse?',
    message:
        'Your shelf, cart, orders and history stay saved on this device for next time.',
    confirmLabel: 'Log out',
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;
  final store = context.read<BookStore>();
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  // Leave the library first, then clear the session.
  navigator.pushNamedAndRemoveUntil('/login', (_) => false);
  await store.logOut();
  messenger.showSnackBar(
    const SnackBar(content: Text('You have logged out. See you soon!')),
  );
}

Future<void> confirmDeleteAccount(BuildContext context) async {
  final store = context.read<BookStore>();
  final controller = TextEditingController();
  var busy = false;
  String? error;
  try {
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => PopScope(
          canPop: !busy,
          child: AlertDialog(
            title: const Text('Permanently delete account?'),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Your account, library, reading history and demo orders will be permanently deleted. Enter your password to confirm.'),
              TextField(controller: controller, obscureText: true,
                enabled: !busy, decoration: const InputDecoration(labelText: 'Password')),
              if (error != null) Text(error!),
            ]),
            actions: [
              TextButton(onPressed: busy ? null : () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
              TextButton(onPressed: busy ? null : () async {
                if (controller.text.isEmpty) return;
                setState(() { busy = true; error = null; });
                try {
                  await store.deleteAccount(controller.text);
                  if (dialogContext.mounted) Navigator.pop(dialogContext, true);
                } catch (e) {
                  if (!dialogContext.mounted) return;
                  if (store.currentUser == null) {
                    Navigator.pop(dialogContext, true);
                    return;
                  }
                  setState(() { busy = false; error = e.toString(); });
                }
              }, child: Text(busy ? 'Deleting...' : 'Delete permanently')),
            ],
          ),
        ),
      ),
    );
    if (deleted == true && context.mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
    }
  } finally {
    controller.dispose();
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => Consumer<BookStore>(
    builder: (context, store, child) {
      final user = store.currentUser;
      if (user == null) return const Scaffold(body: SizedBox.shrink());
      final stats = [
        (Icons.bookmarks_rounded, '${store.shelfBooks.length}', 'On shelf'),
        (Icons.shopping_bag_rounded, '${store.cartCount}', 'In cart'),
        (Icons.receipt_long_rounded, '${store.orders.length}', 'Orders'),
        (Icons.history_rounded, '${store.history.length}', 'Activities'),
      ];
      final List<(IconData, String, String, VoidCallback)> menu = [
        (
          Icons.receipt_long_outlined,
          'My Orders',
          'Review demo orders and their status',
          () => Navigator.pushNamed(context, '/orders'),
        ),
        (
          Icons.history_rounded,
          'Reading History',
          'Books you opened, read, saved or ordered',
          () => Navigator.pushNamed(context, '/history'),
        ),
        (
          Icons.bookmarks_outlined,
          'My Shelf',
          'Your saved books',
          () => store.setTab(2),
        ),
        (
          Icons.explore_outlined,
          'Browse Books',
          'Search the whole catalogue',
          () => store.openBrowse(),
        ),
        (
          Icons.info_outline_rounded,
          'About BookVerse',
          'What this demo does and does not do',
          () => Navigator.pushNamed(context, '/about'),
        ),
      ];
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            PageBody(
              maxWidth: 760,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [BvColors.navy, BvColors.forest],
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 34,
                          backgroundColor: BvColors.gold,
                          child: Text(
                            user.initials,
                            style: const TextStyle(
                              color: BvColors.navyDark,
                              fontWeight: FontWeight.w800,
                              fontSize: 22,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.name,
                                style: BvText.title.copyWith(
                                  color: Colors.white,
                                  fontSize: 24,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user.email,
                                style: const TextStyle(color: Colors.white70),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Member since ${monthYearLabel(user.joinedOn)} · ID ${user.id}',
                                style: const TextStyle(
                                  color: BvColors.goldSoft,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      for (final stat in stats)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: BvCard(
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                                horizontal: 6,
                              ),
                              child: Column(
                                children: [
                                  Icon(stat.$1, color: BvColors.gold, size: 20),
                                  const SizedBox(height: 4),
                                  Text(
                                    stat.$2,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 18,
                                    ),
                                  ),
                                  Text(
                                    stat.$3,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: BvColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SectionTitle('My library'),
                  BvCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final item in menu)
                          ListTile(
                            leading: Icon(item.$1, color: BvColors.navy),
                            title: Text(
                              item.$2,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(item.$3),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: item.$4,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const InfoNote(
                    text:
                        'Your library is synchronized with the BookVerse server. '
                        'Passwords are hashed on the server. Orders are simulated.',
                    icon: Icons.phone_android_rounded,
                  ),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    onPressed: () => confirmLogOut(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: BvColors.danger,
                      side: const BorderSide(color: BvColors.danger),
                    ),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Log out'),
                  ),
                  if (!store.isAdmin)
                    TextButton(
                      onPressed: () => confirmDeleteAccount(context),
                      child: const Text('Delete Account', style: TextStyle(color: BvColors.danger)),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}
