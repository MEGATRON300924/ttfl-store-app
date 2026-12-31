import 'dart:convert';

class StoreProduct {
  const StoreProduct({
    required this.id, required this.slug, required this.name, required this.price,
    required this.currency, required this.stock, required this.sellingMethod,
    this.previousPrice, this.description = '', this.imageUrl, this.images = const [],
    this.rating, this.reviewCount = 0, this.vendorName, this.vendorSlug,
    this.vendorVerified = false, this.location, this.categoryName, this.categorySlug,
    this.comingSoon = false, this.sponsored = false, this.sellingMethodUnavailable = false, this.externalUrl, this.whatsappNumber,
    this.estimatedDeliveryDays, this.variations = const [], this.specifications = const {},
  });
  final String id, slug, name, currency, sellingMethod, description;
  final double price;
  final double? previousPrice, rating;
  final int stock, reviewCount;
  final String? imageUrl, vendorName, vendorSlug, location, categoryName, categorySlug;
  final bool vendorVerified, comingSoon, sponsored, sellingMethodUnavailable;
  final String? externalUrl, whatsappNumber;
  final int? estimatedDeliveryDays;
  final List<String> images;
  final List<ProductVariation> variations;
  final Map<String, dynamic> specifications;

  factory StoreProduct.fromJson(Map<String, dynamic> json) {
    final vendor = json['vendor'] is Map
        ? Map<String, dynamic>.from(json['vendor']) : <String, dynamic>{};
    final category = json['category'] is Map
        ? Map<String, dynamic>.from(json['category']) : <String, dynamic>{};
    final rawImages = json['images'] is List ? json['images'] as List : const [];
    final sorted = rawImages.whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e)).toList()
      ..sort((a, b) => _num(a['position']).compareTo(_num(b['position'])));
    final imageUrls = sorted.map((e) => e['url']).whereType<String>()
        .where((e) => e.isNotEmpty).toList();
    final specs = json['specifications'] is Map
        ? Map<String, dynamic>.from(json['specifications']) : <String, dynamic>{};
    List<dynamic> rawVariations = json['variations'] is List
        ? json['variations'] as List : const [];
    if (rawVariations.isEmpty && specs['_variations'] is String) {
      try {
        final decoded = jsonDecode(specs['_variations'] as String);
        if (decoded is List) rawVariations = decoded;
      } catch (_) {}
    }
    return StoreProduct(
      id: _str(json['id']), slug: _str(json['slug']), name: _str(json['name']),
      price: _num(json['price']),
      previousPrice: json['previousPrice'] == null ? null : _num(json['previousPrice']),
      currency: _str(json['currency'], '₦'), stock: _num(json['stock']).toInt(),
      sellingMethod: _str(json['sellingMethod'], 'CHECKOUT'),
      description: _str(json['description']),
      imageUrl: imageUrls.isNotEmpty ? imageUrls.first : json['imageUrl'] as String?,
      images: imageUrls,
      rating: json['avgRating'] == null ? null : _num(json['avgRating']),
      reviewCount: _num(json['reviewCount']).toInt(),
      vendorName: vendor['storeName'] as String?, vendorSlug: vendor['storeSlug'] as String?,
      vendorVerified: vendor['verified'] == true,
      location: json['location'] as String? ?? vendor['location'] as String?,
      categoryName: category['name'] as String?, categorySlug: category['slug'] as String?,
      comingSoon: json['comingSoon'] == true, sponsored: json['sponsored'] == true, sellingMethodUnavailable: json['sellingMethodUnavailable'] == true,
      externalUrl: json['externalUrl'] as String?,
      whatsappNumber: json['whatsappNumber'] as String? ?? vendor['whatsappNumber'] as String?,
      estimatedDeliveryDays: json['estimatedDeliveryDays'] == null
          ? null : _num(json['estimatedDeliveryDays']).toInt(),
      variations: rawVariations.whereType<Map>()
          .map((e) => ProductVariation.fromJson(Map<String, dynamic>.from(e))).toList(),
      specifications: specs,
    );
  }
}

class ProductVariation {
  const ProductVariation({
    required this.key, required this.label, required this.price,
    required this.options, this.imageUrl,
  });
  final String key, label;
  final double price;
  final Map<String, String> options;
  final String? imageUrl;
  factory ProductVariation.fromJson(Map<String, dynamic> json) {
    final options = json['options'] is Map
        ? Map<String, dynamic>.from(json['options']) : <String, dynamic>{};
    return ProductVariation(
      key: _str(json['key']), label: _str(json['label']),
      price: _num(json['price']),
      options: options.map((k, v) => MapEntry(k, _str(v))),
      imageUrl: json['imageUrl'] as String?,
    );
  }
}

String _str(dynamic value, [String fallback = '']) =>
    value is String ? value : value?.toString() ?? fallback;
double _num(dynamic value) =>
    value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '') ?? 0;
