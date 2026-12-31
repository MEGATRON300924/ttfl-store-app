import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/session_store.dart';
import '../models/product.dart';
import '../core/theme.dart';
import '../state/cart_store.dart';
import '../screens/cart_screen.dart';
import '../screens/login_screen.dart';
import '../screens/product_screen.dart';

String formatMoney(num amount, [String currency = '₦']) =>
    currency + NumberFormat('#,##0.##', 'en_NG').format(amount);

class ProductCard extends StatefulWidget {
  const ProductCard({super.key, required this.product});
  final StoreProduct product;
  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  bool _busy = false, _wishlisted = false;
  final _api = ApiClient();

  Future<void> _toggleWishlist() async {
    if (await SessionStore.instance.accessToken == null) {
      if (!mounted) return;
      await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const LoginScreen()));
      if (await SessionStore.instance.accessToken == null) return;
    }
    try {
      if (_wishlisted) {
        await _api.delete('/api/wishlist/' + Uri.encodeComponent(widget.product.id), auth: true);
      } else {
        await _api.post('/api/wishlist', auth: true, body: {'productId': widget.product.id});
      }
      if (mounted) setState(() => _wishlisted = !_wishlisted);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error is ApiException ? error.message : 'Could not update your wishlist.')));
    }
  }

  Future<void> _addToCart({required bool openCart}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final response = await _api.get('/api/products/' + Uri.encodeComponent(widget.product.slug));
      final raw = response['product'] is Map ? Map<String,dynamic>.from(response['product']) : response;
      final product = StoreProduct.fromJson(raw);
      if (raw['status'] != 'ACTIVE' || product.stock <= 0 || product.comingSoon || product.sellingMethod != 'CHECKOUT') {
        throw ApiException('This product is not currently available for checkout.');
      }
      await CartStore.instance.add(product);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to cart')));
      if (openCart) {
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CartScreen(onShop: () => Navigator.of(context).pop())));
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error is ApiException ? error.message : 'Could not add this product to your cart.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openSellerAction() async {
    final product = widget.product;
    if (product.sellingMethod == 'WHATSAPP') {
      final digits = (product.whatsappNumber ?? '').replaceAll(RegExp(r'\D'), '');
      if (digits.isEmpty) return;
      final phone = digits.startsWith('0') ? '234' + digits.substring(1) : digits;
      final message = Uri.encodeComponent('Hi, I\'m interested in "' + product.name + '" on TTFL Store.');
      await launchUrl(Uri.parse('https://wa.me/' + phone + '?text=' + message), mode: LaunchMode.externalApplication);
    } else if (product.externalUrl != null && product.externalUrl!.isNotEmpty) {
      final uri = Uri.tryParse(product.externalUrl!);
      if (uri != null && ['https', 'http'].contains(uri.scheme)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final discount = product.previousPrice != null && product.previousPrice! > product.price
        ? ((1 - product.price / product.previousPrice!) * 100).round() : 0;
    final isCheckout = product.sellingMethod == 'CHECKOUT' && !product.comingSoon;
    final hasSellerAction = product.sellingMethod == 'WHATSAPP'
        ? (product.whatsappNumber?.isNotEmpty ?? false)
        : product.sellingMethod == 'EXTERNAL_LINK'
            ? (product.externalUrl?.isNotEmpty ?? false) : false;

    return SizedBox(
      width: 164,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProductScreen(slug: product.slug))),
            child: AspectRatio(
              aspectRatio: 1,
              child: Stack(children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: product.imageUrl == null
                        ? Container(color: StoreColors.cloud100, child: const Center(child: Icon(LucideIcons.image, color: StoreColors.graphite400)))
                        : CachedNetworkImage(
                            imageUrl: product.imageUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(color: StoreColors.cloud100),
                            errorWidget: (_, __, ___) => Container(color: StoreColors.cloud100, child: const Center(child: Icon(LucideIcons.imageOff, color: StoreColors.graphite400))),
                          ),
                  ),
                ),
                if (discount > 0) Positioned(left: 7, bottom: 7, child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4), color: const Color(0xFFE5484D), child: Text('-' + discount.toString() + '%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11)))),
                if (product.comingSoon) Positioned(left: 7, bottom: 7, child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4), color: StoreColors.ink, child: const Text('COMING SOON', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 9)))),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProductScreen(slug: product.slug))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(formatMoney(product.price, product.currency), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: StoreColors.ink)),
              if (product.previousPrice != null && product.previousPrice! > product.price)
                Text(formatMoney(product.previousPrice!, product.currency), style: const TextStyle(fontSize: 11, color: StoreColors.graphite400, decoration: TextDecoration.lineThrough)),
              const SizedBox(height: 3),
              Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, height: 1.25, fontWeight: FontWeight.w600, color: StoreColors.graphite900)),
              if ((product.rating ?? 0) > 0 || product.reviewCount > 0) ...[
                const SizedBox(height: 5),
                Row(children: [const Icon(LucideIcons.star, size: 13, color: Color(0xFFB8860B)), const SizedBox(width: 4), Text((product.rating ?? 0).toStringAsFixed(1) + ' (' + product.reviewCount.toString() + ')', style: const TextStyle(fontSize: 11, color: StoreColors.graphite600))]),
              ],
              if (product.vendorName != null) ...[
                const SizedBox(height: 5),
                Row(children: [if (product.vendorVerified) const Icon(LucideIcons.badgeCheck, size: 13, color: StoreColors.green), const SizedBox(width: 3), Expanded(child: Text(product.vendorName!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: StoreColors.graphite600)))]),
              ],
            ]),
          ),
          if (isCheckout) ...[
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, height: 34, child: OutlinedButton(
              onPressed: _busy ? null : () => _addToCart(openCart: false),
              style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, side: const BorderSide(color: StoreColors.graphite400)),
              child: _busy ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)) : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(LucideIcons.shoppingCart, size: 13), SizedBox(width: 5), Text('Add to cart', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800))]),
            )),
            const SizedBox(height: 5),
            SizedBox(width: double.infinity, height: 34, child: FilledButton(
              onPressed: _busy ? null : () => _addToCart(openCart: true),
              style: FilledButton.styleFrom(padding: EdgeInsets.zero, backgroundColor: StoreColors.ink),
              child: const Text('Buy now', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
            )),
          ] else if (hasSellerAction) ...[
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, height: 36, child: FilledButton(
              onPressed: _openSellerAction,
              style: FilledButton.styleFrom(padding: EdgeInsets.zero, backgroundColor: product.sellingMethod == 'WHATSAPP' ? const Color(0xFF25D366) : StoreColors.ink),
              child: Text(product.sellingMethod == 'WHATSAPP' ? 'Contact seller on WhatsApp' : 'Buy from seller', textAlign: TextAlign.center, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800)),
            )),
          ],
        ],
      ),
    );
  }
}
