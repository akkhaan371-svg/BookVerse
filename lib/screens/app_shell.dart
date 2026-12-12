import 'admin_dashboard_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../providers/book_store.dart';
import '../widgets/bookverse_widgets.dart';

import 'bookmarks_screen.dart';
import 'browse_screen.dart';
import 'cart_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'shelf_screen.dart';

/// The main frame after login.
/// Phones use a bottom NavigationBar.
/// Tablets, web and desktop use a NavigationRail.
///
/// IndexedStack keeps every tab alive, preserving scroll positions
/// when switching between tabs.
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  // Navigation items:
  // (normal icon, selected icon, label)
  static const List<(IconData, IconData, String)> tabs = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.explore_outlined, Icons.explore_rounded, 'Browse'),
    (Icons.bookmarks_outlined, Icons.bookmarks_rounded, 'My Shelf'),
    (Icons.bookmark_border_rounded, Icons.bookmark_rounded, 'Bookmarks'),
    (Icons.shopping_bag_outlined, Icons.shopping_bag_rounded, 'Cart'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];

  // Every navigation item must have a matching page.
  static const List<Widget> pages = [
    HomeScreen(),
    BrowseScreen(),
    ShelfScreen(),
    BookmarksScreen(),
    CartScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) => Consumer<BookStore>(
    builder: (context, store, child) => store.isAdmin
        ? const AdminDashboardScreen()
        : LayoutBuilder(
            builder: (context, constraints) {
              final body = IndexedStack(
                index: store.tabIndex.clamp(0, pages.length - 1),
                children: pages,
              );

              // Desktop and tablet navigation.
              if (constraints.maxWidth >= 900) {
                final extended = constraints.maxWidth >= 1200;

                return Scaffold(
                  body: Row(
                    children: [
                      NavigationRail(
                        extended: extended,
                        minExtendedWidth: 220,
                        selectedIndex: store.tabIndex.clamp(0, tabs.length - 1),
                        onDestinationSelected: store.setTab,
                        labelType: extended
                            ? NavigationRailLabelType.none
                            : NavigationRailLabelType.all,
                        leading: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 24, 8, 28),
                          child: BookVerseLogo(
                            size: 42,
                            showName: extended,
                            light: true,
                          ),
                        ),
                        destinations: [
                          for (var i = 0; i < tabs.length; i++)
                            NavigationRailDestination(
                              icon: _tabIcon(i, store, selected: false),
                              selectedIcon: _tabIcon(i, store, selected: true),
                              label: Text(tabs[i].$3),
                            ),
                        ],
                      ),
                      Expanded(child: body),
                    ],
                  ),
                );
              }

              // Mobile navigation.
              return Scaffold(
                body: body,
                bottomNavigationBar: NavigationBar(
                  selectedIndex: store.tabIndex.clamp(0, tabs.length - 1),
                  onDestinationSelected: store.setTab,
                  destinations: [
                    for (var i = 0; i < tabs.length; i++)
                      NavigationDestination(
                        icon: _tabIcon(i, store, selected: false),
                        selectedIcon: _tabIcon(i, store, selected: true),
                        label: tabs[i].$3,
                      ),
                  ],
                ),
              );
            },
          ),
  );

  /// Displays the cart badge with the number of copies.
  Widget _tabIcon(int index, BookStore store, {required bool selected}) {
    final icon = Icon(selected ? tabs[index].$2 : tabs[index].$1);

    // Cart is navigation index 4.
    if (index != 4) return icon;

    return Badge(
      isLabelVisible: store.cartCount > 0,
      backgroundColor: BvColors.gold,
      textColor: BvColors.navyDark,
      label: Text('${store.cartCount}'),
      child: icon,
    );
  }
}
