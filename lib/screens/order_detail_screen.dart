import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../widgets/product_card.dart';
import 'tracking_screen.dart';

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.orderNumber});
  final String orderNumber;
  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}
class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final _api = ApiClient();
  Map<String,dynamic>? _order;
  bool _loading = true;
  String? _error;
  @override
  void initState() { super.initState(); unawaited(_load()); }
  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final response = await _api.get('/api/orders/' + Uri.encodeComponent(widget.orderNumber), auth: true);
      if (!mounted) return;
      setState(() { _order = response['order'] is Map ? Map<String,dynamic>.from(response['order']) : response; _loading = false; });
    } catch (error) {
      if (!mounted) return;
      setState(() { _loading = false; _error = error is ApiException ? error.message : 'Could not load this order.'; });
    }
  }
  @override
  Widget build(BuildContext context) {
    final order = _order;
    final vendors = order?['vendorOrders'] is List ? (order!['vendorOrders'] as List).whereType<Map>().toList() : const [];\n    final address = order?['shippingAddress'] is Map ? Map<String,dynamic>.from(order!['shippingAddress']) : <String,dynamic>{};\n    final total = order?['total'] ?? order?['totalAmount'];
    return Scaffold(
      appBar: AppBar(title: const Text('Order details')),
      body: _loading ? const Center(child: CircularProgressIndicator(color: StoreColors.ink))
        : _error != null ? Center(child: Padding(padding: const EdgeInsets.all(22), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!, textAlign: TextAlign.center), TextButton(onPressed: _load, child: const Text('Try again'))])))
        : order == null ? const Center(child: Text('Order not found.'))
        : ListView(padding: const EdgeInsets.all(18), children: [
            const Text('ORDER', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.3, color: StoreColors.graphite600)),
            Text(widget.orderNumber, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            Container(margin: const EdgeInsets.only(top: 18), padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: StoreColors.ink, borderRadius: BorderRadius.circular(9)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('CURRENT STATUS', style: TextStyle(fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w800, color: Colors.white60)),
              const SizedBox(height: 7), Text(_pretty(order['status']?.toString() ?? order['paymentStatus']?.toString() ?? 'Processing'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white)),
              if (order['createdAt'] is String) Text('Placed ' + (DateTime.tryParse(order['createdAt'] as String)?.toLocal().toString().split('.').first ?? ''), style: const TextStyle(fontSize: 11, color: Colors.white70)),
              const Divider(color: Colors.white24, height: 25),
              Row(children: [const Expanded(child: Text('Order total', style: TextStyle(color: Colors.white70))), Text(formatMoney(double.tryParse((total ?? 0).toString()) ?? 0, order['currency']?.toString() ?? '₦'), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900))]),
            ])),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TrackingScreen(orderNumber: widget.orderNumber))), icon: const Icon(LucideIcons.navigation), label: const Text('Track order'))),
            if (vendors.isNotEmpty) ...[
              const SizedBox(height: 23), const Text('VENDORS', style: TextStyle(fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w900, color: StoreColors.graphite600)),
              const SizedBox(height: 9),
              ...vendors.map((raw) {
                final vendor = Map<String,dynamic>.from(raw);
                final profile = vendor['vendor'] is Map ? Map<String,dynamic>.from(vendor['vendor']) : <String,dynamic>{};
                return Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: StoreColors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: StoreColors.line)), child: Row(children: [
                  const Icon(LucideIcons.store, size: 20), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text((profile['name'] ?? profile['storeName'] ?? 'TTFL vendor').toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(_pretty(vendor['status']?.toString() ?? 'Processing'), style: const TextStyle(fontSize: 11, color: StoreColors.graphite600)),
                  ])),
                ]));
              }),
            ],
            if (address.isNotEmpty) ...[
              const SizedBox(height: 22), const Text('DELIVERY', style: TextStyle(fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w900, color: StoreColors.graphite600)),
              const SizedBox(height: 8),
              Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: StoreColors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: StoreColors.line)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text((address['name'] ?? 'Delivery address').toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
                if (address['phone'] != null) Text(address['phone'].toString()),
                if (address['line1'] != null) Text(address['line1'].toString()),
                if (address['line2'] != null) Text(address['line2'].toString()),
                Text([address['city'], address['state'], address['country']].where((e) => e != null && e.toString().isNotEmpty).join(', ')),
              ])),
            ],
          ]),
    );
  }
}
String _pretty(String value) => value.toLowerCase().replaceAll('_', ' ').split(' ').map((part) => part.isEmpty ? part : part[0].toUpperCase() + part.substring(1)).join(' ');
