import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart';
class CartLine {
  CartLine({required this.product, required this.quantity, this.variationKey, this.variationLabel});
  StoreProduct product;
  int quantity;
  final String? variationKey, variationLabel;
  ProductVariation? get selectedVariation {
    for (final variation in product.variations) {
      if (variation.key == variationKey) return variation;
    }
    return null;
  }
  double get unitPrice => selectedVariation?.price ?? product.price;
  String get key => product.id + ':' + (variationKey ?? '');
  Map<String, dynamic> toJson() => {'product': {'id': product.id, 'slug': product.slug, 'name': product.name, 'price': product.price, 'currency': product.currency, 'stock': product.stock, 'sellingMethod': product.sellingMethod, 'imageUrl': product.imageUrl}, 'quantity': quantity, 'variationKey': variationKey, 'variationLabel': variationLabel};
  factory CartLine.fromJson(Map<String, dynamic> json) => CartLine(product: StoreProduct.fromJson(Map<String,dynamic>.from(json['product'] as Map)), quantity: (json['quantity'] as num?)?.toInt() ?? 1, variationKey: json['variationKey'] as String?, variationLabel: json['variationLabel'] as String?);
}
class CartStore extends ChangeNotifier {
  CartStore._();
  static final CartStore instance = CartStore._();
  static const _key = 'ttfl.flutter.cart.v1';
  final List<CartLine> _lines = [];
  List<CartLine> get lines => List.unmodifiable(_lines);
  int get itemCount => _lines.fold(0, (sum, line) => sum + line.quantity);
  double get subtotal => _lines.fold(0, (sum, line) => sum + line.unitPrice * line.quantity);
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          _lines..clear()..addAll(decoded.whereType<Map>().map((e) => CartLine.fromJson(Map<String,dynamic>.from(e))));
        }
      } catch (_) { await prefs.remove(_key); }
    }
    notifyListeners();
  }
  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(_lines.map((e) => e.toJson()).toList()));
  }
  Future<void> add(StoreProduct product, {int quantity = 1, ProductVariation? variation}) async {
    if (product.stock <= 0 || product.comingSoon || product.sellingMethod != 'CHECKOUT') return;
    final key = product.id + ':' + (variation?.key ?? '');
    CartLine? existing;
    for (final line in _lines) { if (line.key == key) { existing = line; break; } }
    if (existing != null) {
      existing.quantity = (existing.quantity + quantity).clamp(1, product.stock).toInt();
    } else {
      _lines.add(CartLine(product: product, quantity: quantity.clamp(1, product.stock).toInt(), variationKey: variation?.key, variationLabel: variation?.label));
    }
    await _persist(); notifyListeners();
  }
  Future<void> updateProduct(CartLine line, StoreProduct product) async {\n    line.product = product;\n    line.quantity = line.quantity.clamp(1, product.stock).toInt();\n    await _persist();\n    notifyListeners();\n  }\n  Future<void> setQuantity(CartLine line, int quantity) async {
    if (quantity <= 0) { _lines.removeWhere((item) => item.key == line.key); }
    else { line.quantity = quantity.clamp(1, line.product.stock).toInt(); }
    await _persist(); notifyListeners();
  }
  Future<void> remove(CartLine line) async { _lines.removeWhere((item) => item.key == line.key); await _persist(); notifyListeners(); }
  Future<void> clear() async { _lines.clear(); await _persist(); notifyListeners(); }
}
