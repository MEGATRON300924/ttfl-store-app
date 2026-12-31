import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/session_store.dart';
import '../core/theme.dart';
import '../models/product.dart';
import '../state/cart_store.dart';
import '../state/wishlist_store.dart';
import '../widgets/coming_soon_waitlist.dart';
import '../widgets/markdown_description.dart';
import '../widgets/product_alerts.dart';
import '../widgets/product_card.dart';
import '../widgets/reviews_section.dart';
import '../widgets/store_badges.dart';
import '../widgets/product_video_player.dart';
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
  final PageController _pageController = PageController();
  StoreProduct? _product;
  Map<String, dynamic>? _store;
  List<Map<String, dynamic>> _sponsored = [];
  List<StoreProduct> _related = [];
  bool _loading = true, _actionBusy = false, _extrasLoading = false;
  String? _error;
  int _imageIndex = 0, _quantity = 1;
  ProductVariation? _variation;

  @override
  void initState() { super.initState(); unawaited(_load()); }
  @override
  void dispose() { _pageController.dispose(); super.dispose(); }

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
      unawaited(_loadExtras(product));
    } catch (error) {
      if (!mounted) { return; }
      setState(() { _loading = false; _error = error is ApiException ? error.message : 'Could not load this product.'; });
    }
  }

  Future<void> _loadExtras(StoreProduct product) async {
    setState(() => _extrasLoading = true);
    final results = await Future.wait([
      if (product.vendorSlug != null)
        _api.get('/api/store-profile/public/' + Uri.encodeComponent(product.vendorSlug!)).catchError((_) => <String,dynamic>{}),
      if (product.categorySlug != null)
        _api.get('/api/ads/active?category=' + Uri.encodeQueryComponent(product.categorySlug!)).catchError((_) => <String,dynamic>{}),
      if (product.categorySlug != null)
        _api.get('/api/products?category=' + Uri.encodeQueryComponent(product.categorySlug!) + '&sort=popular&page=1&limit=24').catchError((_) => <String,dynamic>{}),
    ]);
    if (!mounted) { return; }
    var index = 0;
    Map<String,dynamic>? store;
    List<Map<String,dynamic>> sponsored = [];
    List<StoreProduct> related = [];
    if (product.vendorSlug != null) {
      final response = results[index++];
      if (response['store'] is Map) store = Map<String,dynamic>.from(response['store']);
    }
    if (product.categorySlug != null) {
      final response = results[index++];
      final raw = response['campaigns'] is List ? response['campaigns'] as List : const [];
      sponsored = raw.whereType<Map>().map((e) => Map<String,dynamic>.from(e)).where((item) {
        return !(item['target_type'] == 'PRODUCT' && item['productSlug'] == product.slug);
      }).take(6).toList();
      final relatedResponse = results[index++];
      final items = relatedResponse['items'] is List ? relatedResponse['items'] as List : const [];
      related = items.whereType<Map>().map((e) => StoreProduct.fromJson(Map<String,dynamic>.from(e)))
          .where((item) => item.slug != product.slug && item.status == 'ACTIVE' && item.categorySlug == product.categorySlug)
          .take(6).toList();
      if (related.isEmpty) {
        try {
          final fallback = await _api.get('/api/products?category=' + Uri.encodeQueryComponent(product.categorySlug!) + '&sort=newest&page=1&limit=24');
          final fallbackItems = fallback['items'] is List ? fallback['items'] as List : const [];
          related = fallbackItems.whereType<Map>().map((e) => StoreProduct.fromJson(Map<String,dynamic>.from(e)))
              .where((item) => item.slug != product.slug && item.status == 'ACTIVE' && item.categorySlug == product.categorySlug)
              .take(6).toList();
        } catch (_) {}
      }
    }
    setState(() {
      _store = store;
      _sponsored = sponsored;
      _related = related;
      _extrasLoading = false;
    });
  }

  double get _price => _variation?.price ?? _product?.price ?? 0;
  bool get _canCheckout => _product != null && !_product!.comingSoon && _product!.stock > 0 && _product!.status == 'ACTIVE' && _product!.sellingMethod == 'CHECKOUT';

  Future<void> _toggleWishlist() async {
    final product = _product;
    if (product == null) { return; }
    if (await SessionStore.instance.accessToken == null) {
      if (!mounted) { return; }
      await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const LoginScreen()));
      await WishlistStore.instance.load();
      if (await SessionStore.instance.accessToken == null) { return; }
    }
    try {
      await WishlistStore.instance.toggle(product.id);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error is ApiException ? error.message : 'Could not update your wishlist.')));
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
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to cart')));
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
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error is ApiException ? error.message : 'Could not open the seller link.')));
      }
    } finally {
      if (mounted) { setState(() => _actionBusy = false); }
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;
    final badges = _store?['badges'] is List
        ? (_store!['badges'] as List).whereType<String>().toList()
        : product?.vendorVerified == true ? ['VERIFIED'] : <String>[];
    final reviewHealth = _store?['reviewHealth'] is Map ? Map<String,dynamic>.from(_store!['reviewHealth']) : <String,dynamic>{};
    final caution = reviewHealth['caution'] == true;
    final storeName = (_store?['storeName'] ?? product?.vendorName ?? '').toString();
    final storeSlug = (_store?['storeSlug'] ?? product?.vendorSlug ?? '').toString();
    final storeLogo = _store?['logoUrl']?.toString();
    final storeBanner = _store?['bannerUrl']?.toString();
    final discount = product?.previousPrice != null && product!.previousPrice! > _price
        ? (100 - (_price / product.previousPrice! * 100)).round()
        : null;
    final availableDate = product?.availableAt == null ? null : DateTime.tryParse(product!.availableAt!);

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
                      SliverToBoxAdapter(child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                        child: Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(LucideIcons.arrowLeft, size: 15),
                          label: const Text('Back to Home'),
                        )),
                      )),
                      SliverToBoxAdapter(child: _gallery(product)),
                      SliverToBoxAdapter(child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          if (product.categoryName != null)
                            Text(product.categoryName!.toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w800, color: StoreColors.graphite600)),
                          const SizedBox(height: 7),
                          if (product.comingSoon) const _StatusBadge(label: 'COMING SOON', background: StoreColors.ink),
                          if (product.status == 'OUT_OF_STOCK' || product.stock <= 0) const Padding(padding: EdgeInsets.only(top: 5), child: _StatusBadge(label: 'SOLD OUT', background: StoreColors.red)),
                          if (discount != null) Padding(padding: const EdgeInsets.only(top: 5), child: _StatusBadge(label: '-' + discount.toString() + '% OFF', background: StoreColors.ink)),
                          const SizedBox(height: 7),
                          Text(product.name, style: const TextStyle(fontSize: 24, height: 1.15, fontWeight: FontWeight.w900, color: StoreColors.ink)),
                          if (product.specifications['brand'] != null)
                            Padding(padding: const EdgeInsets.only(top: 4), child: Text(product.specifications['brand'].toString(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: StoreColors.graphite600))),
                          if (product.comingSoon && availableDate != null)
                            Padding(padding: const EdgeInsets.only(top: 8), child: Text(_countdown(availableDate), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: StoreColors.ink))),
                          if (product.reviewCount > 0) ...[
                            const SizedBox(height: 8),
                            Row(children: [
                              const Icon(Icons.star, size: 16, color: Color(0xFFB8860B)),
                              const SizedBox(width: 5),
                              Text((product.rating ?? 0).toStringAsFixed(1), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              Text(' (' + product.reviewCount.toString() + ')', style: const TextStyle(fontSize: 11, color: StoreColors.graphite600)),
                            ]),
                          ],
                          const SizedBox(height: 12),
                          if (product.variations.isEmpty)
                            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                              Text(product.comingSoon && product.price <= 0 ? 'Price coming at launch' : formatMoney(_price, product.currency), style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: StoreColors.ink)),
                              if (product.previousPrice != null && product.previousPrice! > _price) ...[
                                const SizedBox(width: 9),
                                Padding(padding: const EdgeInsets.only(bottom: 3), child: Text(formatMoney(product.previousPrice!, product.currency), style: const TextStyle(fontSize: 13, color: StoreColors.graphite400, decoration: TextDecoration.lineThrough))),
                              ],
                            ]),
                          const SizedBox(height: 12),
                          Wrap(spacing: 8, runSpacing: 8, children: [
                            _MetaPill(text: product.condition),
                            if (product.location != null && product.location!.isNotEmpty)
                              _MetaPill(icon: LucideIcons.mapPin, text: product.location!),
                            _SellingMethodPill(method: product.sellingMethod),
                          ]),
                          if (!product.comingSoon) ...[
                            const SizedBox(height: 14),
                            _DeliveryEstimate(days: product.estimatedDeliveryDays ?? 7),
                            const SizedBox(height: 7),
                            Text(
                              'Shipping: ' + (product.deliveryFee == null ? 'Standard delivery fee applies at checkout' : product.deliveryFee == 0 ? 'Free shipping' : formatMoney(product.deliveryFee!, product.currency)),
                              style: const TextStyle(fontSize: 11, color: StoreColors.graphite600),
                            ),
                          ],
                          if (product.variations.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(formatMoney(_price, product.currency), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: StoreColors.ink)),
                            const SizedBox(height: 12),
                            const Text('Choose an option', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 9),
                            Wrap(spacing: 8, runSpacing: 8, children: product.variations.map((variation) => ChoiceChip(
                              label: Text(variation.label + ' · ' + formatMoney(variation.price, product.currency)),
                              selected: _variation?.key == variation.key,
                              onSelected: (_) {
                                setState(() { _variation = variation; _imageIndex = 0; });
                                _pageController.jumpToPage(0);
                              },
                              selectedColor: StoreColors.danfo,
                            )).toList()),
                          ],
                          if (product.sellingMethod == 'CHECKOUT' && product.stock > 0 && product.status == 'ACTIVE' && !product.comingSoon) ...[
                            const SizedBox(height: 18),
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
                          if (product.specifications['_productType'] == 'pre-order' && !product.comingSoon)
                            _PreOrderInfo(specifications: product.specifications),
                          if ((product.stock <= 0 || product.status == 'OUT_OF_STOCK') && !product.comingSoon) const Padding(
                            padding: EdgeInsets.only(top: 18),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('SOLD OUT', style: TextStyle(color: StoreColors.red, fontWeight: FontWeight.w900, letterSpacing: 1)),
                              SizedBox(height: 4),
                              Text('This product is currently unavailable.', style: TextStyle(fontSize: 12, color: StoreColors.graphite600)),
                            ]),
                          ),
                          if (product.comingSoon) ...[
                            const SizedBox(height: 18),
                            if (product.sellingMethod == 'EXTERNAL_LINK' && product.externalUrl != null && RegExp(r'^https?://', caseSensitive: false).hasMatch(product.externalUrl!.trim()))
                              SizedBox(width: double.infinity, child: FilledButton(onPressed: () => launchUrl(Uri.parse(product.externalUrl!.trim()), mode: LaunchMode.externalApplication), child: const Text('Join the waitlist')))
                            else
                              ComingSoonWaitlist(productId: product.id, productName: product.name),
                          ],
                          if (!product.comingSoon && !product.sellingMethodUnavailable)
                            ProductAlerts(productId: product.id, productName: product.name, currentPrice: product.price, outOfStock: product.stock <= 0 || product.status == 'OUT_OF_STOCK'),
                          if (caution) _StoreCaution(storeSlug: storeSlug),
                          if (storeSlug.isNotEmpty) _storeCard(storeName, storeSlug, storeLogo, storeBanner, badges),
                          if (product.description.trim().isNotEmpty) ...[
                            const SizedBox(height: 25),
                            const Text('Description', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 8),
                            MarkdownDescription(value: product.description),
                          ],
                          if (product.specifications.entries.any((entry) => !entry.key.startsWith('_') && entry.value.toString().trim().isNotEmpty)) ...[
                            const SizedBox(height: 22),
                            const Text('Specifications', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 8),
                            ...product.specifications.entries.where((entry) => !entry.key.startsWith('_') && entry.value.toString().trim().isNotEmpty).map((entry) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              child: Row(children: [
                                Expanded(child: Text(entry.key, style: const TextStyle(fontSize: 12, color: StoreColors.graphite600))),
                                Expanded(child: Text(entry.value.toString(), textAlign: TextAlign.end, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
                              ]),
                            )),
                          ],
                          if (_sponsored.isNotEmpty) ...[
                            const SizedBox(height: 25),
                            Text('Sponsored for ' + (product.categoryName ?? 'this category'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                            const Text('Relevant paid placements from TTFL vendors.', style: TextStyle(fontSize: 11, color: StoreColors.graphite600)),
                            const SizedBox(height: 9),
                            ..._sponsored.map(_sponsoredCard),
                          ],
                          const SizedBox(height: 18),
                          ReviewsSection(productId: product.id, avgRating: product.rating, reviewCount: product.reviewCount),
                          if (_related.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            const Text('Products you may like', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                            Text('Similar products from the same category.', style: const TextStyle(fontSize: 12, color: StoreColors.graphite600)),
                            const SizedBox(height: 12),
                            SizedBox(height: 355, child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _related.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 13),
                              itemBuilder: (_, index) => ProductCard(product: _related[index]),
                            )),
                          ],
                          if (_extrasLoading) const Padding(padding: EdgeInsets.only(top: 12), child: Center(child: SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2)))),
                        ]),
                      )),
                    ]),
      bottomNavigationBar: product == null || _loading ? null : SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: product.comingSoon || product.sellingMethodUnavailable
              ? const SizedBox.shrink()
              : product.sellingMethod == 'CHECKOUT'
                  ? (product.stock <= 0 || product.status != 'ACTIVE')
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
                          child: product.sellingMethod == 'WHATSAPP'
                              ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                  SizedBox(width: 18, height: 18, child: SvgPicture.asset('assets/whatsapp.svg', colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn))),
                                  const SizedBox(width: 8),
                                  const Text('Contact seller on WhatsApp'),
                                ])
                              : const Text("Buy on seller's website"),
                        ))
                      : const SizedBox.shrink(),
        ),
      ),
    );
  }

  Widget _gallery(StoreProduct product) {
    final media = product.media.isNotEmpty
        ? product.media
        : product.images.asMap().entries.map((entry) => ProductMedia(url: entry.value, position: entry.key, isVideo: false)).toList();
    final selectedImage = _variation?.imageUrl;
    if (media.isEmpty && selectedImage == null) {
      return Container(
        height: 320,
        color: StoreColors.cloud100,
        child: const Center(child: Icon(LucideIcons.image, size: 40, color: StoreColors.graphite400)),
      );
    }
    final poster = product.imageUrl;
    return Column(children: [
      AspectRatio(
        aspectRatio: 1,
        child: selectedImage != null
            ? CachedNetworkImage(
                imageUrl: selectedImage,
                fit: BoxFit.contain,
                placeholder: (_, __) => Container(color: StoreColors.cloud100),
                errorWidget: (_, __, ___) => Container(color: StoreColors.cloud100, child: const Center(child: Icon(LucideIcons.imageOff))),
              )
            : PageView.builder(
                controller: _pageController,
                itemCount: media.length,
                onPageChanged: (index) => setState(() => _imageIndex = index),
                itemBuilder: (_, index) {
                  final item = media[index];
                  if (item.isVideo) {
                    return ProductVideoPlayer(url: item.url, poster: poster, showControls: true);
                  }
                  return CachedNetworkImage(
                    imageUrl: item.url,
                    fit: BoxFit.contain,
                    placeholder: (_, __) => Container(color: StoreColors.cloud100),
                    errorWidget: (_, __, ___) => Container(color: StoreColors.cloud100, child: const Center(child: Icon(LucideIcons.imageOff))),
                  );
                },
              ),
      ),
      if (media.length > 1) SizedBox(
        height: 72,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          scrollDirection: Axis.horizontal,
          itemCount: media.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, index) {
            final item = media[index];
            return GestureDetector(
              onTap: () {
                setState(() => _imageIndex = index);
                if (selectedImage == null) {
                  _pageController.animateToPage(index, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
                }
              },
              child: Container(
                width: 56,
                decoration: BoxDecoration(
                  border: Border.all(color: _imageIndex == index ? StoreColors.ink : StoreColors.line, width: _imageIndex == index ? 2 : 1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: item.isVideo
                      ? Stack(fit: StackFit.expand, children: [
                          if (poster != null) CachedNetworkImage(imageUrl: poster, fit: BoxFit.cover) else Container(color: StoreColors.cloud100),
                          const Center(child: Icon(LucideIcons.circlePlay, size: 22, color: Colors.white)),
                        ])
                      : CachedNetworkImage(imageUrl: item.url, fit: BoxFit.cover),
                ),
              ),
            );
          },
        ),
      ),
    ]);
  }

  Widget _storeCard(String name, String slug, String? logo, String? banner, List<String> badges) => InkWell(
    onTap: () => launchUrl(Uri.parse('https://ttflstore.name.ng/store/' + Uri.encodeComponent(slug)), mode: LaunchMode.externalApplication),
    child: Container(
      margin: const EdgeInsets.only(top: 18),
      decoration: BoxDecoration(color: StoreColors.white, border: Border.all(color: StoreColors.line), borderRadius: BorderRadius.circular(9)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (banner != null && banner.isNotEmpty)
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
            child: SizedBox(height: 75, width: double.infinity, child: CachedNetworkImage(imageUrl: banner, fit: BoxFit.cover)),
          ),
        Padding(
          padding: const EdgeInsets.all(13),
          child: Row(children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: StoreColors.cloud100,
              backgroundImage: logo != null && logo.isNotEmpty ? CachedNetworkImageProvider(logo) : null,
              child: logo == null || logo.isEmpty ? const Icon(LucideIcons.store) : null,
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
              const Text('Visit store', style: TextStyle(fontSize: 11, color: StoreColors.graphite600)),
            ])),
            const Icon(LucideIcons.arrowUpRight, size: 18, color: StoreColors.graphite600),
          ]),
        ),
        if (badges.isNotEmpty)
          Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), child: StoreBadges(badges: badges)),
      ]),
    ),
  );

  Widget _sponsoredCard(Map<String,dynamic> campaign) {
    final type = (campaign['target_type'] ?? '').toString();
    final title = type == 'STORE' ? (campaign['storeName'] ?? '').toString()
        : type == 'PRODUCT' ? (campaign['productName'] ?? '').toString()
        : type == 'SERVICE' ? (campaign['serviceTitle'] ?? '').toString()
        : (campaign['storeName'] ?? campaign['productName'] ?? campaign['serviceTitle'] ?? '').toString();
    final slug = type == 'STORE' ? campaign['storeSlug']?.toString()
        : type == 'PRODUCT' || type == 'COMING_SOON' ? campaign['productSlug']?.toString()
        : campaign['serviceSlug']?.toString();
    final route = type == 'STORE' ? '/store/' : type == 'SERVICE' ? '/services/' : '/products/';
    final logo = campaign['storeLogoUrl']?.toString();
    return InkWell(
      onTap: slug == null || slug.isEmpty ? null : () => launchUrl(
        Uri.parse('https://ttflstore.name.ng' + route + Uri.encodeComponent(slug)),
        mode: LaunchMode.externalApplication,
      ),
      child: Container(
        margin: const EdgeInsets.only(top: 7),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: StoreColors.white, border: Border.all(color: StoreColors.line), borderRadius: BorderRadius.circular(8)),
        child: Row(children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: StoreColors.cloud100,
            backgroundImage: logo != null && logo.isNotEmpty ? CachedNetworkImageProvider(logo) : null,
            child: logo == null || logo.isEmpty ? const Icon(LucideIcons.store, size: 18) : null,
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            const Text('Paid placement', style: TextStyle(fontSize: 10, color: StoreColors.graphite600)),
          ])),
          const Icon(LucideIcons.arrowRight, size: 16),
        ]),
      ),
    );
  }


}

