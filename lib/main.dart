import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'core/session_store.dart';
import 'screens/home_screen.dart';
import 'screens/shop_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/orders_screen.dart';
import 'screens/account_screen.dart';
import 'state/cart_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await CartStore.instance.load();
  runApp(const TTFLStoreApp());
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
  late final List<Widget> _screens = [
    HomeScreen(onShop: () => _select(1)),
    const ShopScreen(),
    const CartScreen(),
    const OrdersScreen(),
    const AccountScreen(),
  ];
  void _select(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: CartStore.instance,
    builder: (context, _) => Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        backgroundColor: StoreColors.white,
        indicatorColor: StoreColors.danfo.withValues(alpha: .32),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          const NavigationDestination(icon: Icon(Icons.search), selectedIcon: Icon(Icons.search), label: 'Shop'),
          NavigationDestination(icon: _CartNavIcon(count: CartStore.instance.itemCount), selectedIcon: _CartNavIcon(count: CartStore.instance.itemCount, selected: true), label: 'Cart'),
          const NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Orders'),
          const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Account'),
        ],
      ),
    ),
  );
}

class _CartNavIcon extends StatelessWidget {
  const _CartNavIcon({required this.count, this.selected = false});
  final int count;
  final bool selected;
  @override
  Widget build(BuildContext context) => Stack(clipBehavior: Clip.none, children: [
    Icon(selected ? Icons.shopping_cart : Icons.shopping_cart_outlined),
    if (count > 0) Positioned(right: -9, top: -6, child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: const BoxDecoration(color: StoreColors.danfo, shape: BoxShape.circle),
      child: Text(count > 99 ? '99+' : count.toString(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: StoreColors.ink)),
    )),
  ]);
}
