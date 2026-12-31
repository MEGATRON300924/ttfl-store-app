import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api_client.dart';
import '../core/session_store.dart';
import '../core/theme.dart';
import '../widgets/product_card.dart';
import 'login_screen.dart';
import 'order_detail_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}
class _OrdersScreenState extends State<OrdersScreen> {
  final _api = ApiClient();
  List<Map<String,dynamic>> _orders = [];
  bool _loading = true, _signedIn = false;
  String? _error;
  @override
  void initState() { super.initState(); unawaited(_load()); }
  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    final token = await SessionStore.instance.accessToken;
    _signedIn = token != null;
    if (!_signedIn) { if (mounted) setState(() { _loading = false; _orders = []; }); return; }
    try {
      final response = await _api.get('/api/orders/me', auth: true);
      final raw = response['orders'] is List ? response['orders'] as List : response['items'] is List ? response['items'] as List : response['data'] is List ? response['data'] as List : [];
      if (!mounted) return;
      setState(() { _orders = raw.whereType<Map>().map((e) => Map<String,dynamic>.from(e)).toList(); _loading = false; });
    } catch (error) {
      if (!mounted) return;
      setState(() { _loading = false; _error = error is ApiException ? error.message : 'Could not load your orders.'; });
    }
  }
  Future<void> _signIn() async {
    final result = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const LoginScreen()));
    if (result == true) _load();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Your orders', style: TextStyle(fontWeight: FontWeight.w900)), actions: [IconButton(onPressed: _load, icon: const Icon(LucideIcons.refreshCw))]),
    body: _loading ? const Center(child: CircularProgressIndicator(color: StoreColors.ink))
      : _error != null ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!, textAlign: TextAlign.center), TextButton(onPressed: _load, child: const Text('Try again'))])))
      : !_signedIn ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(LucideIcons.userRound, size: 35, color: StoreColors.graphite400), const SizedBox(height: 10), const Text('Sign in to view your orders'), const SizedBox(height: 10), FilledButton(onPressed: _signIn, child: const Text('Sign in'))]))
      : _orders.isEmpty ? const Center(child: Padding(padding: EdgeInsets.all(26), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(LucideIcons.package, size: 40, color: StoreColors.graphite400), SizedBox(height: 12), Text('No orders yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)), SizedBox(height: 5), Text('Your TTFL purchases will appear here once you place an order.', textAlign: TextAlign.center, style: TextStyle(color: StoreColors.graphite600))])))
      : RefreshIndicator(onRefresh: _load, child: ListView.separated(
          padding: const EdgeInsets.all(16), itemCount: _orders.length, separatorBuilder: (_, __) => const SizedBox(height: 9),
          itemBuilder: (_, index) {
            final order = _orders[index];
            final number = order['orderNumber']?.toString() ?? '';
            final status = order['status']?.toString() ?? order['paymentStatus']?.toString() ?? 'PENDING';
            return InkWell(onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OrderDetailScreen(orderNumber: number))),
              child: Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: StoreColors.white, borderRadius: BorderRadius.circular(9), border: Border.all(color: StoreColors.line)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('ORDER', style: TextStyle(fontSize: 9, letterSpacing: 1.2, color: StoreColors.graphite600, fontWeight: FontWeight.w800)), Text(number, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900))])), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5), decoration: BoxDecoration(color: StoreColors.cloud100, borderRadius: BorderRadius.circular(5)), child: Text(status.replaceAll('_',' '), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)))]),
                const Divider(height: 22),
                Row(children: [Expanded(child: Text(order['createdAt'] is String ? DateTime.tryParse(order['createdAt'] as String)?.toLocal().toString().split(' ').first ?? 'Date unavailable' : 'Date unavailable', style: const TextStyle(fontSize: 11, color: StoreColors.graphite600))), if (order['total'] != null || order['totalAmount'] != null) Text(formatMoney(double.tryParse((order['total'] ?? order['totalAmount']).toString()) ?? 0, order['currency']?.toString() ?? '₦'), style: const TextStyle(fontWeight: FontWeight.w900))]),
              ])),
            );
          },
        )),
  );
}
