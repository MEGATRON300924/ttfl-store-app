import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/api_client.dart';
import '../core/session_store.dart';
import '../models/product.dart';
import '../core/theme.dart';
import '../state/cart_store.dart';
import '../state/wishlist_store.dart';
import '../screens/cart_screen.dart';
import '../screens/login_screen.dart';
import '../screens/product_screen.dart';
import 'product_video_player.dart';

String formatMoney(num amount, [String currency = '₦']) =>
    currency + NumberFormat('#,##0.##', 'en_NG').format(amount);

class ProductCard extends StatefulWidget {
  const ProductCard({super.key, required this.product});
  final StoreProduct product;
  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  bool _busy = false;
  final _api = ApiClient();

  Future<void> _toggleWishlist() async {
    if (await SessionStore.instance.accessToken == null) {
      if (!mounted) { return; }
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      await WishlistStore.instance.load();
      if (await SessionStore.instance.accessToken == null) { return; }
    }
    try {
      await WishlistStore.instance.toggle(widget.product.id);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error is ApiException ? error.message : 'Could not update your wishlist.')),
        );
      }
    }
  }

  Future<void> _purchase({required bool openCart}) async {
    if (_busy) { return; }
    setState(() => _busy = true);
    try {
      final response = await _api.get('/api/products/' + Uri.encodeComponent(widget.product.slug));
      final raw = response['product'] is Map
          ? Map<String,dynamic>.from(response['product'])
          : response;
      final product = StoreProduct.fromJson(raw);
      if (raw['status'] != 'ACTIVE' || product.stock <= 0 || product.comingSoon || product.sellingMethod != 'CHECKOUT') {
        throw ApiException('This product is not currently available for checkout.');
      }
      await CartStore.instance.add(product);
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
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error is ApiException ? error.message : 'Could not add this product to your cart.')),
        );
      }
    } finally {
      if (mounted) { setState(() => _busy = false); }
    }
  }

  Future<void> _contactSeller() async {
    final product = widget.product;
    final number = (product.whatsappNumber ?? '').replaceAll(RegExp(r'\D'), '');
    if (number.isEmpty) return;
    final normalized = number.startsWith('0') ? '234' + number.substring(1) : number;
    final message = Uri.encodeComponent('Hi, I\'m interested in "' + product.name + '" on TTFL Store.');
    await launchUrl(
      Uri.parse('https://wa.me/' + normalized + '?text=' + message),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    if (product.comingSoon) return _ComingSoonProductCard(product: product);
    final discount = product.previousPrice != null && product.previousPrice! > product.price
        ? ((1 - product.price / product.previousPrice!) * 100).round() : null;
    final deliveryDate = DateTime.now().add(Duration(days: product.estimatedDeliveryDays ?? 7));
    final deliveryText = DateFormat('EEE, d MMM', 'en_NG').format(deliveryDate);

    return SizedBox(
      width: 164,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Stack(children: [
              Positioned.fill(
                child: InkWell(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProductScreen(slug: product.slug))),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: product.videoUrl != null
                        ? ProductVideoPlayer(url: product.videoUrl!, poster: product.imageUrl, autoplay: true, showControls: false)
                        : product.imageUrl == null
                            ? Container(color: StoreColors.cloud100, child: const Center(child: Icon(LucideIcons.image, color: StoreColors.graphite400)))
                            : CachedNetworkImage(
                            imageUrl: product.imageUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(color: StoreColors.cloud100),
                            errorWidget: (_, __, ___) => Container(color: StoreColors.cloud100, child: const Center(child: Icon(LucideIcons.imageOff, color: StoreColors.graphite400))),
                          ),
                  ),
                ),
              ),
              if (product.sponsored)
                const Positioned(left: 7, top: 7, child: _ProductBadge(label: 'Sponsored')),
              if (discount != null)
                Positioned(bottom: 7, right: 7, child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFE5484D), borderRadius: BorderRadius.circular(4)),
                  child: Text('-' + discount.toString() + '%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11)),
                )),
              Positioned(
                right: 7, top: 7,
                child: AnimatedBuilder(
                  animation: WishlistStore.instance,
                  builder: (_, __) {
                    final liked = WishlistStore.instance.contains(product.id);
                    return Material(
                      color: Colors.white.withValues(alpha: .95),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _toggleWishlist,
                        child: Padding(
                          padding: const EdgeInsets.all(7),
                          child: Icon(liked ? Icons.favorite : LucideIcons.heart, size: 15, color: liked ? const Color(0xFFE5484D) : StoreColors.graphite700),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (product.sellingMethod == 'WHATSAPP' || product.sellingMethod == 'EXTERNAL_LINK')
                Positioned(
                  right: 7, bottom: 7,
                  child: Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      color: product.sellingMethod == 'WHATSAPP' ? const Color(0xFF25D366) : Colors.white.withValues(alpha: .95),
                      shape: BoxShape.circle,
                    ),
                    child: product.sellingMethod == 'WHATSAPP' ? Padding(padding: const EdgeInsets.all(6), child: SvgPicture.asset('assets/whatsapp.svg', colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn))) : const Icon(LucideIcons.externalLink, size: 15, color: StoreColors.graphite700),
                  ),
                ),
            ]),
          ),
          InkWell(
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProductScreen(slug: product.slug))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 8),
              Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Flexible(child: Text(formatMoney(product.price, product.currency), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: StoreColors.ink))),
                if (product.previousPrice != null && product.previousPrice! > product.price) ...[
                  const SizedBox(width: 6),
                  Flexible(child: Text(formatMoney(product.previousPrice!, product.currency), style: const TextStyle(fontSize: 10, color: StoreColors.graphite400, decoration: TextDecoration.lineThrough))),
                ],
              ]),
              const SizedBox(height: 3),
              Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, height: 1.25, fontWeight: FontWeight.w600, color: StoreColors.graphite900)),
              if ((product.rating ?? 0) > 0 || product.reviewCount > 0) ...[
                const SizedBox(height: 5),
                Row(children: [
                  const Icon(LucideIcons.star, size: 13, color: Color(0xFFB8860B)),
                  const SizedBox(width: 4),
                  Text((product.rating ?? 0).toString() + ' (' + product.reviewCount.toString() + ')', style: const TextStyle(fontSize: 11, color: StoreColors.graphite600)),
                ]),
              ],
              const SizedBox(height: 5),
              Text('Delivery by $deliveryText', style: const TextStyle(fontSize: 10.5, color: StoreColors.graphite600)),
              if (product.vendorName != null) ...[
                const SizedBox(height: 5),
                Row(children: [
                  if (product.vendorVerified) const Icon(LucideIcons.badgeCheck, size: 13, color: StoreColors.green),
                  const SizedBox(width: 3),
                  Expanded(child: Text(product.vendorName!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: StoreColors.graphite600))),
                  if (product.location != null) Text(' · ' + product.location!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: StoreColors.graphite400)),
                ]),
              ],
            ]),
          ),
          if (!product.comingSoon && product.sellingMethod == 'CHECKOUT') ...[
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, height: 34, child: FilledButton(
              onPressed: _busy ? null : () => _purchase(openCart: true),
              style: FilledButton.styleFrom(padding: EdgeInsets.zero, backgroundColor: StoreColors.danfo, foregroundColor: StoreColors.ink),
              child: const Text('Buy now', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
            )),
            const SizedBox(height: 5),
            SizedBox(width: double.infinity, height: 34, child: OutlinedButton(
              onPressed: _busy ? null : () => _purchase(openCart: false),
              style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, side: const BorderSide(color: StoreColors.graphite400)),
              child: _busy ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)) : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(LucideIcons.shoppingCart, size: 13), SizedBox(width: 5), Text('Add to cart', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
              ]),
            )),
          ] else if (!product.comingSoon && product.sellingMethod == 'WHATSAPP') ...[
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, height: 36, child: FilledButton(
              onPressed: (product.whatsappNumber?.isNotEmpty ?? false) ? _contactSeller : () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProductScreen(slug: product.slug))),
              style: FilledButton.styleFrom(padding: EdgeInsets.zero, backgroundColor: const Color(0xFF25D366)),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [SizedBox(width: 14, height: 14, child: SvgPicture.asset('assets/whatsapp.svg', colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn))), const SizedBox(width: 5), const Flexible(child: Text('Contact seller on WhatsApp', textAlign: TextAlign.center, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800)))]),
            )),
          ],
        ],
      ),
    );
  }
}

