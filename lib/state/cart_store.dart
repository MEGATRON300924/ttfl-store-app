import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart';

class CartLine {
  CartLine({required this.product, required this.quantity, this.variationKey, this.variationLabel});
  StoreProduct product;
  int quantity;
  final String? variationKey;
  final String? variationLabel;

  ProductVariation? get selectedVariation {
    for (final variation in product.variations) {
      if (variation.key == variationKey) return variation;
    }
    return null;
  }
  double get unitPrice => selectedVariation?.price ?? product.price;
  String get key => product.id + ':' + (variationKey ?? '');

  Map<String, dynamic> toJson() => {
    'product': {
      'id': product.id,
      'slug': product.slug,
      'name': product.name,
      'price': product.price,
      'previousPrice': product.previousPrice,
      'currency': product.currency,
      'stock': product.stock,
      'sellingMethod': product.sellingMethod,
      'description': product.description,
      'imageUrl': product.imageUrl,
      'video': product.videoUrl,
      'images': product.media.isNotEmpty ? product.media.map((item) => {'url': item.url, 'position': item.position}).toList() : product.images.asMap().entries.map((entry) => {'url': entry.value, 'position': entry.key}).toList(),
      'avgRating': product.rating,
      'reviewCount': product.reviewCount,
      'vendor': {'storeName': product.vendorName, 'storeSlug': product.vendorSlug, 'verified': product.vendorVerified, 'location': product.location},
      'category': {'name': product.categoryName, 'slug': product.categorySlug},
      'comingSoon': product.comingSoon,
      'sponsored': product.sponsored,
      'sellingMethodUnavailable': product.sellingMethodUnavailable,
      'externalUrl': product.externalUrl,
      'whatsappNumber': product.whatsappNumber,
      'estimatedDeliveryDays': product.estimatedDeliveryDays,
      'deliveryFee': product.deliveryFee,
      'availableAt': product.availableAt,
      'launchedAt': product.launchedAt,
      'condition': product.condition,
      'status': product.status,
      'tags': product.tags,
      'variations': product.variations.map((variation) => {
        'key': variation.key, 'label': variation.label, 'price': variation.price,
        'options': variation.options, 'imageUrl': variation.imageUrl,
      }).toList(),
      'specifications': product.specifications,
    },
    'quantity': quantity,
    'variationKey': variationKey,
    'variationLabel': variationLabel,
  };

  factory CartLine.fromJson(Map<String, dynamic> json) => CartLine(
    product: StoreProduct.fromJson(Map<String,dynamic>.from(json['product'] as Map)),
    quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    variationKey: json['variationKey'] as String?,
    variationLabel: json['variationLabel'] as String?,
  );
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
          _lines
            ..clear()
            ..addAll(decoded.whereType<Map>().map((e) => CartLine.fromJson(Map<String,dynamic>.from(e))));
        }
      } catch (_) {
        await prefs.remove(_key);
      }
    }
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(_lines.map((line) => line.toJson()).toList()));
  }

  Future<void> add(StoreProduct product, {int quantity = 1, ProductVariation? variation}) async {
    if (product.stock <= 0 || product.comingSoon || product.sellingMethod != 'CHECKOUT') return;
    final lineKey = product.id + ':' + (variation?.key ?? '');
    CartLine? existing;
    for (final line in _lines) {
      if (line.key == lineKey) {
        existing = line;
        break;
      }
    }
    if (existing != null) {
      existing.quantity = (existing.quantity + quantity).clamp(1, product.stock).toInt();
      existing.product = product;
    } else {
      _lines.add(CartLine(
        product: product,
        quantity: quantity.clamp(1, product.stock).toInt(),
        variationKey: variation?.key,
        variationLabel: variation?.label,
      ));
    }
    await _persist();
    notifyListeners();
  }

  Future<void> updateProduct(CartLine line, StoreProduct product) async {
    line.product = product;
    line.quantity = line.quantity.clamp(1, product.stock).toInt();
    await _persist();
    notifyListeners();
  }

  Future<void> setQuantity(CartLine line, int quantity) async {
    if (quantity <= 0) {
      _lines.removeWhere((item) => item.key == line.key);
    } else {
      line.quantity = quantity.clamp(1, line.product.stock).toInt();
    }
    await _persist();
    notifyListeners();
  }

  Future<void> remove(CartLine line) async {
    _lines.removeWhere((item) => item.key == line.key);
    await _persist();
    notifyListeners();
  }

  Future<void> clear() async {
    _lines.clear();
    await _persist();
    notifyListeners();
  }
}
