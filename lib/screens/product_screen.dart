import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/api_client.dart';
import '../core/session_store.dart';
import '../core/theme.dart';
import '../models/product.dart';
import '../state/cart_store.dart';
import '../state/wishlist_store.dart';
import '../widgets/product_card.dart';
import 'cart_screen.dart';
import 'login_screen.dart';

class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key, required this.slug});
  final String slug;
  @override
  State<ProductScreen> createState() => _ProductScreenState();
}
class _ProductScreenState extends State<ProductScreen> {
  final _api = ApiClient();
  StoreProduct? _product;
  bool _loading = true, _actionBusy = false;
  String? _error;
  int _imageIndex = 0, _quantity = 1;
  ProductVariation? _variation;

  @override
  void initState() { super.initState(); unawaited(_load()); }
  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final response = await _api.get('/api/products/' + Uri.encodeComponent(widget.slug));
      final raw = response['product'] is Map ? Map<String,dynamic>.from(response['product']) : response;
      final product = StoreProduct.fromJson(raw);
      if (!mounted) { return; }
      setState(() {
        _product = product;
        _variation = product.variations.isEmpty ? null : product.variations.first;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) { return; }
      setState(() { _loading = false; _error = error is ApiException ? error.message : 'Could not load this product.'; });
    }
  }

  double get _price => _variation?.price ?? _product?.price ?? 0;
  bool get _canCheckout => _product != null && !_product!.comingSoon && _product!.stock > 0 && _product!.sellingMethod == 'CHECKOUT';

  Future<void> _toggleWishlist() async {
    final product = _product;
    if (product == null) { return; }
    if (await SessionStore.instance.accessToken == null) {
      if (!mounted) { return; }
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      await WishlistStore.instance.load();
      if (await SessionStore.instance.accessToken == null) { return; }
    }
    try {
      await WishlistStore.instance.toggle(product.id);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error is ApiException ? error.message : 'Could not update your wishlist.')),
        );
      }
    }
  }

  Future<void> _addToCart({required bool openCart}) async {
    final product = _product;
    if (product == null || !_canCheckout || _actionBusy) { return; }
    setState(() => _actionBusy = true);
    try {
      await CartStore.instance.add(product, quantity: _quantity, variation: _variation);
      if (!mounted) { return; }
      if (openCart) {
        await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => CartScreen(onShop: () => Navigator.of(context).pop()),
        ));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Added to cart')),
        );
      }
    } finally {
      if (mounted) { setState(() => _actionBusy = false); }
    }
  }

  Future<void> _openSellerReferral() async {
    final product = _product;
    if (product == null || product.sellingMethodUnavailable || _actionBusy) { return; }
    setState(() => _actionBusy = true);
    try {
      final response = await _api.post(
        '/api/products/by-id/' + Uri.encodeComponent(product.id) + '/referral',
        body: {'source': 'product_page'},
      );
      final destination = response['destination'];
      if (destination is! String || destination.isEmpty) {
        throw ApiException('The seller link is not available right now.');
      }
      final uri = Uri.tryParse(destination);
      if (uri == null || !['https', 'http'].contains(uri.scheme)) {
        throw ApiException('The seller link returned by TTFL Store is invalid.');
      }
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) { throw ApiException('Could not open the seller link.'); }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error is ApiException ? error.message : 'Could not open the seller link.')),
        );
      }
    } finally {
      if (mounted) { setState(() => _actionBusy = false); }
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Product details'),
        actions: [
          if (product != null) AnimatedBuilder(
            animation: WishlistStore.instance,
            builder: (_, __) {
              final liked = WishlistStore.instance.contains(product.id);
              return IconButton(
                onPressed: _toggleWishlist,
                icon: Icon(liked ? Icons.favorite : LucideIcons.heart, color: liked ? const Color(0xFFE5484D) : StoreColors.graphite700),
              );
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: StoreColors.ink))
          : _error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_error!, textAlign: TextAlign.center),
                  TextButton(onPressed: _load, child: const Text('Try again')),
                ])))
              : product == null
                  ? const Center(child: Text('Product not found.'))
                  : CustomScrollView(slivers: [
                      SliverToBoxAdapter(child: _gallery(product)),
                      SliverToBoxAdapter(child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 34),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          if (product.categoryName != null) Text(product.categoryName!.toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w800, color: StoreColors.graphite600)),
                          const SizedBox(height: 7),
                          Text(product.name, style: const TextStyle(fontSize: 24, height: 1.15, fontWeight: FontWeight.w900, color: StoreColors.ink)),
                          const SizedBox(height: 12),
                          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Text(formatMoney(_price, product.currency), style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: StoreColors.ink)),
                            if (product.previousPrice != null && product.previousPrice! > _price) ...[
                              const SizedBox(width: 9),
                              Padding(padding: const EdgeInsets.only(bottom: 3), child: Text(formatMoney(product.previousPrice!, product.currency), style: const TextStyle(fontSize: 13, color: StoreColors.graphite400, decoration: TextDecoration.lineThrough))),
                            ],
                          ]),
                          if ((product.rating ?? 0) > 0 || product.reviewCount > 0) ...[
                            const SizedBox(height: 10),
                            Row(children: [
                              const Icon(LucideIcons.star, size: 15, color: Color(0xFFB8860B)),
                              const SizedBox(width: 5),
                              Text((product.rating ?? 0).toStringAsFixed(1) + ' (' + product.reviewCount.toString() + ' reviews)', style: const TextStyle(fontSize: 12, color: StoreColors.graphite600)),
                            ]),
                          ],
                          const SizedBox(height: 14),
                          if (product.vendorName != null) Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: StoreColors.cloud100, borderRadius: BorderRadius.circular(8)),
                            child: Row(children: [
                              const Icon(LucideIcons.store, size: 20, color: StoreColors.ink),
                              const SizedBox(width: 10),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(product.vendorName!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                                if (product.vendorVerified) const Row(children: [
                                  Icon(LucideIcons.badgeCheck, size: 13, color: StoreColors.green),
                                  SizedBox(width: 4),
                                  Text('Verified vendor', style: TextStyle(fontSize: 11, color: StoreColors.green)),
                                ]),
                                if (product.location != null && product.location!.isNotEmpty) Text(product.location!, style: const TextStyle(fontSize: 11, color: StoreColors.graphite600)),
                              ])),
                            ]),
                          ),
                          if (product.variations.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            const Text('Choose an option', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 9),
                            Wrap(spacing: 8, runSpacing: 8, children: product.variations.map((variation) => ChoiceChip(
                              label: Text(variation.label),
                              selected: _variation?.key == variation.key,
                              onSelected: (_) => setState(() { _variation = variation; _imageIndex = 0; }),
                              selectedColor: StoreColors.danfo,
                            )).toList()),
                          ],
                          if (product.sellingMethod == 'CHECKOUT' && product.stock > 0) ...[
                            const SizedBox(height: 20),
                            Row(children: [
                              const Text('Quantity', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                              const Spacer(),
                              IconButton(onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null, icon: const Icon(LucideIcons.minus, size: 17)),
                              Text(_quantity.toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
                              IconButton(onPressed: _quantity < product.stock ? () => setState(() => _quantity++) : null, icon: const Icon(LucideIcons.plus, size: 17)),
                              Text(product.stock.toString() + ' in stock', style: const TextStyle(fontSize: 10, color: StoreColors.graphite600)),
                            ]),
                          ],
                          if (product.sellingMethodUnavailable) Container(
                            margin: const EdgeInsets.only(top: 16),
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(color: StoreColors.cloud100, borderRadius: BorderRadius.circular(8)),
                            child: const Column(children: [
                              Text('External selling is unavailable', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                              SizedBox(height: 4),
                              Text('This seller needs an active paid plan to use external links or WhatsApp sales.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: StoreColors.graphite600)),
                            ]),
                          ),
                          if (product.stock <= 0) const Padding(
                            padding: EdgeInsets.only(top: 18),
                            child: Column(children: [
                              Text('SOLD OUT', style: TextStyle(color: StoreColors.red, fontWeight: FontWeight.w900, letterSpacing: 1)),
                              SizedBox(height: 4),
                              Text('This product is currently unavailable.', style: TextStyle(fontSize: 12, color: StoreColors.graphite600)),
                            ]),
                          ),
                          if (product.description.trim().isNotEmpty) ...[
                            const Divider(height: 26),
                            const Text('Description', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 8),
                            SelectableText(product.description, style: const TextStyle(fontSize: 13.5, height: 1.55, color: StoreColors.graphite700)),
                          ],
                          if (product.specifications.isNotEmpty) ...[
                            const SizedBox(height: 22),
                            const Text('Specifications', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 8),
                            ...product.specifications.entries.where((entry) => entry.key != '_variations').map((entry) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              child: Row(children: [
                                Expanded(child: Text(entry.key, style: const TextStyle(fontSize: 12, color: StoreColors.graphite600))),
                                Expanded(child: Text(entry.value.toString(), textAlign: TextAlign.end, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
                              ]),
                            )),
                          ],
                        ]),
                      )),
                    ]),
      bottomNavigationBar: product == null || _loading ? null : SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: product.sellingMethodUnavailable
              ? const SizedBox.shrink()
              : product.sellingMethod == 'CHECKOUT'
                  ? product.stock <= 0
                      ? const SizedBox.shrink()
                      : Row(children: [
                          Expanded(child: OutlinedButton(
                            onPressed: _actionBusy ? null : () => _addToCart(openCart: false),
                            child: const Text('Add to cart'),
                          )),
                          const SizedBox(width: 9),
                          Expanded(child: FilledButton(
                            onPressed: _actionBusy ? null : () => _addToCart(openCart: true),
                            child: Text(product.specifications['_productType'] == 'pre-order' ? 'Pre-order now' : 'Buy now'),
                          )),
                        ])
                  : product.sellingMethod == 'WHATSAPP' || product.sellingMethod == 'EXTERNAL_LINK'
                      ? SizedBox(width: double.infinity, child: FilledButton(
                          onPressed: _actionBusy ? null : _openSellerReferral,
                          style: FilledButton.styleFrom(backgroundColor: product.sellingMethod == 'WHATSAPP' ? const Color(0xFF25D366) : StoreColors.ink),
                          child: product.sellingMethod == 'WHATSAPP' ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [SizedBox(width: 18, height: 18, child: SvgPicture.asset('assets/whatsapp.svg', colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn))), const SizedBox(width: 8), const Text('Contact seller on WhatsApp')]) : const Text("Buy on seller's website"),
                        ))
                      : const SizedBox.shrink(),
        ),
      ),
    );
  }

  Widget _gallery(StoreProduct product) {
    final images = product.images;
    if (images.isEmpty) return Container(
      height: 320,
      color: StoreColors.cloud100,
      child: const Center(child: Icon(LucideIcons.image, size: 40, color: StoreColors.graphite400)),
    );
    final selectedImage = _variation?.imageUrl;
    final urls = selectedImage != null ? [selectedImage, ...images.where((image) => image != selectedImage)] : images;
    return Column(children: [
      AspectRatio(
        aspectRatio: 1,
        child: PageView.builder(
          itemCount: urls.length,
          onPageChanged: (index) => setState(() => _imageIndex = index),
          itemBuilder: (_, index) => CachedNetworkImage(
            imageUrl: urls[index],
            fit: BoxFit.contain,
            placeholder: (_, __) => Container(color: StoreColors.cloud100),
            errorWidget: (_, __, ___) => Container(color: StoreColors.cloud100, child: const Center(child: Icon(LucideIcons.imageOff))),
          ),
        ),
      ),
      if (urls.length > 1) SizedBox(
        height: 72,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          scrollDirection: Axis.horizontal,
          itemCount: urls.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, index) => GestureDetector(
            onTap: () => setState(() => _imageIndex = index),
            child: Container(
              width: 56,
              decoration: BoxDecoration(
                border: Border.all(color: _imageIndex == index ? StoreColors.ink : StoreColors.line, width: _imageIndex == index ? 2 : 1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: ClipRRect(borderRadius: BorderRadius.circular(5), child: CachedNetworkImage(imageUrl: urls[index], fit: BoxFit.cover)),
            ),
          ),
        ),
      ),
    ]);
  }
}
