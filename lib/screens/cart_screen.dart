import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/theme.dart';
import '../state/cart_store.dart';
import '../widgets/product_card.dart';
import 'checkout_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: CartStore.instance,
    builder: (context, _) {
      final cart = CartStore.instance;
      return Scaffold(
        appBar: AppBar(title: const Text('Your cart', style: TextStyle(fontWeight: FontWeight.w900)), actions: [
          if (cart.lines.isNotEmpty) TextButton(onPressed: cart.clear, child: const Text('Clear')),
        ]),
        body: cart.lines.isEmpty ? Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(LucideIcons.shoppingBag, size: 42, color: StoreColors.graphite400),
          const SizedBox(height: 13), const Text('Your cart is empty', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6), const Text('Find something you\'ll love from a verified vendor.', textAlign: TextAlign.center, style: TextStyle(color: StoreColors.graphite600)),
          const SizedBox(height: 16), FilledButton(onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst), child: const Text('Start shopping')),
        ])))
        : ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 28), children: [
          ...cart.lines.map((line) => _cartLine(context, line)),
          const SizedBox(height: 10),
          Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: StoreColors.white, borderRadius: BorderRadius.circular(9), border: Border.all(color: StoreColors.line)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Order summary', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
            const SizedBox(height: 14),
            Row(children: [const Expanded(child: Text('Subtotal', style: TextStyle(color: StoreColors.graphite600))), Text(formatMoney(cart.subtotal), style: const TextStyle(fontWeight: FontWeight.w700))]),
            const SizedBox(height: 9),
            const Text('Delivery fees calculated at checkout.', style: TextStyle(fontSize: 11, color: StoreColors.graphite600)),
            const Divider(height: 23),
            Row(children: [const Expanded(child: Text('Estimated total', style: TextStyle(fontWeight: FontWeight.w800))), Text(formatMoney(cart.subtotal), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900))]),
            const SizedBox(height: 15),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CheckoutScreen())), child: const Text('Proceed to checkout'))),
          ])),
        ]),
      );
    },
  );

  Widget _cartLine(BuildContext context, CartLine line) => Container(
    margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(color: StoreColors.white, borderRadius: BorderRadius.circular(9), border: Border.all(color: StoreColors.line)),
    child: Column(children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(borderRadius: BorderRadius.circular(7), child: SizedBox(width: 82, height: 82, child: line.product.imageUrl == null ? Container(color: StoreColors.cloud100, child: const Icon(LucideIcons.image)) : CachedNetworkImage(imageUrl: line.product.imageUrl!, fit: BoxFit.cover))),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(line.product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, height: 1.25, fontWeight: FontWeight.w700)),
          const SizedBox(height: 5), Text(formatMoney(line.unitPrice, line.product.currency), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          if (line.variationLabel != null) Text(line.variationLabel!, style: const TextStyle(fontSize: 11, color: StoreColors.graphite600)),
          Text(line.product.stock.toString() + ' available', style: const TextStyle(fontSize: 10.5, color: StoreColors.graphite600)),
        ])),
        IconButton(onPressed: () => CartStore.instance.remove(line), icon: const Icon(LucideIcons.trash2, size: 18, color: StoreColors.graphite600)),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        Container(decoration: BoxDecoration(border: Border.all(color: StoreColors.line), borderRadius: BorderRadius.circular(7)), child: Row(children: [
          IconButton(visualDensity: VisualDensity.compact, onPressed: () => CartStore.instance.setQuantity(line, line.quantity - 1), icon: const Icon(LucideIcons.minus, size: 15)),
          Text(line.quantity.toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
          IconButton(visualDensity: VisualDensity.compact, onPressed: line.quantity < line.product.stock ? () => CartStore.instance.setQuantity(line, line.quantity + 1) : null, icon: const Icon(LucideIcons.plus, size: 15)),
        ])),
        const Spacer(),
        Text(formatMoney(line.unitPrice * line.quantity, line.product.currency), style: const TextStyle(fontWeight: FontWeight.w900)),
      ]),
    ]),
  );
}
