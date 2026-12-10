import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../providers/book_store.dart';
import '../widgets/bookverse_widgets.dart';
import 'browse_screen.dart';
import 'cart_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'shelf_screen.dart';

/// The main frame after login. Phones get a bottom NavigationBar; wide screens
/// (tablets, web, desktop) get a NavigationRail sidebar. IndexedStack keeps
/// every tab alive, so scroll positions are kept when switching tabs.
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  // (normal icon, selected icon, label) — a Dart "record", like the teacher's
  // profile menu items.
  static const List<(IconData, IconData, String)> tabs = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.explore_outlined, Icons.explore_rounded, 'Browse'),
    (Icons.bookmarks_outlined, Icons.bookmarks_rounded, 'My Shelf'),
    (Icons.shopping_bag_outlined, Icons.shopping_bag_rounded, 'Cart'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];

  static const List<Widget> pages = [
    HomeScreen(),
    BrowseScreen(),
    ShelfScreen(),
    CartScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) => Consumer<BookStore>(
    builder: (context, store, child) => LayoutBuilder(
      builder: (context, constraints) {
        final body = IndexedStack(index: store.tabIndex, children: pages);
        if (constraints.maxWidth >= 900) {
          final extended = constraints.maxWidth >= 1200;
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  extended: extended,
                  minExtendedWidth: 220,
                  selectedIndex: store.tabIndex,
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
        return Scaffold(
          body: body,
          bottomNavigationBar: NavigationBar(
            selectedIndex: store.tabIndex,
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

  /// The cart tab shows a badge with the number of copies in the cart.
  Widget _tabIcon(int index, BookStore store, {required bool selected}) {
    final icon = Icon(selected ? tabs[index].$2 : tabs[index].$1);
    if (index != 3) return icon;
    return Badge(
      isLabelVisible: store.cartCount > 0,
      backgroundColor: BvColors.gold,
      textColor: BvColors.navyDark,
      label: Text('${store.cartCount}'),
      child: icon,
    );
  }
}
