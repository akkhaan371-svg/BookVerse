import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../mock/mock_books.dart';
import '../providers/book_store.dart';
import '../widgets/book_card.dart';
import '../widgets/bookverse_widgets.dart';
import 'profile_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Consumer<BookStore>(
    builder: (context, store, child) {
      final faithBooks = store.books
          .where(
            (book) => ['Quran', 'Hadith', 'Seerah'].contains(book.category),
          )
          .take(12)
          .toList();

      final hasShelf = store.shelfBooks.isNotEmpty;

      // The categories list includes the special "All" filter.
      // Do not count it as a real database category.
      final categoryCount = store.categories
          .where((category) => category != BookStore.allCategories)
          .length;

      return Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              PageBody(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TopBar(store: store),
                    const SizedBox(height: 16),

                    _Hero(store: store, categoryCount: categoryCount),

                    const SectionTitle(
                      'Quick links',
                      subtitle: 'Everything in your library, one tap away',
                    ),

                    _QuickLinks(store: store),

                    SectionTitle(
                      'Browse by category',
                      subtitle:
                          '$categoryCount categories · ${store.books.length} books in the catalogue',
                      action: 'See all',
                      onTap: () => store.openBrowse(),
                    ),

                    _CategoryStrip(store: store),

                    SectionTitle(
                      'Featured books',
                      subtitle: 'Hand-picked by the BookVerse librarians',
                      action: 'Browse all',
                      onTap: () => store.openBrowse(),
                    ),

                    BookRow(books: store.featuredBooks),

                    SectionTitle(
                      hasShelf
                          ? 'Recommended for you'
                          : 'Free classics to start with',
                      subtitle: hasShelf
                          ? 'Based on the categories on your shelf'
                          : 'Public-domain favourites with free reading samples',
                    ),

                    BookRow(books: store.recommendedBooks),

                    SectionTitle(
                      'Quran, Hadith & Seerah',
                      subtitle:
                          'Respectfully presented with Arabic and English editions',
                      action: 'View',
                      onTap: () => store.openBrowse(category: 'Quran'),
                    ),

                    BookRow(books: faithBooks),

                    const SizedBox(height: 12),

                    const _AboutTeaser(),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

// ======================================================================
// TOP BAR
// ======================================================================

class _TopBar extends StatelessWidget {
  const _TopBar({required this.store});

  final BookStore store;

  @override
  Widget build(BuildContext context) {
    final user = store.currentUser;

    return Row(
      children: [
        const BookVerseLogo(size: 38),
        const Spacer(),

        IconButton(
          tooltip: 'Cart',
          onPressed: () => store.setTab(3),
          icon: Badge(
            isLabelVisible: store.cartCount > 0,
            backgroundColor: BvColors.gold,
            textColor: BvColors.navyDark,
            label: Text('${store.cartCount}'),
            child: const Icon(Icons.shopping_bag_outlined),
          ),
        ),

        const SizedBox(width: 4),

        PopupMenuButton<String>(
          tooltip: 'Account menu',
          onSelected: (value) {
            switch (value) {
              case 'profile':
                store.setTab(4);
                break;

              case 'orders':
                Navigator.pushNamed(context, '/orders');
                break;

              case 'history':
                Navigator.pushNamed(context, '/history');
                break;

              case 'logout':
                confirmLogOut(context);
                break;
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: 'profile',
              child: _MenuRow(Icons.person_outline_rounded, 'My profile'),
            ),
            PopupMenuItem(
              value: 'orders',
              child: _MenuRow(Icons.receipt_long_outlined, 'My orders'),
            ),
            PopupMenuItem(
              value: 'history',
              child: _MenuRow(Icons.history_rounded, 'Reading history'),
            ),
            PopupMenuDivider(),
            PopupMenuItem(
              value: 'logout',
              child: _MenuRow(Icons.logout_rounded, 'Log out'),
            ),
          ],
          child: CircleAvatar(
            radius: 19,
            backgroundColor: BvColors.navy,
            child: Text(
              user?.initials ?? 'BV',
              style: const TextStyle(
                color: BvColors.gold,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 20, color: BvColors.navy),
      const SizedBox(width: 12),
      Text(label),
    ],
  );
}

// ======================================================================
// HERO SECTION
// ======================================================================

class _Hero extends StatelessWidget {
  const _Hero({required this.store, required this.categoryCount});

  final BookStore store;
  final int categoryCount;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 760;

      final text = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: BvColors.gold.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              'Hi ${store.firstName} · ${store.books.length} books · $categoryCount categories',
              style: const TextStyle(
                color: BvColors.goldSoft,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
          ),

          const SizedBox(height: 16),

          Text(
            'Find Your Next\nFavourite Book.',
            style: BvText.hero.copyWith(fontSize: wide ? 44 : 32),
          ),

          const SizedBox(height: 12),

          Text(
            'Explore timeless classics, new ideas, and stories worth sharing—all in one place.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 15.5,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 20),

          const _HeroSearch(),

          const SizedBox(height: 16),

          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: () => store.openBrowse(),
                style: FilledButton.styleFrom(
                  backgroundColor: BvColors.gold,
                  foregroundColor: BvColors.navyDark,
                ),
                icon: const Icon(Icons.explore_rounded),
                label: const Text('Browse Books'),
              ),

              OutlinedButton.icon(
                onPressed: () => store.setTab(2),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.5)),
                ),
                icon: const Icon(Icons.bookmarks_outlined),
                label: const Text('My Shelf'),
              ),
            ],
          ),
        ],
      );

      return Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        padding: EdgeInsets.all(wide ? 36 : 22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [BvColors.navyDark, BvColors.navy, BvColors.forest],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(28),
        ),
        child: wide
            ? Row(
                children: [
                  Expanded(child: text),
                  const SizedBox(width: 28),
                  _HeroCovers(store: store),
                ],
              )
            : text,
      );
    },
  );
}

