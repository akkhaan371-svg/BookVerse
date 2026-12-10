import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../mock/mock_books.dart';
import '../models/book.dart';

// Reusable BookVerse building blocks, in the style of the teacher's
// owl_widgets.dart. Screens combine these instead of repeating styles.

/// The BookVerse logo: an open book with a small star above it
/// ("a universe inside a book"), drawn with Flutter widgets — no image file.
class BookVerseLogo extends StatelessWidget {
  const BookVerseLogo({
    this.size = 44,
    this.showName = true,
    this.light = false,
    super.key,
  });

  final double size;
  final bool showName;

  /// Use light = true on dark backgrounds (white name text).
  final bool light;

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [BvColors.navy, BvColors.forest],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: BvColors.gold, width: 1.5),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: size * 0.14),
            child: Icon(
              Icons.auto_stories_rounded,
              color: BvColors.gold,
              size: size * 0.56,
            ),
          ),
          Positioned(
            top: size * 0.1,
            child: Icon(
              Icons.auto_awesome,
              color: BvColors.goldSoft,
              size: size * 0.26,
            ),
          ),
        ],
      ),
    );
    if (!showName) return mark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: size * 0.25),
        Text(
          'Book',
          style: TextStyle(
            fontFamily: headingFont,
            fontWeight: FontWeight.w700,
            fontSize: size * 0.52,
            color: light ? Colors.white : BvColors.ink,
          ),
        ),
        Text(
          'Verse',
          style: TextStyle(
            fontFamily: headingFont,
            fontWeight: FontWeight.w700,
            fontSize: size * 0.52,
            color: BvColors.gold,
          ),
        ),
      ],
    );
  }
}

/// Shared layout for Login and Sign Up. Wide screens get a brand panel on the
/// left and the form on the right; phones get a brand header above the form.
class AuthLayout extends StatelessWidget {
  const AuthLayout({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final formCard = Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: BvColors.border),
        boxShadow: [
          BoxShadow(
            color: BvColors.navy.withValues(alpha: 0.08),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: child,
    );
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 900) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Expanded(flex: 11, child: _BrandPanel()),
                Expanded(
                  flex: 9,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(40),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: formCard,
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
          return SingleChildScrollView(
            child: Column(
              children: [
                const _BrandPanel(compact: true),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: formCard,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel({this.compact = false});
  final bool compact;

  static const _message =
      'Your library of timeless classics, the Quran and Hadith, science, business '
      'and stories for every age. Save books to your shelf, read a preview and order '
      'a printed copy — all in one place.';

  @override
  Widget build(BuildContext context) {
    final stats = Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _StatPill(value: '${MockBooks.all.length}+', label: 'Books'),
        _StatPill(value: '${MockBooks.categories.length}', label: 'Categories'),
        const _StatPill(value: 'Free', label: 'Classics'),
      ],
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        BookVerseLogo(size: compact ? 44 : 60, light: true),
        SizedBox(height: compact ? 22 : 44),
        Text(
          'Open a Book.\nExplore a Universe.',
          style: BvText.hero.copyWith(fontSize: compact ? 30 : 46),
        ),
        const SizedBox(height: 14),
        Container(width: 64, height: 3, color: BvColors.gold),
        const SizedBox(height: 16),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Text(
            _message,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: compact ? 14 : 16,
              height: 1.55,
            ),
          ),
        ),
        const SizedBox(height: 22),
        stats,
        if (!compact) ...[const SizedBox(height: 44), const _CoverFan()],
      ],
    );
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [BvColors.navyDark, BvColors.navy, BvColors.forest],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: compact
            ? const BorderRadius.vertical(bottom: Radius.circular(32))
            : BorderRadius.zero,
      ),
      child: Stack(
        children: [
          // Soft decorative rings in the background.
          Positioned(
            right: -80,
            top: -60,
            child: _Ring(size: compact ? 220 : 380),
          ),
          Positioned(
            left: -60,
            bottom: -90,
            child: _Ring(size: compact ? 160 : 300),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                compact ? 22 : 64,
                compact ? 22 : 56,
                compact ? 22 : 64,
                compact ? 30 : 56,
              ),
              child: compact
                  ? content
                  : Center(child: SingleChildScrollView(child: content)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.size});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: BvColors.gold.withValues(alpha: 0.16),
        width: 24,
      ),
    ),
  );
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.value, required this.label});
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
    ),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$value ',
            style: const TextStyle(
              color: BvColors.gold,
              fontWeight: FontWeight.w800,
            ),
          ),
          TextSpan(
            text: label,
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    ),
  );
}

