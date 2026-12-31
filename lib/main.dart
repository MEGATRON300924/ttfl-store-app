import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'core/theme.dart';
import 'screens/home_screen.dart';
import 'screens/shop_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/orders_screen.dart';
import 'screens/account_screen.dart';
import 'state/cart_store.dart';
import 'state/wishlist_store.dart';

Future<void> main() async {
  LucideIcons.forceCompileTimeTreeShaking();
  WidgetsFlutterBinding.ensureInitialized();
  await CartStore.instance.load();
  runApp(const TTFLStoreApp());
  unawaited(WishlistStore.instance.load());
}
class TTFLStoreApp extends StatelessWidget {
  const TTFLStoreApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TTFL Store',
    debugShowCheckedModeBanner: false,
    theme: buildStoreTheme(),
    home: const StoreShell(),
  );
}
class StoreShell extends StatefulWidget {
  const StoreShell({super.key});
  @override
  State<StoreShell> createState() => _StoreShellState();
}
class _StoreShellState extends State<StoreShell> {
  int _index = 0;
  String _selectedCategory = '';

  void _select(int index) => setState(() => _index = index);
  void _openCategory(String slug) => setState(() {
    _selectedCategory = slug;
    _index = 1;
  });

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      HomeScreen(onShop: () => _select(1), onCart: () => _select(2), onCategory: _openCategory),
      ShopScreen(key: ValueKey(_selectedCategory), initialCategory: _selectedCategory),
      CartScreen(onShop: () => _select(1)),
      const OrdersScreen(),
      const AccountScreen(),
    ];
    return AnimatedBuilder(
      animation: CartStore.instance,
      builder: (context, _) => Scaffold(
        body: IndexedStack(index: _index, children: screens),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _select,
          backgroundColor: StoreColors.white,
          indicatorColor: StoreColors.danfo.withValues(alpha: .32),
          destinations: [
            const NavigationDestination(icon: Icon(LucideIcons.house), selectedIcon: Icon(LucideIcons.house), label: 'Home'),
            const NavigationDestination(icon: Icon(LucideIcons.search), selectedIcon: Icon(LucideIcons.search), label: 'Shop'),
            NavigationDestination(icon: _CartNavIcon(count: CartStore.instance.itemCount), selectedIcon: _CartNavIcon(count: CartStore.instance.itemCount, selected: true), label: 'Cart'),
            const NavigationDestination(icon: Icon(LucideIcons.package), selectedIcon: Icon(LucideIcons.package), label: 'Orders'),
            const NavigationDestination(icon: Icon(LucideIcons.userRound), selectedIcon: Icon(LucideIcons.userRound), label: 'Account'),
          ],
        ),
      ),
    );
  }
}
class _CartNavIcon extends StatelessWidget {
  const _CartNavIcon({required this.count, this.selected = false});
  final int count;
  final bool selected;
  @override
  Widget build(BuildContext context) => Stack(clipBehavior: Clip.none, children: [
    const Icon(LucideIcons.shoppingCart),
    if (count > 0) Positioned(right: -9, top: -6, child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: const BoxDecoration(color: StoreColors.danfo, shape: BoxShape.circle),
      child: Text(count > 99 ? '99+' : count.toString(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: StoreColors.ink)),
    )),
  ]);
}
