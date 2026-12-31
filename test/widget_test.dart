import 'package:flutter_test/flutter_test.dart';
import 'package:ttfl_store/models/product.dart';
void main() {
  test('TTFL Store product model parses API-shaped data', () {
    final product = StoreProduct.fromJson({
      'id': 'product-id', 'slug': 'test-product', 'name': 'Test product',
      'price': '15000', 'currency': '₦', 'stock': 3, 'sellingMethod': 'CHECKOUT',
      'images': [{'url': 'https://images.example.test/product.jpg', 'position': 0}],
      'vendor': {'storeName': 'Test vendor', 'storeSlug': 'test-vendor', 'verified': true},
    });
    expect(product.id, 'product-id');
    expect(product.price, 15000);
    expect(product.imageUrl, 'https://images.example.test/product.jpg');
    expect(product.vendorVerified, isTrue);
  });
}
