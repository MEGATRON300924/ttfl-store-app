import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/product.dart';
import '../core/theme.dart';
import '../screens/product_screen.dart';
String formatMoney(num amount, [String currency = '₦']) => currency + NumberFormat('#,##0.##', 'en_NG').format(amount);
class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product});
  final StoreProduct product;
  @override
  Widget build(BuildContext context) {
    final discount = product.previousPrice != null && product.previousPrice! > product.price ? ((1 - product.price / product.previousPrice!) * 100).round() : 0;
    return InkWell(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProductScreen(slug: product.slug))),
      borderRadius: BorderRadius.circular(9),
      child: SizedBox(width: 164, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(aspectRatio: 1, child: Stack(children: [
          Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(8), child: product.imageUrl == null
            ? Container(color: StoreColors.cloud100, child: const Center(child: Icon(LucideIcons.image, color: StoreColors.graphite400)))
            : CachedNetworkImage(imageUrl: product.imageUrl!, fit: BoxFit.cover, placeholder: (_, __) => Container(color: StoreColors.cloud100), errorWidget: (_, __, ___) => Container(color: StoreColors.cloud100, child: const Center(child: Icon(LucideIcons.imageOff, color: StoreColors.graphite400)))))),
          if (discount > 0) Positioned(left: 7, bottom: 7, child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4), color: const Color(0xFFE5484D), child: Text('-' + discount.toString() + '%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11)))),
          if (product.comingSoon) Positioned(left: 7, bottom: 7, child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4), color: StoreColors.ink, child: const Text('COMING SOON', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 9)))),
        ])),
        const SizedBox(height: 8),
        Text(formatMoney(product.price, product.currency), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: StoreColors.ink)),
        if (product.previousPrice != null && product.previousPrice! > product.price) Text(formatMoney(product.previousPrice!, product.currency), style: const TextStyle(fontSize: 11, color: StoreColors.graphite400, decoration: TextDecoration.lineThrough)),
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
      ])),
    );
  }
}