class _StoreCaution extends StatelessWidget {
  const _StoreCaution({required this.storeSlug});
  final String storeSlug;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 15),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: const Color(0xFFFFF5D8), border: Border.all(color: const Color(0xFFE6C96A)), borderRadius: BorderRadius.circular(9)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Row(children: [
        Icon(LucideIcons.triangleAlert, size: 17, color: Color(0xFF8A6500)),
        SizedBox(width: 7),
        Text('Order with caution', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
      ]),
      const SizedBox(height: 6),
      const Text('Recent customer reviews show repeated bad-review signals for this store. We recommend reviewing the store feedback before ordering.', style: TextStyle(fontSize: 11, height: 1.45, color: StoreColors.graphite700)),
      Align(alignment: Alignment.centerLeft, child: TextButton(
        onPressed: () => launchUrl(Uri.parse('https://ttflstore.name.ng/stores/' + Uri.encodeComponent(storeSlug) + '/reviews'), mode: LaunchMode.externalApplication),
        child: const Text('View recent store reviews'),
      )),
    ]),
  );
}

class _SellingMethodPill extends StatelessWidget {
  const _SellingMethodPill({required this.method});
  final String method;
  @override
  Widget build(BuildContext context) {
    final label = method == 'EXTERNAL_LINK' ? "Sold on seller's site" : method == 'WHATSAPP' ? 'Sold via WhatsApp' : 'TTFL Store checkout';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(color: StoreColors.cloud100, borderRadius: BorderRadius.circular(5)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (method == 'EXTERNAL_LINK') const Icon(LucideIcons.externalLink, size: 12, color: StoreColors.graphite600),
        if (method == 'CHECKOUT') const Icon(LucideIcons.shieldCheck, size: 12, color: StoreColors.graphite600),
        if (method == 'WHATSAPP') SizedBox(width: 12, height: 12, child: SvgPicture.asset('assets/whatsapp.svg')),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: StoreColors.graphite700)),
      ]),
    );
  }
}

