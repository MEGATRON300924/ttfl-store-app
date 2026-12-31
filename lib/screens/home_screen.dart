import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../state/cart_store.dart';
import '../widgets/product_card.dart';
import '../widgets/section_header.dart';
import 'package:url_launcher/url_launcher.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onShop, required this.onCart, required this.onCategory});
  final VoidCallback onShop, onCart;
  final ValueChanged<String> onCategory;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}
class _HomeScreenState extends State<HomeScreen> {
  final _api = ApiClient();
  bool _loading = true;
  String? _error;
  List<StoreCategory> _categories = [];
  List<StoreProduct> _flash = [], _trending = [], _newest = [], _coming = [], _launched = [], _featured = [];
  List<Map<String,dynamic>> _verifiedStores = [], _featuredStores = [], _sponsored = [], _events = [];
  List<StoreProduct> _blackFriday = [];
  int _verifiedCount = 0;
  String? _campaignHeadline, _campaignSubheadline;
  bool _campaignLive = false;

  @override
  void initState() { super.initState(); unawaited(_load()); }

  List<dynamic> _list(Map<String,dynamic> response, [String key = 'items']) {
    final value = response[key];
    return value is List ? value : const [];
  }
  List<StoreProduct> _products(Map<String,dynamic> response, [String key = 'items']) =>
      _list(response, key).whereType<Map>().map((e) => StoreProduct.fromJson(Map<String,dynamic>.from(e))).toList();

