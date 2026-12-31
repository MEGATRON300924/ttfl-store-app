import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api_client.dart';
import '../core/theme.dart';

class ProductAlerts extends StatefulWidget {
  const ProductAlerts({super.key, required this.productId, required this.productName, required this.currentPrice, required this.outOfStock});
  final String productId, productName;
  final double currentPrice;
  final bool outOfStock;
  @override
  State<ProductAlerts> createState() => _ProductAlertsState();
}
class _ProductAlertsState extends State<ProductAlerts> {
  final _email = TextEditingController();
  final _whatsapp = TextEditingController();
  final _targetPrice = TextEditingController();
  String _type = 'BACK_IN_STOCK';
  bool _open = false, _saving = false;
  String? _message, _error;
  @override
  void initState() { super.initState(); _type = widget.outOfStock ? 'BACK_IN_STOCK' : 'PRICE_DROP'; }
  @override
  void dispose() { _email.dispose(); _whatsapp.dispose(); _targetPrice.dispose(); super.dispose(); }
  Future<void> _submit() async {
    if (_email.text.trim().isEmpty && _whatsapp.text.trim().isEmpty) {
      setState(() => _error = 'Add an email address or WhatsApp number so we can notify you.');
      return;
    }
    final target = double.tryParse(_targetPrice.text.trim());
    if (_type == 'PRICE_DROP' && (target == null || target <= 0)) {
      setState(() => _error = 'Enter a valid target price.');
      return;
    }
    setState(() { _saving = true; _error = null; _message = null; });
    try {
      final response = await ApiClient().post(
        '/api/products/alerts/' + Uri.encodeComponent(widget.productId),
        body: {
          'type': _type,
          if (_email.text.trim().isNotEmpty) 'email': _email.text.trim(),
          if (_whatsapp.text.trim().isNotEmpty) 'whatsapp': _whatsapp.text.trim(),
          if (_type == 'PRICE_DROP') 'targetPrice': target,
        },
      );
      if (!mounted) return;
      setState(() { _open = false; _message = response['message']?.toString() ?? 'Alert created. We will notify you when it happens.'; });
    } catch (error) {
      if (mounted) setState(() => _error = error is ApiException ? error.message : 'Could not create this alert.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 16),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: StoreColors.cloud100, borderRadius: BorderRadius.circular(9), border: Border.all(color: StoreColors.line)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(widget.outOfStock ? LucideIcons.bell : LucideIcons.tag, color: StoreColors.ink, size: 20),
        const SizedBox(width: 9),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Get a product alert', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
          Text(widget.outOfStock ? widget.productName + ' is currently out of stock.' : 'Set a target price for ' + widget.productName + '. Current price: ' + widget.currentPrice.toStringAsFixed(0) + '.', style: const TextStyle(fontSize: 11, height: 1.4, color: StoreColors.graphite600)),
        ])),
      ]),
      if (!_open) SizedBox(width: double.infinity, child: Padding(padding: const EdgeInsets.only(top: 12), child: FilledButton.icon(
        onPressed: () => setState(() { _open = true; _error = null; }),
        icon: const Icon(LucideIcons.bell, size: 16),
        label: const Text('Create alert'),
      )))
      else ...[
        if (widget.outOfStock) Padding(padding: const EdgeInsets.only(top: 12), child: Wrap(spacing: 7, children: [
          ChoiceChip(label: const Text('Back in stock'), selected: _type == 'BACK_IN_STOCK', onSelected: (_) => setState(() => _type = 'BACK_IN_STOCK'), selectedColor: StoreColors.danfo),
          ChoiceChip(label: const Text('Price drop'), selected: _type == 'PRICE_DROP', onSelected: (_) => setState(() => _type = 'PRICE_DROP'), selectedColor: StoreColors.danfo),
        ])),
        if (_type == 'PRICE_DROP') _field('Target price (₦)', _targetPrice, 'Enter target price', keyboard: TextInputType.number),
        _field('Email', _email, 'your@email.com', keyboard: TextInputType.emailAddress),
        _field('WhatsApp', _whatsapp, 'WhatsApp number', keyboard: TextInputType.phone),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(fontSize: 11, color: StoreColors.red))),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: () => setState(() { _open = false; _error = null; }), child: const Text('Cancel'))),
          const SizedBox(width: 8),
          Expanded(child: FilledButton(onPressed: _saving ? null : _submit, child: _saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Save alert'))),
        ]),
      ],
      if (_message != null) Padding(padding: const EdgeInsets.only(top: 9), child: Text(_message!, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: StoreColors.green))),
    ]),
  );
  Widget _field(String label, TextEditingController controller, String hint, {TextInputType keyboard = TextInputType.text}) => Padding(
    padding: const EdgeInsets.only(top: 11),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      TextField(controller: controller, keyboardType: keyboard, decoration: InputDecoration(hintText: hint, isDense: true)),
    ]),
  );
}
