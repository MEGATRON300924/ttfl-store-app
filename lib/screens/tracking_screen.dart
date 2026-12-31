import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api_client.dart';
import '../core/theme.dart';

class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key, required this.orderNumber});
  final String orderNumber;
  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}
class _TrackingScreenState extends State<TrackingScreen> {
  final _api = ApiClient();
  Map<String,dynamic>? _tracking;
  bool _loading = true;
  String? _error;
  Timer? _timer;
  @override
  void initState() { super.initState(); _load(); _timer = Timer.periodic(const Duration(seconds: 30), (_) => _load(refresh: true)); }
  @override
  void dispose() { _timer?.cancel(); super.dispose(); }
  Future<void> _load({bool refresh = false}) async {
    if (!refresh) setState(() { _loading = true; _error = null; });
    try {
      final response = await _api.get('/api/tracking/order/' + Uri.encodeComponent(widget.orderNumber), auth: true);
      if (mounted) setState(() { _tracking = response; _loading = false; _error = null; });
    } catch (error) {
      if (mounted) setState(() { _loading = false; _error = error is ApiException ? error.message : 'Could not load tracking.'; });
    }
  }
  @override
  Widget build(BuildContext context) {
    final vendorOrders = _tracking?['vendorOrders'] is List ? (_tracking!['vendorOrders'] as List).whereType<Map>().toList() : const [];
    return Scaffold(
      appBar: AppBar(title: const Text('Track order'), actions: [IconButton(onPressed: () => _load(refresh: true), icon: const Icon(LucideIcons.refreshCw))]),
      body: _loading ? const Center(child: CircularProgressIndicator(color: StoreColors.ink))
        : _error != null ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center)))
        : ListView(padding: const EdgeInsets.all(18), children: [
            const Text('TRACKING', style: TextStyle(fontSize: 10, letterSpacing: 1.3, fontWeight: FontWeight.w900, color: StoreColors.graphite600)),
            Text(widget.orderNumber, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
            if (vendorOrders.isEmpty) const Padding(padding: EdgeInsets.only(top: 20), child: Text('Tracking information is not available yet.', style: TextStyle(color: StoreColors.graphite600))),
            ...vendorOrders.map((raw) {
              final vendorOrder = Map<String,dynamic>.from(raw);
              final vendor = vendorOrder['vendor'] is Map ? Map<String,dynamic>.from(vendorOrder['vendor']) : <String,dynamic>{};
              final events = vendorOrder['events'] is List ? vendorOrder['events'] as List : const [];
              const checkpoints = ['Order confirmed', 'Order is being packaged', 'Order is being shipped', 'Order just arrived Destination country', 'Order is out for delivery'];
              return Container(margin: const EdgeInsets.only(top: 18), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: StoreColors.white, border: Border.all(color: StoreColors.line), borderRadius: BorderRadius.circular(9)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text((vendor['name'] ?? vendor['storeName'] ?? 'TTFL vendor').toString(), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                Text((vendorOrder['status'] ?? 'Processing').toString().replaceAll('_', ' '), style: const TextStyle(color: StoreColors.graphite600, fontSize: 12)),
                const SizedBox(height: 18),
                ...List.generate(checkpoints.length, (index) {
                  final event = index < events.length && events[index] is Map ? Map<String,dynamic>.from(events[index] as Map) : null;
                  final active = event != null || (vendorOrder['status'] == 'DELIVERED' && index == checkpoints.length - 1);
                  return Padding(padding: const EdgeInsets.only(bottom: 17), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(width: 27, height: 27, alignment: Alignment.center, decoration: BoxDecoration(color: active ? StoreColors.ink : StoreColors.cloud100, shape: BoxShape.circle), child: Text((index + 1).toString(), style: TextStyle(color: active ? Colors.white : StoreColors.graphite600, fontSize: 11, fontWeight: FontWeight.w800))),
                    const SizedBox(width: 11),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(checkpoints[index], style: TextStyle(fontWeight: active ? FontWeight.w800 : FontWeight.w600, color: active ? StoreColors.ink : StoreColors.graphite400)),
                      if (event?['description'] != null) Text(event!['description'].toString(), style: const TextStyle(fontSize: 11, color: StoreColors.graphite600)),
                      if (event?['createdAt'] is String) Text(DateTime.tryParse(event!['createdAt'] as String)?.toLocal().toString().split('.').first ?? '', style: const TextStyle(fontSize: 10, color: StoreColors.graphite400)),
                    ])),
                  ]));
                }),
              ]));
            }),
          ]),
    );
  }
}