  StoreProduct _mapFlashDeal(Map raw) {
    final item = Map<String, dynamic>.from(raw);
    return StoreProduct.fromJson({
      'id': item['productId'] ?? item['id'],
      'slug': item['slug'],
      'name': item['name'],
      'price': item['salePrice'] ?? item['price'],
      'previousPrice': item['price'],
      'currency': '₦',
      'stock': 0,
      'sellingMethod': 'CHECKOUT',
      'images': item['imageUrl'] is String ? [{'url': item['imageUrl'], 'position': 0}] : [],
      'vendor': {
        'storeName': item['storeName'],
        'storeSlug': item['storeSlug'],
        'verified': item['verified'] == true,
      },
    });
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    final results = await Future.wait([
      _api.get('/api/flash-deals'),
      _api.get('/api/products?sort=relevance&limit=24'),
      _api.get('/api/products?sort=newest&limit=24'),
      _api.get('/api/featured/products?placement=HOMEPAGE&limit=10'),
      _api.get('/api/featured/stores?limit=8'),
      _api.get('/api/store-profile/public/directory?verified=true&limit=3&page=1'),
      _api.get('/api/ads/active?targetType=STORE&limit=8'),
      _api.get('/api/products?sort=launched&limit=12'),
      _api.get('/api/partner-events/events'),
      _api.get('/api/settings/black-friday/public'),
      _api.get('/api/categories'),
    ].map((future) => future.catchError((Object _) => <String,dynamic>{'__requestFailed': true})));
    if (!mounted) return;
    final flash = results[0]['deals'] is List ? results[0]['deals'] as List : const [];
    final trending = _products(results[1]);
    final newest = _products(results[2]);
    final featuredRaw = _list(results[3]);
    final stores = results[5]['stores'] is List ? results[5]['stores'] as List : const [];
    final sponsored = results[6]['campaigns'] is List ? results[6]['campaigns'] as List : const [];
    final launched = _products(results[7]);
    final events = results[8]['events'] is List ? results[8]['events'] as List : const [];
    final campaign = results[9];
    final categoryRaw = results[10]['categories'] is List ? results[10]['categories'] as List
        : results[10]['items'] is List ? results[10]['items'] as List
        : results[10]['data'] is List ? results[10]['data'] as List : const [];
    setState(() {
      _flash = flash
          .whereType<Map>()
          .where((item) => item['blackFriday'] != true)
          .map(_mapFlashDeal)
          .toList();
      _blackFriday = campaign['isLive'] == true
          ? flash.whereType<Map>().where((item) => item['blackFriday'] == true).map(_mapFlashDeal).toList()
          : <StoreProduct>[];
      _sponsored = sponsored.whereType<Map>().map((e) => Map<String,dynamic>.from(e)).toList();
      _events = events.whereType<Map>().map((e) => Map<String,dynamic>.from(e)).toList();
      _trending = trending.where((p) => !p.comingSoon).take(12).toList();
      _newest = newest.where((p) => !p.comingSoon).take(12).toList();
      _coming = newest.where((p) => p.comingSoon).take(8).toList();
      _launched = launched.where((p) => !p.comingSoon).take(12).toList();
      _featured = featuredRaw.whereType<Map>().map((e) {
        final item = Map<String,dynamic>.from(e);
        return StoreProduct.fromJson(item['product'] is Map ? Map<String,dynamic>.from(item['product']) : item);
      }).toList();
      _verifiedStores = stores.whereType<Map>().map((e) => Map<String,dynamic>.from(e)).toList();
      final featuredStoreRaw = results[4]['items'] is List ? results[4]['items'] as List : const [];
      _featuredStores = featuredStoreRaw.whereType<Map>().map((e) => Map<String,dynamic>.from(e)).toList();
      _verifiedCount = (results[5]['pagination'] is Map ? (results[5]['pagination']['total'] as num?)?.toInt() : null) ?? _verifiedStores.length;
      _campaignLive = campaign['isLive'] == true;
      if (campaign['campaign'] is Map) {
        _campaignHeadline = campaign['campaign']['headline']?.toString();
        _campaignSubheadline = campaign['campaign']['subheadline']?.toString();
      }
      _categories = categoryRaw.whereType<Map>().map((e) => StoreCategory.fromJson(Map<String,dynamic>.from(e))).where((e) => e.name.isNotEmpty && e.slug.isNotEmpty).toList();
      _loading = false;
      if (results.every((e) => e['__requestFailed'] == true)) _error = 'Could not connect to TTFL Store right now.';
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(slivers: [
        SliverAppBar(
          pinned: true, floating: false, backgroundColor: StoreColors.white,
          titleSpacing: 16, title: Row(children: [
            Image.asset('assets/icon.png', width: 34, height: 34, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            const SizedBox(width: 9),
            const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('TTFL Store', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: StoreColors.ink)),
              Text('THE TRON FORGE MARKETPLACE', style: TextStyle(fontSize: 7.5, fontWeight: FontWeight.w800, letterSpacing: 1.05, color: StoreColors.graphite600)),
            ]),
          ]),
          actions: [
            IconButton(onPressed: widget.onShop, icon: const Icon(LucideIcons.search, size: 21)),
            AnimatedBuilder(animation: CartStore.instance, builder: (_, __) => IconButton(
              onPressed: widget.onCart,
              icon: Badge(isLabelVisible: CartStore.instance.itemCount > 0, label: Text(CartStore.instance.itemCount.toString()), child: const Icon(LucideIcons.shoppingCart, size: 21)),
            )),
            const SizedBox(width: 4),
          ],
        ),
        if (_campaignLive && _campaignHeadline != null) SliverToBoxAdapter(child: Container(
          color: StoreColors.ink, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_campaignHeadline!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            if (_campaignSubheadline != null) Text(_campaignSubheadline!, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ])), const Text('Shop deals', style: TextStyle(color: StoreColors.danfo, fontWeight: FontWeight.w800))]),
        )),
        SliverToBoxAdapter(child: _hero()),
        if (_loading) const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator(color: StoreColors.ink)))
        else if (_error != null) SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
          const Icon(LucideIcons.wifiOff, size: 30, color: StoreColors.graphite600),
          const SizedBox(height: 8), Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 10), OutlinedButton(onPressed: _load, child: const Text('Try again')),
        ])))
        else ...[
          if (_events.isNotEmpty) SliverToBoxAdapter(child: _eventsSection()),
          if (_sponsored.isNotEmpty) SliverToBoxAdapter(child: _sponsoredSection()),
          if (_categories.isNotEmpty) SliverToBoxAdapter(child: _categorySection()),
          if (_blackFriday.isNotEmpty) SliverToBoxAdapter(child: _productSection('Black Friday Specials', 'Exclusive event prices from participating TTFL Store vendors', _blackFriday)),
          if (_flash.isNotEmpty) SliverToBoxAdapter(child: _productSection('Flash deals', 'Prices drop for a limited time', _flash)),
          if (_coming.isNotEmpty) SliverToBoxAdapter(child: _productSection('Coming Soon', "Get a first look at what's about to launch", _coming)),
          if (_launched.isNotEmpty) SliverToBoxAdapter(child: _productSection('Just Came In', 'Products that just launched on TTFL Store', _launched)),
          if (_featured.isNotEmpty) SliverToBoxAdapter(child: _productSection('Featured products', 'Hand-picked by TTFL Store', _featured)),
          if (_featuredStores.isNotEmpty) SliverToBoxAdapter(child: _storeSection()),
          SliverToBoxAdapter(child: _sellBanner()),
          if (_trending.isNotEmpty) SliverToBoxAdapter(child: _productSection('Trending now', 'What buyers are viewing most', _trending)),
          if (_newest.isNotEmpty) SliverToBoxAdapter(child: _productSection('New arrivals', 'Freshly listed this week', _newest)),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ]),
    ),
  );

  Widget _hero() => Column(children: [
    Container(
      width: double.infinity, color: StoreColors.danfo,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 25),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Buy it from a Nigerian seller.', style: TextStyle(fontSize: 36, height: 1.0, fontWeight: FontWeight.w900, letterSpacing: -1.4, color: StoreColors.ink)),
        const SizedBox(height: 12),
        const Text('Compare prices across stores, then pay the way that suits you.', style: TextStyle(fontSize: 14, height: 1.5, fontWeight: FontWeight.w500, color: StoreColors.ink)),
        const SizedBox(height: 18),
        Wrap(spacing: 9, runSpacing: 9, children: [
          FilledButton(style: FilledButton.styleFrom(backgroundColor: StoreColors.ink, foregroundColor: Colors.white), onPressed: widget.onShop, child: const Text('Start shopping')),
          OutlinedButton(style: OutlinedButton.styleFrom(foregroundColor: StoreColors.ink, side: const BorderSide(color: StoreColors.ink, width: 1.5)), onPressed: () => launchUrl(Uri.parse('https://ttflstore.name.ng/sell'), mode: LaunchMode.externalApplication), child: const Text('Sell on TTFL Store')),
        ]),
      ]),
    ),
    Container(height: 18, decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [StoreColors.ink, StoreColors.danfo, StoreColors.ink, StoreColors.danfo], stops: [0, .34, .67, 1]))),
    Container(color: StoreColors.white, padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const Icon(LucideIcons.badgeCheck, size: 17, color: StoreColors.green), const SizedBox(width: 7), Text(_verifiedCount > 0 ? 'Browse $_verifiedCount verified stores' : 'Browse verified stores', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13))]),
      const SizedBox(height: 6),
      if (_verifiedStores.isNotEmpty) ..._verifiedStores.take(3).map((store) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          CircleAvatar(radius: 19, backgroundColor: StoreColors.cloud100, backgroundImage: store['logoUrl'] is String ? CachedNetworkImageProvider(store['logoUrl'] as String) : null, child: store['logoUrl'] is String ? null : Text((store['storeName'] ?? store['name'] ?? '?').toString().isEmpty ? '?' : (store['storeName'] ?? store['name'] ?? '?').toString().substring(0, 1).toUpperCase())),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text((store['storeName'] ?? store['name'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            const Text('verified store', style: TextStyle(color: StoreColors.graphite600, fontSize: 11)),
          ])),
          if (store['verified'] == true) const Icon(LucideIcons.badgeCheck, size: 17, color: StoreColors.green),
        ]),
      )),
      TextButton(onPressed: () => launchUrl(Uri.parse('https://ttflstore.name.ng/stores'), mode: LaunchMode.externalApplication), child: const Text('Browse stores')),
    ])),
  ]);

  Widget _categorySection() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const SectionHeader(title: 'Shop by category'),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: GridView.builder(
      shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: _categories.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 1.25),
      itemBuilder: (_, i) {
        final category = _categories[i];
        return InkWell(onTap: () => widget.onCategory(category.slug), borderRadius: BorderRadius.circular(8), child: Container(
          padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: StoreColors.cloud100, borderRadius: BorderRadius.circular(8)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Icon(_categoryIcon(category.icon), size: 23, color: StoreColors.ink),
            Text(category.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, height: 1.2, fontWeight: FontWeight.w700, color: StoreColors.graphite900)),
          ]),
        ));
      },
    )),
  ]);

  IconData _categoryIcon(String? name) {
    final value = (name ?? '').toLowerCase().replaceAll('-', '').replaceAll('_', '');
    return switch (value) {
      'smartphone' || 'smartphones' || 'mobile' || 'phone' => LucideIcons.smartphone,
      'laptop' || 'computers' || 'computer' => LucideIcons.laptop,
      'shirt' || 'fashion' || 'clothing' => LucideIcons.shirt,
      'car' || 'automotive' || 'vehicles' => LucideIcons.car,
      'home' || 'homeappliances' || 'furniture' => LucideIcons.house,
      'book' || 'books' || 'education' => LucideIcons.bookOpen,
      'watch' || 'watches' => LucideIcons.watch,
      'gamepad' || 'gaming' => LucideIcons.gamepad2,
      'camera' || 'photography' => LucideIcons.camera,
      'headphones' || 'audio' => LucideIcons.headphones,
      'beauty' || 'health' => LucideIcons.heartPulse,
      'sport' || 'sports' => LucideIcons.trophy,
      _ => LucideIcons.package,
    };
  }

  Widget _productSection(String title, String subtitle, List<StoreProduct> products) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    SectionHeader(title: title, subtitle: subtitle, action: 'See all', onAction: widget.onShop),
    SizedBox(height: 360, child: ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16), scrollDirection: Axis.horizontal,
      itemCount: products.length, separatorBuilder: (_, __) => const SizedBox(width: 13),
      itemBuilder: (_, i) => ProductCard(product: products[i]),
    )),
  ]);

  Widget _eventsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'Events & Opportunities',
          subtitle: 'Trade fairs, exhibitions and opportunities for vendors and customers',
        ),
        SizedBox(
          height: 168,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: _events.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final event = _events[index];
              final partner = event['partner'] is Map
                  ? Map<String, dynamic>.from(event['partner'])
                  : <String, dynamic>{};
              final date = event['startsAt'] is String
                  ? DateTime.tryParse(event['startsAt'] as String)?.toLocal()
                  : null;
              final slug = (event['slug'] ?? '').toString();
              return InkWell(
                onTap: slug.isEmpty
                    ? null
                    : () => launchUrl(
                          Uri.parse('https://ttflstore.name.ng/events/' + slug),
                          mode: LaunchMode.externalApplication,
                        ),
                child: Container(
                  width: 245,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: StoreColors.white,
                    border: Border.all(color: StoreColors.line),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(LucideIcons.calendarDays, size: 15, color: StoreColors.graphite600),
                          const SizedBox(width: 5),
                          Text(
                            date == null ? (event['eventType'] ?? '').toString() : date.toString().split(' ').first,
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: StoreColors.graphite600),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        (event['title'] ?? '').toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        (partner['organizationName'] ?? '').toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: StoreColors.graphite600),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        (event['audience'] ?? '').toString(),
                        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: StoreColors.green),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _sponsoredSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'Sponsored stores',
          subtitle: 'Businesses promoting themselves on TTFL Store',
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: _sponsored.take(4).map((campaign) {
              final slug = (campaign['storeSlug'] ?? '').toString();
              final logo = campaign['storeLogoUrl'];
              return InkWell(
                onTap: slug.isEmpty
                    ? null
                    : () => launchUrl(
                          Uri.parse('https://ttflstore.name.ng/store/' + slug),
                          mode: LaunchMode.externalApplication,
                        ),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: StoreColors.white,
                    border: Border.all(color: StoreColors.line),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 23,
                        backgroundColor: StoreColors.cloud100,
                        backgroundImage: logo is String ? CachedNetworkImageProvider(logo) : null,
                        child: logo is String ? null : const Icon(LucideIcons.store),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (campaign['storeName'] ?? '').toString(),
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            const Row(
                              children: [
                                Icon(LucideIcons.megaphone, size: 13, color: StoreColors.graphite600),
                                SizedBox(width: 4),
                                Text('Sponsored', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: StoreColors.graphite600)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (campaign['storeVerified'] == true)
                        const Icon(LucideIcons.badgeCheck, size: 17, color: StoreColors.green),
                      const Icon(LucideIcons.arrowRight, size: 17, color: StoreColors.graphite400),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _storeSection() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const SectionHeader(title: 'Featured stores', subtitle: 'Stores selected by TTFL Store'),
    SizedBox(height: 112, child: ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16), scrollDirection: Axis.horizontal,
      itemCount: _featuredStores.length, separatorBuilder: (_, __) => const SizedBox(width: 10),
      itemBuilder: (_, i) {
        final featured = _featuredStores[i];
        final store = featured['vendor'] is Map ? Map<String,dynamic>.from(featured['vendor']) : featured;
        return Container(width: 230, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: StoreColors.white, border: Border.all(color: StoreColors.line), borderRadius: BorderRadius.circular(9)), child: Row(children: [
          CircleAvatar(radius: 25, backgroundColor: StoreColors.cloud100, backgroundImage: store['logoUrl'] is String ? CachedNetworkImageProvider(store['logoUrl'] as String) : null, child: store['logoUrl'] is String ? null : const Icon(LucideIcons.store)),
          const SizedBox(width: 10), Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text((store['storeName'] ?? store['name'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            if (store['verified'] == true) const Row(children: [Icon(LucideIcons.badgeCheck, size: 13, color: StoreColors.green), SizedBox(width: 3), Text('Verified', style: TextStyle(fontSize: 10, color: StoreColors.graphite600))]),
          ])),
        ]));
      },
    )),
  ]);

  Widget _sellBanner() => Container(margin: const EdgeInsets.fromLTRB(16, 25, 16, 4), padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: StoreColors.ink, borderRadius: BorderRadius.circular(9)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Have something to sell?', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
    const SizedBox(height: 7),
    const Text('Open a store, then get verified so buyers know who they are dealing with.', style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4)),
    const SizedBox(height: 13),
    FilledButton(style: FilledButton.styleFrom(backgroundColor: StoreColors.danfo, foregroundColor: StoreColors.ink), onPressed: () => launchUrl(Uri.parse('https://ttflstore.name.ng/sell'), mode: LaunchMode.externalApplication), child: const Text('Start selling')),
  ]));
}