String _countdown(DateTime availableAt) {
  final remaining = availableAt.difference(DateTime.now());
  if (remaining.isNegative) return 'Launching soon';
  final days = remaining.inDays;
  final hours = remaining.inHours.remainder(24);
  final minutes = remaining.inMinutes.remainder(60);
  if (days > 0) return 'Available in ' + days.toString() + 'd ' + hours.toString() + 'h';
  if (hours > 0) return 'Available in ' + hours.toString() + 'h ' + minutes.toString() + 'm';
  return 'Available in ' + minutes.toString() + 'm';
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.text, this.icon});
  final String text;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    decoration: BoxDecoration(color: StoreColors.cloud100, borderRadius: BorderRadius.circular(5)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      if (icon != null) Icon(icon, size: 12, color: StoreColors.graphite600),
      if (icon != null) const SizedBox(width: 4),
      Text(text, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: StoreColors.graphite700)),
    ]),
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.background});
  final String label;
  final Color background;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(3)),
    child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .5)),
  );
}
class _DeliveryEstimate extends StatelessWidget {
  const _DeliveryEstimate({required this.days});
  final int days;
  @override
  Widget build(BuildContext context) {
    final date = DateTime.now().add(Duration(days: days));
    return Row(children: [
      const Icon(LucideIcons.truck, size: 15, color: StoreColors.green),
      const SizedBox(width: 7),
      Text('Estimated delivery: ' + DateFormat('EEE, d MMM', 'en_NG').format(date), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: StoreColors.graphite700)),
    ]);
  }
}
class _PreOrderInfo extends StatelessWidget {
  const _PreOrderInfo({required this.specifications});
  final Map<String,dynamic> specifications;
  @override
  Widget build(BuildContext context) {
    final release = specifications['_preOrderReleaseDate']?.toString();
    final date = release == null ? null : DateTime.tryParse(release);
    return Container(
      margin: const EdgeInsets.only(top: 15),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(color: StoreColors.cloud100, border: Border.all(color: StoreColors.line), borderRadius: BorderRadius.circular(9)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Pre-order this product', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
        if (date != null) Padding(padding: const EdgeInsets.only(top: 5), child: Text('Expected release: ' + DateFormat('d MMMM yyyy', 'en_NG').format(date), style: const TextStyle(fontSize: 12))),
        const SizedBox(height: 7),
        Text((specifications['_preOrderTerms'] ?? 'Full payment is collected at checkout. The vendor will fulfil the order on or after the expected release date.').toString(), style: const TextStyle(fontSize: 12, height: 1.45, color: StoreColors.graphite700)),
        const SizedBox(height: 7),
        const Text('Release dates are estimates, not guaranteed delivery dates. Your order will be placed through TTFL Store checkout.', style: TextStyle(fontSize: 10, color: StoreColors.graphite600)),
      ]),
    );
  }
}
