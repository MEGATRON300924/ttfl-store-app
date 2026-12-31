import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../core/session_store.dart';

class WishlistStore extends ChangeNotifier {
  WishlistStore._();
  static final WishlistStore instance = WishlistStore._();
  final Set<String> _ids = {};
  bool _loaded = false;
  bool get loaded => _loaded;
  bool contains(String productId) => _ids.contains(productId);

  Future<void> load() async {
    final token = await SessionStore.instance.accessToken;
    if (token == null) {
      _ids.clear();
      _loaded = true;
      notifyListeners();
      return;
    }
    try {
      final response = await ApiClient().get('/api/wishlist', auth: true);
      final raw = response['items'] is List ? response['items'] as List : const [];
      _ids
        ..clear()
        ..addAll(raw.whereType<Map>().map((item) {
          final product = item['product'];
          return item['productId']?.toString() ?? (product is Map ? product['id']?.toString() ?? '' : '');
        }).where((id) => id.isNotEmpty));
      _loaded = true;
      notifyListeners();
    } catch (_) {
      _loaded = true;
      notifyListeners();
    }
  }

  Future<bool> toggle(String productId) async {
    final removing = _ids.contains(productId);
    if (removing) {
      await ApiClient().delete('/api/wishlist/' + Uri.encodeComponent(productId), auth: true);
      _ids.remove(productId);
    } else {
      await ApiClient().post('/api/wishlist', auth: true, body: {'productId': productId});
      _ids.add(productId);
    }
    notifyListeners();
    return !removing;
  }

  void clear() {
    _ids.clear();
    _loaded = true;
    notifyListeners();
  }
}
