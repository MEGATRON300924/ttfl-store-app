import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/product.dart';
import '../widgets/product_card.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});
  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}
class _WishlistScreenState extends State<WishlistScreen> {
  List<StoreProduct> _products = [];
  bool _loading = true;
  String? _error;
  @override
  void initState() { super.initState(); unawaited(_load()); }
  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final response = await ApiClient().get('/api/wishlist', auth: true);
      final raw = response['items'] is List ? response['items'] as List : const [];
      final products = <StoreProduct>[];
      for (final item in raw.whereType<Map>()) {
        final entry = Map<String,dynamic>.from(item);
        final product = entry['product'] is Map ? Map<String,dynamic>.from(entry['product']) : entry;
        products.add(StoreProduct.fromJson(product));
      }
      if (mounted) setState(() { _products = products; _loading = false; });
    } catch (error) {
      if (mounted) setState(() { _loading = false; _error = error is ApiException ? error.message : 'Could not load your wishlist.'; });
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My wishlist', style: TextStyle(fontWeight: FontWeight.w900)), actions: [IconButton(onPressed: _load, icon: const Icon(LucideIcons.refreshCw))]),
    body: _loading ? const Center(child: CircularProgressIndicator(color: StoreColors.ink))
      : _error != null ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!, textAlign: TextAlign.center), TextButton(onPressed: _load, child: const Text('Try again'))])))
      : _products.isEmpty ? const Center(child: Padding(padding: EdgeInsets.all(26), child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(LucideIcons.heart, size: 38, color: StoreColors.graphite400),
          SizedBox(height: 12), Text('Your wishlist is empty', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          SizedBox(height: 5), Text('Save products you love and find them here.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: StoreColors.graphite600)),
        ])))
      : RefreshIndicator(onRefresh: _load, child: GridView.builder(
          padding: const EdgeInsets.all(14),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 14, childAspectRatio: .46),
          itemCount: _products.length,
          itemBuilder: (_, index) => ProductCard(product: _products[index]),
        )),
  );
}