// ======================================================================
// HERO SEARCH
// ======================================================================

class _HeroSearch extends StatefulWidget {
  const _HeroSearch();

  @override
  State<_HeroSearch> createState() => _HeroSearchState();
}

class _HeroSearchState extends State<_HeroSearch> {
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _search() {
    context.read<BookStore>().openBrowse(query: controller.text.trim());

    controller.clear();
  }

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 560),
    child: TextField(
      controller: controller,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => _search(),
      decoration: InputDecoration(
        hintText: 'Search by title, author or category…',
        prefixIcon: const Icon(Icons.search_rounded, color: BvColors.navy),
        suffixIcon: IconButton(
          tooltip: 'Search',
          onPressed: _search,
          icon: const Icon(Icons.arrow_forward_rounded, color: BvColors.navy),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: const BorderSide(color: BvColors.gold, width: 2),
        ),
      ),
    ),
  );
}

// ======================================================================
// HERO BOOK COVERS
// ======================================================================

class _HeroCovers extends StatelessWidget {
  const _HeroCovers({required this.store});

  final BookStore store;

  @override
  Widget build(BuildContext context) {
    final picks = store.featuredBooks.take(3).toList();

    return SizedBox(
      width: 280,
      height: 250,
      child: Stack(
        children: [
          for (var i = 0; i < picks.length; i++)
            Positioned(
              left: i * 80.0,
              top: i == 1 ? 0 : 22,
              child: Transform.rotate(
                angle: (i - 1) * 0.09,
                child: GestureDetector(
                  onTap: () => BookActions.openDetails(context, picks[i]),
                  child: SizedBox(
                    width: 130,
                    height: 195,
                    child: CoverImage(book: picks[i]),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ======================================================================
// QUICK LINKS
// ======================================================================

class _QuickLinks extends StatelessWidget {
  const _QuickLinks({required this.store});

  final BookStore store;

  @override
  Widget build(BuildContext context) {
    final List<(IconData, String, String, VoidCallback)> links = [
      (
        Icons.explore_rounded,
        'Browse Books',
        '${store.books.length} titles',
        () => store.openBrowse(),
      ),
      (
        Icons.bookmarks_rounded,
        'My Shelf',
        '${store.shelfBooks.length} saved',
        () => store.setTab(2),
      ),
      (
        Icons.history_rounded,
        'Reading History',
        '${store.history.length} activities',
        () => Navigator.pushNamed(context, '/history'),
      ),
      (
        Icons.shopping_bag_rounded,
        'Cart',
        '${store.cartCount} items',
        () => store.setTab(3),
      ),
      (
        Icons.receipt_long_rounded,
        'Orders',
        '${store.orders.length} orders',
        () => Navigator.pushNamed(context, '/orders'),
      ),
      (
        Icons.person_rounded,
        'Profile',
        'Account & log out',
        () => store.setTab(4),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 6
            : (constraints.maxWidth >= 560 ? 3 : 2);

        const spacing = 12.0;

        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final link in links)
              SizedBox(
                width: width,
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: link.$4,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: BvColors.goldSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              link.$1,
                              color: BvColors.navy,
                              size: 20,
                            ),
                          ),

                          const SizedBox(width: 10),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  link.$2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                Text(
                                  link.$3,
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
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

// ======================================================================
// CATEGORY STRIP
// ======================================================================

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({required this.store});

  final BookStore store;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: store.categories.length,
      separatorBuilder: (context, index) => const SizedBox(width: 8),
      itemBuilder: (context, index) {
        final category = store.categories[index];

        // "All" represents the complete catalogue, not a
        // real database category.
        final count = category == BookStore.allCategories
            ? store.books.length
            : store.countIn(category);

        final icon = MockBooks.categoryIcons[category];

        return ActionChip(
          avatar: icon == null
              ? null
              : Icon(icon, size: 16, color: BvColors.navy),
          label: Text('$category · $count'),
          onPressed: () {
            store.openBrowse(category: category);
          },
        );
      },
    ),
  );
}

// ======================================================================
// ABOUT BOOKVERSE
// ======================================================================

class _AboutTeaser extends StatelessWidget {
  const _AboutTeaser();

  @override
  Widget build(BuildContext context) => BvCard(
    child: Row(
      children: [
        const BookVerseLogo(size: 44, showName: false),

        const SizedBox(width: 14),

        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'About BookVerse',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
              SizedBox(height: 2),
              Text(
                'A student demo library: local accounts, demo orders and reading previews.',
                style: TextStyle(color: BvColors.muted, fontSize: 12.5),
              ),
            ],
          ),
        ),

        TextButton(
          onPressed: () => Navigator.pushNamed(context, '/about'),
          child: const Text('Learn more'),
        ),
      ],
    ),
  );
}
