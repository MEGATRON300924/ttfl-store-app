import 'dart:convert';

class StoreProduct {
  const StoreProduct({
    required this.id,
    required this.slug,
    required this.name,
    required this.price,
    required this.currency,
    required this.stock,
    required this.sellingMethod,
    this.previousPrice,
    this.description = '',
    this.imageUrl,
    this.images = const [],
    this.media = const [],
    this.videoUrl,
    this.rating,
    this.reviewCount = 0,
    this.vendorName,
    this.vendorSlug,
    this.vendorVerified = false,
    this.location,
    this.categoryName,
    this.categorySlug,
    this.comingSoon = false,
    this.sponsored = false,
    this.sellingMethodUnavailable = false,
    this.externalUrl,
    this.whatsappNumber,
    this.estimatedDeliveryDays,
    this.deliveryFee,
    this.availableAt,
    this.launchedAt,
    this.condition = 'NEW',
    this.status = 'ACTIVE',
    this.tags = const [],
    this.variations = const [],
    this.specifications = const {},
  });
  final String id, slug, name, currency, sellingMethod, description;
  final double price;
  final double? previousPrice, rating, deliveryFee;
  final int stock, reviewCount;
  final String? imageUrl, videoUrl, vendorName, vendorSlug, location, categoryName, categorySlug;
  final String? externalUrl, whatsappNumber, availableAt, launchedAt;
  final String condition, status;
  final int? estimatedDeliveryDays;
  final bool vendorVerified, comingSoon, sponsored, sellingMethodUnavailable;
  final List<String> images, tags;
  final List<ProductMedia> media;
  final List<ProductVariation> variations;
  final Map<String, dynamic> specifications;

  factory StoreProduct.fromJson(Map<String, dynamic> json) {
    final vendor = json['vendor'] is Map
        ? Map<String, dynamic>.from(json['vendor'])
        : <String, dynamic>{};
    final category = json['category'] is Map
        ? Map<String, dynamic>.from(json['category'])
        : <String, dynamic>{};
    final rawImages = json['images'] is List ? json['images'] as List : const [];
    final sorted = rawImages.whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry)).toList()
      ..sort((a, b) => _number(a['position']).compareTo(_number(b['position'])));
    final allMedia = sorted.map((entry) => entry['url'])
        .whereType<String>().where((url) => url.isNotEmpty).toList();
    final imageUrls = allMedia.where((url) => !_isVideoUrl(url)).toList();
    final media = allMedia.asMap().entries.map((entry) => ProductMedia(url: entry.value, position: entry.key, isVideo: _isVideoUrl(entry.value))).toList();
    String? videoUrl = json['video'] is String ? json['video'] as String : null;
    if (videoUrl == null) {
      for (final url in allMedia) {
        if (_isVideoUrl(url)) { videoUrl = url; break; }
      }
    }
    final specs = json['specifications'] is Map
        ? Map<String, dynamic>.from(json['specifications'])
        : <String, dynamic>{};
    List<dynamic> rawVariations = json['variations'] is List
        ? json['variations'] as List
        : const [];
    if (rawVariations.isEmpty && specs['_variations'] is String) {
      try {
        final decoded = _decodeJsonList(specs['_variations'] as String);
        if (decoded != null) rawVariations = decoded;
      } catch (_) {}
    }
    final rawTags = json['tags'] is List ? json['tags'] as List : const [];
    return StoreProduct(
      id: _string(json['id']),
      slug: _string(json['slug']),
      name: _string(json['name']),
      price: _number(json['price']),
      previousPrice: json['previousPrice'] == null ? null : _number(json['previousPrice']),
      currency: _string(json['currency'], '₦'),
      stock: _number(json['stock']).toInt(),
      sellingMethod: _string(json['sellingMethod'], 'CHECKOUT'),
      description: _string(json['description']),
      imageUrl: imageUrls.isNotEmpty ? imageUrls.first : (json['imageUrl'] is String ? json['imageUrl'] as String : null),
      images: imageUrls,
      media: media,
      videoUrl: videoUrl,
      rating: json['avgRating'] == null ? null : _number(json['avgRating']),
      reviewCount: _number(json['reviewCount']).toInt(),
      vendorName: vendor['storeName'] as String?,
      vendorSlug: vendor['storeSlug'] as String?,
      vendorVerified: vendor['verified'] == true,
      location: json['location'] as String? ?? vendor['location'] as String?,
      categoryName: category['name'] as String?,
      categorySlug: category['slug'] as String?,
      comingSoon: json['comingSoon'] == true,
      sponsored: json['sponsored'] == true,
      sellingMethodUnavailable: json['sellingMethodUnavailable'] == true,
      externalUrl: json['externalUrl'] as String?,
      whatsappNumber: json['whatsappNumber'] as String? ?? vendor['whatsappNumber'] as String?,
      estimatedDeliveryDays: json['estimatedDeliveryDays'] == null ? null : _number(json['estimatedDeliveryDays']).toInt(),
      deliveryFee: json['deliveryFee'] == null ? null : _number(json['deliveryFee']),
      availableAt: json['availableAt']?.toString(),
      launchedAt: json['launchedAt']?.toString(),
      condition: _string(json['condition'], 'NEW'),
      status: _string(json['status'], 'ACTIVE'),
      tags: rawTags.whereType<String>().toList(),
      variations: rawVariations.whereType<Map>()
          .map((entry) => ProductVariation.fromJson(Map<String, dynamic>.from(entry))).toList(),
      specifications: specs,
    );
  }
}

class ProductMedia {
  const ProductMedia({required this.url, required this.position, required this.isVideo});
  final String url;
  final int position;
  final bool isVideo;
}

class ProductVariation {
  const ProductVariation({
    required this.key,
    required this.label,
    required this.price,
    required this.options,
    this.imageUrl,
  });
  final String key, label;
  final double price;
  final Map<String, String> options;
  final String? imageUrl;
  factory ProductVariation.fromJson(Map<String, dynamic> json) {
    final options = json['options'] is Map
        ? Map<String, dynamic>.from(json['options'])
        : <String, dynamic>{};
    return ProductVariation(
      key: _string(json['key']),
      label: _string(json['label']),
      price: _number(json['price']),
      options: options.map((key, value) => MapEntry(key, _string(value))),
      imageUrl: json['imageUrl'] as String?,
    );
  }
}

String _string(dynamic value, [String fallback = '']) =>
    value is String ? value : value?.toString() ?? fallback;
double _number(dynamic value) =>
    value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '') ?? 0;
bool _isVideoUrl(String value) {
  final lower = value.toLowerCase();
  return lower.contains('/video/upload/') ||
      lower.endsWith('.mp4') || lower.endsWith('.mov') ||
      lower.endsWith('.webm') || lower.endsWith('.m4v');
}
List<dynamic>? _decodeJsonList(String value) {
  final decoded = jsonDecode(value);
  return decoded is List ? decoded : null;
}
