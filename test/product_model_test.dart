import 'package:flutter_test/flutter_test.dart';
import 'package:ttfl_store/models/product.dart';

void main() {
  group('StoreProduct.fromJson', () {
    test('maps backend product fields and orders images by position', () {
      final product = StoreProduct.fromJson({
        'id': 'p-1', 'slug': 'sample-product', 'name': 'Sample product',
        'price': '12500', 'previousPrice': '15000', 'currency': '₦',
        'stock': 4, 'sellingMethod': 'CHECKOUT',
        'images': [
          {'url': 'https://cdn.example.test/second.jpg', 'position': 2},
          {'url': 'https://cdn.example.test/first.jpg', 'position': 0},
        ],
        'vendor': {'storeName': 'Sample store', 'storeSlug': 'sample-store', 'verified': true},
        'category': {'name': 'Electronics', 'slug': 'electronics'},
        'avgRating': '4.5', 'reviewCount': 3,
      });
      expect(product.id, 'p-1');
      expect(product.price, 12500);
      expect(product.previousPrice, 15000);
      expect(product.imageUrl, 'https://cdn.example.test/first.jpg');
      expect(product.vendorName, 'Sample store');
      expect(product.vendorVerified, isTrue);
      expect(product.categorySlug, 'electronics');
      expect(product.reviewCount, 3);
    });
    test('handles a product with no images or optional vendor fields', () {
      final product = StoreProduct.fromJson({
        'id': 'p-2', 'slug': 'no-image', 'name': 'No image product',
        'price': 0, 'currency': '₦', 'stock': 0, 'sellingMethod': 'CHECKOUT',
      });
      expect(product.images, isEmpty);
      expect(product.imageUrl, isNull);
      expect(product.vendorName, isNull);
    });
  });
}
