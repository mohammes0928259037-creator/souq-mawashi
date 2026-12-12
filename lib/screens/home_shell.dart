import 'package:flutter/material.dart';

import 'account_screen.dart';
import 'add_listing_screen.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';

/// الهيكل الرئيسي مع شريط التنقل السفلي.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  // 0: الرئيسية، 1: المفضلة، 2: حسابي
  int _page = 0;

  // ترتيب أزرار الشريط: الرئيسية، أضف إعلان، المفضلة، حسابي
  int get _navIndex => _page == 0 ? 0 : _page + 1;

  void _onNav(int i) {
    if (i == 1) {
      openAddListing(context);
      return;
    }
    setState(() => _page = i == 0 ? 0 : i - 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _page,
        children: const [
          HomeScreen(),
          FavoritesScreen(),
          AccountScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        onDestinationSelected: _onNav,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'السوق',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            label: 'أضف إعلان',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'المفضلة',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'حسابي',
          ),
        ],
      ),
    );
  }
}
