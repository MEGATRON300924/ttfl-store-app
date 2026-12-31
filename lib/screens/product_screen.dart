import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/product.dart';
import '../state/cart_store.dart';
import '../widgets/product_card.dart';

class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key, required this.slug});
  final String slug;
  @override
  State<ProductScreen> createState() => _ProductScreenState();
}
class _ProductScreenState extends State<ProductScreen> {
  final _api = ApiClient();
  StoreProduct? _product;
  bool _loading = true;
  String? _error;
  int _imageIndex = 0;
  ProductVariation? _variation;
  int _quantity = 1;

  @override
  void initState() { super.initState(); unawaited(_load()); }
  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final response = await _api.get('/api/products/' + Uri.encodeComponent(widget.slug));
      final raw = response['product'] is Map ? Map<String,dynamic>.from(response['product']) : response;
      final product = StoreProduct.fromJson(raw);
      if (!mounted) return;
      setState(() { _product = product; _variation = product.variations.isEmpty ? null : product.variations.first; _loading = false; });
    } catch (error) {
      if (!mounted) return;
      setState(() { _loading = false; _error = error is ApiException ? error.message : 'Could not load this product.'; });
    }
  }

  double get _price => _variation?.price ?? _product?.price ?? 0;
  bool get _canCheckout => _product != null && !_product!.comingSoon && _product!.stock > 0 && _product!.sellingMethod == 'CHECKOUT';

  Future<void> _buy() async {
    final product = _product;
    if (product == null) return;
    if (product.sellingMethod == 'EXTERNAL_LINK' && product.externalUrl != null) {
      await launchUrl(Uri.parse(product.externalUrl!), mode: LaunchMode.externalApplication);
      return;
    }
    if (product.sellingMethod == 'WHATSAPP') {
      final digits = (product.whatsappNumber ?? '').replaceAll(RegExp(r'\D'), '');
      if (digits.isEmpty) return;
      final normalized = digits.startsWith('0') ? '234' + digits.substring(1) : digits;
      final text = Uri.encodeComponent('Hi, I\'m interested in "' + product.name + '" on TTFL Store.');
      await launchUrl(Uri.parse('https://wa.me/' + normalized + '?text=' + text), mode: LaunchMode.externalApplication);
      return;
    }
    if (!_canCheckout) return;
    await CartStore.instance.add(product, quantity: _quantity, variation: _variation);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to cart')));
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;
    return Scaffold(
      appBar: AppBar(title: const Text('Product details'), actions: [
        IconButton(onPressed: () {}, icon: const Icon(LucideIcons.heart)),
        const SizedBox(width: 4),
      ]),
      body: _loading ? const Center(child: CircularProgressIndicator(color: StoreColors.ink))
          : _error != null ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(_error!, textAlign: TextAlign.center), TextButton(onPressed: _load, child: const Text('Try again')),
            ])))
          : product == null ? const Center(child: Text('Product not found.'))
          : CustomScrollView(slivers: [
              SliverToBoxAdapter(child: _gallery(product)),
              SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(18, 18, 18, 34), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (product.categoryName != null) Text(product.categoryName!.toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w800, color: StoreColors.graphite600)),
                const SizedBox(height: 7),
                Text(product.name, style: const TextStyle(fontSize: 24, height: 1.15, fontWeight: FontWeight.w900, color: StoreColors.ink)),
                const SizedBox(height: 12),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(formatMoney(_price, product.currency), style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: StoreColors.ink)),
                  if (product.previousPrice != null && product.previousPrice! > _price) ...[
                    const SizedBox(width: 9), Padding(padding: const EdgeInsets.only(bottom: 3), child: Text(formatMoney(product.previousPrice!, product.currency), style: const TextStyle(fontSize: 13, color: StoreColors.graphite400, decoration: TextDecoration.lineThrough))),
                  ],
                ]),
                if ((product.rating ?? 0) > 0 || product.reviewCount > 0) ...[
                  const SizedBox(height: 10),
                  Row(children: [const Icon(LucideIcons.star, size: 15, color: Color(0xFFB8860B)), const SizedBox(width: 5), Text((product.rating ?? 0).toStringAsFixed(1) + ' (' + product.reviewCount.toString() + ' reviews)', style: const TextStyle(fontSize: 12, color: StoreColors.graphite600))]),
                ],
                const SizedBox(height: 14),
                if (product.vendorName != null) Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: StoreColors.cloud100, borderRadius: BorderRadius.circular(8)), child: Row(children: [
                  const Icon(LucideIcons.store, size: 20, color: StoreColors.ink), const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(product.vendorName!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                    if (product.vendorVerified) const Row(children: [Icon(LucideIcons.badgeCheck, size: 13, color: StoreColors.green), SizedBox(width: 4), Text('Verified vendor', style: TextStyle(fontSize: 11, color: StoreColors.green))]),
                    if (product.location != null && product.location!.isNotEmpty) Text(product.location!, style: const TextStyle(fontSize: 11, color: StoreColors.graphite600)),
                  ])),
                ])),
                if (product.variations.isNotEmpty) ...[
                  const SizedBox(height: 20), const Text('Choose an option', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 9),
                  Wrap(spacing: 8, runSpacing: 8, children: product.variations.map((v) => ChoiceChip(label: Text(v.label), selected: _variation?.key == v.key, onSelected: (_) => setState(() { _variation = v; _imageIndex = 0; }), selectedColor: StoreColors.danfo)).toList()),
                ],
                const SizedBox(height: 20),
                if (product.stock > 0) Row(children: [
                  const Text('Quantity', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  IconButton(onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null, icon: const Icon(LucideIcons.minus, size: 17)),
                  Text(_quantity.toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
                  IconButton(onPressed: _quantity < product.stock ? () => setState(() => _quantity++) : null, icon: const Icon(LucideIcons.plus, size: 17)),
                ]),
                const Divider(height: 26),
                const Text('Description', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                SelectableText(product.description.isEmpty ? 'No description provided.' : product.description, style: const TextStyle(fontSize: 13.5, height: 1.55, color: StoreColors.graphite700)),
                if (product.specifications.isNotEmpty) ...[
                  const SizedBox(height: 22), const Text('Specifications', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  ...product.specifications.entries.where((e) => e.key != '_variations').map((e) => Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Row(children: [Expanded(child: Text(e.key, style: const TextStyle(fontSize: 12, color: StoreColors.graphite600))), Expanded(child: Text(e.value.toString(), textAlign: TextAlign.end, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)))]))),
                ],
              ]))),
            ]),
      bottomNavigationBar: product == null || _loading ? null : SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 10), child: SizedBox(width: double.infinity, child: FilledButton(
        onPressed: _canCheckout || (product.sellingMethod == 'WHATSAPP' && (product.whatsappNumber?.isNotEmpty ?? false)) || (product.sellingMethod == 'EXTERNAL_LINK' && (product.externalUrl?.isNotEmpty ?? false)) ? _buy : null,
        child: Text(product.comingSoon ? 'Coming Soon' : product.stock <= 0 ? 'Out of stock' : product.sellingMethod == 'WHATSAPP' ? 'Contact seller on WhatsApp' : product.sellingMethod == 'EXTERNAL_LINK' ? 'Buy from seller' : 'Add to cart'),
      )))),
    );
  }

  Widget _gallery(StoreProduct product) {
    final images = product.images;
    if (images.isEmpty) return Container(height: 320, color: StoreColors.cloud100, child: const Center(child: Icon(LucideIcons.image, size: 40, color: StoreColors.graphite400)));
    final selectedImage = _variation?.imageUrl;
    final urls = selectedImage != null ? [selectedImage, ...images.where((e) => e != selectedImage)] : images;
    return Column(children: [
      AspectRatio(aspectRatio: 1, child: PageView.builder(
        itemCount: urls.length, onPageChanged: (index) => setState(() => _imageIndex = index),
        itemBuilder: (_, index) => CachedNetworkImage(imageUrl: urls[index], fit: BoxFit.contain, placeholder: (_, __) => Container(color: StoreColors.cloud100), errorWidget: (_, __, ___) => Container(color: StoreColors.cloud100, child: const Center(child: Icon(LucideIcons.imageOff)))),
      )),
      if (urls.length > 1) SizedBox(height: 72, child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), scrollDirection: Axis.horizontal, itemCount: urls.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, index) => GestureDetector(onTap: () => setState(() => _imageIndex = index), child: Container(
          width: 56, decoration: BoxDecoration(border: Border.all(color: _imageIndex == index ? StoreColors.ink : StoreColors.line, width: _imageIndex == index ? 2 : 1), borderRadius: BorderRadius.circular(6)),
          child: ClipRRect(borderRadius: BorderRadius.circular(5), child: CachedNetworkImage(imageUrl: urls[index], fit: BoxFit.cover)),
        )),
      )),
    ]);
  }
}
