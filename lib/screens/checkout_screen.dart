import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/session_store.dart';
import '../core/theme.dart';
import '../models/product.dart';
import '../state/cart_store.dart';
import '../widgets/product_card.dart';
import 'login_screen.dart';
import 'order_detail_screen.dart';
import 'payment_status_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}
class _CheckoutScreenState extends State<CheckoutScreen> {
  final _api = ApiClient();
  final _name = TextEditingController(), _phone = TextEditingController(), _line1 = TextEditingController(), _line2 = TextEditingController(), _city = TextEditingController(), _state = TextEditingController(), _postcode = TextEditingController(), _country = TextEditingController(text: 'Nigeria');
  bool _busy = false, _addressLoaded = false;
  String? _error;
  @override
  void initState() { super.initState(); _loadAddress(); }
  @override
  void dispose() { _name.dispose(); _phone.dispose(); _line1.dispose(); _line2.dispose(); _city.dispose(); _state.dispose(); _postcode.dispose(); _country.dispose(); super.dispose(); }

  Future<void> _loadAddress() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('ttfl.flutter.deliveryAddress');
    if (raw != null) {
      final parts = raw.split('\u001f');
      if (parts.length == 8) {
        _name.text = parts[0]; _phone.text = parts[1]; _line1.text = parts[2]; _line2.text = parts[3];
        _city.text = parts[4]; _state.text = parts[5]; _postcode.text = parts[6]; _country.text = parts[7];
      }
    }
    if (mounted) setState(() => _addressLoaded = true);
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (CartStore.instance.lines.isEmpty) { setState(() => _error = 'Your cart is empty.'); return; }
    final fields = [_name, _phone, _line1, _city, _state];
    if (fields.any((field) => field.text.trim().isEmpty)) { setState(() => _error = 'Complete the required delivery details first.'); return; }
    if (await SessionStore.instance.accessToken == null) {
      if (!mounted) return;
      final signedIn = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const LoginScreen()));
      if (signedIn != true) return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      final address = {
        'name': _name.text.trim(), 'phone': _phone.text.trim(), 'line1': _line1.text.trim(),
        if (_line2.text.trim().isNotEmpty) 'line2': _line2.text.trim(),
        'city': _city.text.trim(), 'state': _state.text.trim(),
        if (_postcode.text.trim().isNotEmpty) 'digitalPostcode': _postcode.text.trim(),
        'country': _country.text.trim().isEmpty ? 'Nigeria' : _country.text.trim(),
      };
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('ttfl.flutter.deliveryAddress', [_name.text.trim(), _phone.text.trim(), _line1.text.trim(), _line2.text.trim(), _city.text.trim(), _state.text.trim(), _postcode.text.trim(), _country.text.trim().isEmpty ? 'Nigeria' : _country.text.trim()].join('\u001f'));
      final lines = CartStore.instance.lines;
      for (final line in lines) {
        final productResponse = await _api.get('/api/products/' + Uri.encodeComponent(line.product.slug));
        final rawProduct = productResponse['product'] is Map ? Map<String,dynamic>.from(productResponse['product']) : productResponse;
        final refreshedProduct = StoreProduct.fromJson(rawProduct);
        if (rawProduct['status'] != 'ACTIVE' || refreshedProduct.comingSoon || refreshedProduct.stock < line.quantity || refreshedProduct.sellingMethod != 'CHECKOUT') {
          throw ApiException(refreshedProduct.name + ' is no longer available in the quantity selected. Review your cart and try again.');
        }
        if (line.variationKey != null && !refreshedProduct.variations.any((variation) => variation.key == line.variationKey)) {
          throw ApiException('A selected option for ' + refreshedProduct.name + ' is no longer available.');
        }
        await CartStore.instance.updateProduct(line, refreshedProduct);
      }
      final response = await _api.post('/api/orders/checkout', auth: true, body: {
        'items': lines.map((line) => {'productId': line.product.id, 'quantity': line.quantity, if (line.variationKey != null) 'variantKey': line.variationKey}).toList(),
        'delivery': address,
      });
      final order = response['order'] is Map ? Map<String,dynamic>.from(response['order']) : <String,dynamic>{};
      final orderNumber = order['orderNumber']?.toString() ?? '';
      final reference = order['paymentReference']?.toString();
      final checkoutUrl = response['checkoutUrl']?.toString();
      if (checkoutUrl != null && checkoutUrl.isNotEmpty) {
        final uri = Uri.tryParse(checkoutUrl);
        if (uri == null || !['https','http'].contains(uri.scheme)) throw ApiException('The payment link returned by TTFL Store is invalid.');
        final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (!opened) throw ApiException('Could not open the Paystack payment page. Please try again.');
        if (!mounted) return;
        Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => PaymentStatusScreen(orderNumber: orderNumber, reference: reference ?? '')));
      } else {
        await CartStore.instance.clear();
        if (!mounted) return;
        Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => OrderDetailScreen(orderNumber: orderNumber)));
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error is ApiException ? error.message : 'Could not start checkout. Please try again.');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Checkout', style: TextStyle(fontWeight: FontWeight.w900))),
    body: !_addressLoaded ? const Center(child: CircularProgressIndicator(color: StoreColors.ink))
      : ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 28), children: [
          const Text('TTFL STORE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.4, color: StoreColors.graphite600)),
          const SizedBox(height: 5), const Text('Checkout', style: TextStyle(fontSize: 29, fontWeight: FontWeight.w900, letterSpacing: -.8)),
          const SizedBox(height: 5), const Text('Where should we deliver your order?', style: TextStyle(fontSize: 13, color: StoreColors.graphite600)),
          const SizedBox(height: 18),
          _field('Full name', _name, 'Your full name'),
          _field('Phone number', _phone, '080...', keyboard: TextInputType.phone),
          _field('Address', _line1, 'Street address'),
          _field('Apartment / landmark (optional)', _line2, 'Optional'),
          Row(children: [Expanded(child: _field('City', _city, 'City')), const SizedBox(width: 10), Expanded(child: _field('State', _state, 'State'))]),
          _field('Digital Postcode (recommended)', _postcode, 'e.g. FC 02 A09 DB 09'),
          Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () => launchUrl(Uri.parse('https://www.postcode.gov.ng/'), mode: LaunchMode.externalApplication), icon: const Icon(LucideIcons.externalLink, size: 14), label: const Text('Find your Digital Postcode'))),
          _field('Country', _country, 'Country'),
          if (_error != null) Container(margin: const EdgeInsets.only(top: 12), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFFFEEEE), borderRadius: BorderRadius.circular(7)), child: Text(_error!, style: const TextStyle(color: StoreColors.red, fontSize: 12))),
          const SizedBox(height: 18),
          Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: StoreColors.white, border: Border.all(color: StoreColors.line), borderRadius: BorderRadius.circular(9)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('ORDER TOTAL', style: TextStyle(fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w900, color: StoreColors.graphite600)),
            const SizedBox(height: 13),
            Row(children: [const Expanded(child: Text('Subtotal', style: TextStyle(color: StoreColors.graphite600))), Text(formatMoney(CartStore.instance.subtotal), style: const TextStyle(fontWeight: FontWeight.w700))]),
            const SizedBox(height: 9), const Text('Final delivery charges, if applicable, are handled by the TTFL checkout flow.', style: TextStyle(fontSize: 11, color: StoreColors.graphite600)),
            const Divider(height: 24),
            Row(children: [const Expanded(child: Text('Subtotal', style: TextStyle(fontWeight: FontWeight.w800))), Text(formatMoney(CartStore.instance.subtotal), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900))]),
            const SizedBox(height: 14),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : _submit, child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Continue to payment'))),
          ])),
        ]),
  );

  Widget _field(String label, TextEditingController controller, String hint, {TextInputType keyboard = TextInputType.text}) => Padding(
    padding: const EdgeInsets.only(top: 13),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      const SizedBox(height: 6), TextField(controller: controller, keyboardType: keyboard, decoration: InputDecoration(hintText: hint)),
    ]),
  );
}