class _ComingSoonProductCard extends StatefulWidget {
  const _ComingSoonProductCard({required this.product});
  final StoreProduct product;
  @override
  State<_ComingSoonProductCard> createState() => _ComingSoonProductCardState();
}
class _ComingSoonProductCardState extends State<_ComingSoonProductCard> {
  int? _waitlistCount;
  @override
  void initState() { super.initState(); _loadCount(); }
  Future<void> _loadCount() async {
    try {
      final result = await ApiClient().get('/api/products/alerts/' + Uri.encodeComponent(widget.product.id) + '/waitlist');
      if (mounted) setState(() => _waitlistCount = (result['count'] as num?)?.toInt());
    } catch (_) {}
  }
  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final available = product.availableAt == null ? null : DateTime.tryParse(product.availableAt!);
    final countdown = available == null ? null : _countdown(available);
    return SizedBox(
      width: 164,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProductScreen(slug: product.slug))),
          child: AspectRatio(aspectRatio: 4 / 3, child: Stack(children: [
            Positioned.fill(child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: product.imageUrl == null
                  ? Container(color: StoreColors.cloud100, child: const Center(child: Icon(LucideIcons.image, size: 28, color: StoreColors.graphite400)))
                  : CachedNetworkImage(imageUrl: product.imageUrl!, fit: BoxFit.cover, placeholder: (_, __) => Container(color: StoreColors.cloud100), errorWidget: (_, __, ___) => Container(color: StoreColors.cloud100, child: const Center(child: Icon(LucideIcons.imageOff)))),
            )),
            Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black.withValues(alpha: .05), Colors.black.withValues(alpha: .8)]),
            ))),
            const Positioned(left: 8, top: 8, child: _ProductBadge(label: 'COMING SOON')),
            Positioned(left: 9, right: 9, bottom: 9, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (countdown != null) Text(countdown, style: const TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.w700)),
              Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.2, fontWeight: FontWeight.w900)),
            ])),
          ])),
        ),
        const SizedBox(height: 8),
        if (product.price > 0) Text(formatMoney(product.price, product.currency), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: StoreColors.ink))
        else const Text('Price coming at launch', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: StoreColors.graphite600)),
        const SizedBox(height: 4),
        Row(children: [
          const Icon(LucideIcons.users, size: 13, color: StoreColors.graphite600),
          const SizedBox(width: 4),
          Text(_waitlistCount == null ? 'Waitlist' : _waitlistCount.toString() + (_waitlistCount == 1 ? ' waiting' : ' waiting'), style: const TextStyle(fontSize: 10, color: StoreColors.graphite600)),
        ]),
        const SizedBox(height: 8),
        SizedBox(width: double.infinity, height: 34, child: OutlinedButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProductScreen(slug: product.slug))),
          style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, side: const BorderSide(color: StoreColors.graphite400)),
          child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(LucideIcons.bell, size: 13), SizedBox(width: 5), Text('Notify me', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
          ]),
        )),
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

class _ProductBadge extends StatelessWidget {
  const _ProductBadge({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .95), borderRadius: BorderRadius.circular(12), border: Border.all(color: StoreColors.line)),
    child: Text(label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: StoreColors.graphite700)),
  );
}
