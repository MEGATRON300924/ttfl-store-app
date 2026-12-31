import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../widgets/product_card.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, this.initialCategory = ''});
  final String initialCategory;
  @override
  State<ShopScreen> createState() => _ShopScreenState();
}
class _ShopScreenState extends State<ShopScreen> {
  final _api = ApiClient();
  final _search = TextEditingController();
  Timer? _debounce;
  List<StoreProduct> _products = [];
  List<StoreCategory> _categories = [];
  String _sort = 'relevance', _category = '';
  bool _loading = true;
  String? _error;
  int _page = 1, _totalPages = 1, _total = 0;

  @override
  void initState() { super.initState(); _category = widget.initialCategory; unawaited(_loadCategories()); unawaited(_load()); }
  @override
  void dispose() { _debounce?.cancel(); _search.dispose(); super.dispose(); }

  Future<void> _loadCategories() async {
    try {
      final response = await _api.get('/api/categories');
      final raw = response['categories'] is List ? response['categories'] as List : response['items'] is List ? response['items'] as List : [];
      if (mounted) setState(() => _categories = raw.whereType<Map>().map((e) => StoreCategory.fromJson(Map<String,dynamic>.from(e))).toList());
    } catch (_) {}
  }

  Future<void> _load({int page = 1}) async {
    setState(() { _loading = true; _error = null; });
    final params = <String, String>{'sort': _sort, 'page': page.toString(), 'limit': '24'};
    if (_search.text.trim().isNotEmpty) params['q'] = _search.text.trim();
    if (_category.isNotEmpty) params['category'] = _category;
    try {
      final uri = Uri(path: '/api/products', queryParameters: params);
      final response = await _api.get(uri.toString());
      final raw = response['items'] is List ? response['items'] as List : response['products'] is List ? response['products'] as List : [];
      final pagination = response['pagination'] is Map ? Map<String,dynamic>.from(response['pagination']) : <String,dynamic>{};
      if (!mounted) return;
      setState(() {
        _products = raw.whereType<Map>().map((e) => StoreProduct.fromJson(Map<String,dynamic>.from(e))).toList();
        _page = (pagination['page'] as num?)?.toInt() ?? page;
        _totalPages = (pagination['totalPages'] as num?)?.toInt() ?? 1;
        _total = (pagination['total'] as num?)?.toInt() ?? _products.length;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() { _products = []; _loading = false; _error = error is ApiException ? error.message : 'Could not load products.'; });
    }
  }

  void _searchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () => _load());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Shop', style: TextStyle(fontWeight: FontWeight.w900)), actions: [
      IconButton(onPressed: () => _search.clear(), icon: const Icon(LucideIcons.x)),
    ]),
    body: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 10), child: TextField(
        controller: _search, onChanged: _searchChanged, onSubmitted: (_) => _load(),
        decoration: const InputDecoration(prefixIcon: Icon(LucideIcons.search, size: 19), hintText: 'Search products, stores and more'),
      )),
      if (_categories.isNotEmpty) SizedBox(height: 42, child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 14), scrollDirection: Axis.horizontal,
        children: [
          _categoryChip('All', ''),
          ..._categories.map((c) => _categoryChip(c.name, c.slug)),
        ],
      )),
      Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 8), child: Row(children: [
        Expanded(child: Text('$_total products', style: const TextStyle(fontSize: 12, color: StoreColors.graphite600))),
        DropdownButtonHideUnderline(child: DropdownButton<String>(
          value: _sort, isDense: true, items: const [
            DropdownMenuItem(value: 'relevance', child: Text('Relevance')),
            DropdownMenuItem(value: 'newest', child: Text('Newest')),
            DropdownMenuItem(value: 'price_asc', child: Text('Price: low to high')),
            DropdownMenuItem(value: 'price_desc', child: Text('Price: high to low')),
          ], onChanged: (value) { if (value != null) setState(() { _sort = value; }); _load(); },
        )),
      ])),
      Expanded(child: _loading
        ? const Center(child: CircularProgressIndicator(color: StoreColors.ink))
        : _error != null ? _message(_error!, retry: _load)
        : _products.isEmpty ? _message('No products found.')
        : RefreshIndicator(onRefresh: _load, child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 18),
            itemCount: _products.length + (_page < _totalPages ? 1 : 0),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 14, childAspectRatio: .46),
            itemBuilder: (_, index) {
              if (index >= _products.length) return Center(child: OutlinedButton(onPressed: () => _load(page: _page + 1), child: const Text('Load more')));
              return ProductCard(product: _products[index]);
            },
          )),
      ),
    ]),
  );

  Widget _categoryChip(String label, String slug) => Padding(
    padding: const EdgeInsets.only(right: 7),
    child: ChoiceChip(label: Text(label), selected: _category == slug, onSelected: (_) { setState(() => _category = slug); _load(); },
      selectedColor: StoreColors.danfo, backgroundColor: StoreColors.white, side: const BorderSide(color: StoreColors.line)),
  );

  Widget _message(String message, {VoidCallback? retry}) => Center(child: Padding(
    padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(LucideIcons.packageSearch, size: 34, color: StoreColors.graphite400),
      const SizedBox(height: 10), Text(message, textAlign: TextAlign.center, style: const TextStyle(color: StoreColors.graphite600)),
      if (retry != null) TextButton(onPressed: retry, child: const Text('Try again')),
    ]),
  ));
}