/// Three real catalogue covers fanned out like books on a table.
class _CoverFan extends StatelessWidget {
  const _CoverFan();
  @override
  Widget build(BuildContext context) {
    // Pride and Prejudice, The Noble Quran and Dune.
    final picks = [MockBooks.all[0], MockBooks.all[48], MockBooks.all[39]];
    return SizedBox(
      height: 190,
      width: 330,
      child: Stack(
        children: [
          for (var i = 0; i < picks.length; i++)
            Positioned(
              left: i * 100.0,
              top: i == 1 ? 0 : 14,
              child: Transform.rotate(
                angle: (i - 1) * 0.08,
                child: SizedBox(
                  width: 118,
                  height: 177,
                  child: CoverImage(book: picks[i]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Plain white card with the BookVerse border and radius (theme cardTheme).
class BvCard extends StatelessWidget {
  const BvCard({
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
    super.key,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  @override
  Widget build(BuildContext context) => Card(
    color: color,
    child: Padding(padding: padding, child: child),
  );
}

/// Centres page content and stops it from becoming too wide on desktops.
class PageBody extends StatelessWidget {
  const PageBody({required this.child, this.maxWidth = 1100, super.key});
  final Widget child;
  final double maxWidth;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.title, {
    this.subtitle,
    this.action,
    this.onTap,
    super.key,
  });
  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 26, bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: BvText.section),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: const TextStyle(color: BvColors.muted, fontSize: 13),
                ),
              ],
            ],
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: onTap,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(action!),
                const Icon(Icons.chevron_right_rounded, size: 18),
              ],
            ),
          ),
      ],
    ),
  );
}

/// Friendly message for an empty shelf, cart, history or order list.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 86,
              height: 86,
              decoration: const BoxDecoration(
                color: BvColors.goldSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: BvColors.navy),
            ),
            const SizedBox(height: 18),
            Text(title, style: BvText.section, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: BvColors.muted, height: 1.5),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 20),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Shows a book cover from assets or the internet. If the image is missing or
/// cannot load, a designed fallback cover appears instead of a broken icon.
class CoverImage extends StatelessWidget {
  const CoverImage({required this.book, this.radius = 12, super.key});
  final Book book;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final Widget image;
    if (book.cover.startsWith('http')) {
      image = Image.network(
        book.cover,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : CoverFallback(book: book, loading: true),
        errorBuilder: (context, error, stackTrace) => CoverFallback(book: book),
      );
    } else {
      image = Image.asset(
        book.cover,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) => CoverFallback(book: book),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: BvColors.navyDark.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: image,
      ),
    );
  }
}

/// A tasteful generated cover used while loading or when an image fails.
class CoverFallback extends StatelessWidget {
  const CoverFallback({required this.book, this.loading = false, super.key});
  final Book book;
  final bool loading;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [BvColors.navy, BvColors.forest],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
    ),
    padding: const EdgeInsets.all(12),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          MockBooks.categoryIcons[book.category] ?? Icons.menu_book_rounded,
          color: BvColors.gold,
          size: 30,
        ),
        const SizedBox(height: 10),
        Text(
          book.title,
          textAlign: TextAlign.center,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: headingFont,
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        if (loading) ...[
          const SizedBox(height: 12),
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: BvColors.gold,
            ),
          ),
        ],
      ],
    ),
  );
}

/// Small coloured label: "Free to read", "Preview available" or "Order only".
class AccessBadge extends StatelessWidget {
  const AccessBadge({required this.access, this.small = false, super.key});
  final BookAccess access;
  final bool small;

  Color get _color => switch (access) {
    BookAccess.free => BvColors.success,
    BookAccess.preview => BvColors.navy,
    BookAccess.orderOnly => const Color(0xFF8A5A14),
  };

  IconData get _icon => switch (access) {
    BookAccess.free => Icons.lock_open_rounded,
    BookAccess.preview => Icons.visibility_rounded,
    BookAccess.orderOnly => Icons.local_shipping_rounded,
  };

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: small ? 7 : 10,
      vertical: small ? 3 : 5,
    ),
    decoration: BoxDecoration(
      color: _color,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(_icon, size: small ? 11 : 14, color: Colors.white),
        const SizedBox(width: 4),
        Text(
          small ? access.label.split(' ').first.toUpperCase() : access.label,
          style: TextStyle(
            color: Colors.white,
            fontSize: small ? 9.5 : 12,
            fontWeight: FontWeight.w700,
            letterSpacing: small ? 0.6 : 0,
          ),
        ),
      ],
    ),
  );
}

/// A tinted note box, used for demo disclaimers and tips.
class InfoNote extends StatelessWidget {
  const InfoNote({
    required this.text,
    this.icon = Icons.info_outline_rounded,
    super.key,
  });
  final String text;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: BvColors.goldSoft.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: BvColors.gold.withValues(alpha: 0.35)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: const Color(0xFF8A6A1F)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 12.5, height: 1.45),
          ),
        ),
      ],
    ),
  );
}

/// Shows a short confirmation message at the bottom of the screen.
/// An optional action button (e.g. "View cart") can be added.
void showMessage(
  BuildContext context,
  String message, {
  IconData icon = Icons.check_circle_rounded,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 3),
      content: Row(
        children: [
          Icon(icon, color: BvColors.gold, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
          if (actionLabel != null)
            TextButton(
              onPressed: () {
                messenger.hideCurrentSnackBar();
                onAction?.call();
              },
              child: Text(
                actionLabel,
                style: const TextStyle(color: BvColors.gold),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Asks "Are you sure?" and returns true only if the reader confirms.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: BvColors.danger)
              : null,
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
