import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api_client.dart';
import '../core/theme.dart';

class ComingSoonWaitlist extends StatefulWidget {
  const ComingSoonWaitlist({super.key, required this.productId, required this.productName});
  final String productId, productName;
  @override
  State<ComingSoonWaitlist> createState() => _ComingSoonWaitlistState();
}
class _ComingSoonWaitlistState extends State<ComingSoonWaitlist> {
  final _email = TextEditingController();
  final _whatsapp = TextEditingController();
  int? _count;
  bool _open = false, _saving = false, _joined = false;
  String? _message, _error;
  @override
  void initState() { super.initState(); unawaited(_loadCount()); }
  @override
  void dispose() { _email.dispose(); _whatsapp.dispose(); super.dispose(); }
  Future<void> _loadCount() async {
    try {
      final result = await ApiClient().get('/api/products/alerts/' + Uri.encodeComponent(widget.productId) + '/waitlist');
      if (mounted) setState(() => _count = (result['count'] as num?)?.toInt());
    } catch (_) { if (mounted) setState(() => _count = null); }
  }
  Future<void> _join() async {
    if (_email.text.trim().isEmpty && _whatsapp.text.trim().isEmpty) {
      setState(() => _error = 'Add an email address or WhatsApp number so we can notify you.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      final result = await ApiClient().post(
        '/api/products/alerts/' + Uri.encodeComponent(widget.productId) + '/waitlist',
        body: {
          if (_email.text.trim().isNotEmpty) 'email': _email.text.trim(),
          if (_whatsapp.text.trim().isNotEmpty) 'whatsapp': _whatsapp.text.trim(),
        },
      );
      if (!mounted) return;
      setState(() {
        _count = (result['count'] as num?)?.toInt() ?? _count;
        _joined = true;
        _open = false;
        _message = result['alreadySubscribed'] == true ? 'You are already on the waitlist.' : 'You are on the waitlist. We will let you know when it launches.';
      });
    } catch (error) {
      if (mounted) setState(() => _error = error is ApiException ? error.message : 'Could not join the waitlist.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: StoreColors.cloud100, borderRadius: BorderRadius.circular(14), border: Border.all(color: StoreColors.line)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(width: 42, height: 42, decoration: const BoxDecoration(color: StoreColors.ink, shape: BoxShape.circle), child: const Icon(LucideIcons.bellRing, color: Colors.white, size: 19)),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Coming Soon waitlist', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: StoreColors.graphite600)),
          Text('Be first when ' + widget.productName + ' arrives', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
        ])),
      ]),
      const SizedBox(height: 8),
      const Text('Join the public launch list and we will notify you when this product becomes available.', style: TextStyle(fontSize: 12, height: 1.4, color: StoreColors.graphite600)),
      const SizedBox(height: 13),
      Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: StoreColors.white, border: Border.all(color: StoreColors.line), borderRadius: BorderRadius.circular(8)), child: Row(children: [
        const Icon(LucideIcons.users, size: 17, color: StoreColors.graphite600),
        const SizedBox(width: 8),
        Text(_count == null ? 'Waitlist count unavailable' : _count.toString() + (_count == 1 ? ' person waiting' : ' people waiting'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        const Spacer(),
        if (_joined) const Icon(LucideIcons.checkCircle2, color: StoreColors.green, size: 18),
      ])),
      if (!_open) SizedBox(width: double.infinity, child: Padding(padding: const EdgeInsets.only(top: 12), child: FilledButton.icon(
        onPressed: () => setState(() { _open = true; _error = null; }),
        icon: const Icon(LucideIcons.bellRing, size: 16),
        label: Text(_joined ? 'You are on the waitlist' : 'Join the waitlist'),
      )))
      else ...[
        _field('Email address', _email, 'your@email.com', keyboard: TextInputType.emailAddress),
        _field('WhatsApp number', _whatsapp, 'WhatsApp number', keyboard: TextInputType.phone),
        const Padding(padding: EdgeInsets.only(top: 7), child: Text('Add at least one contact method so TTFL Store can notify you.', style: TextStyle(fontSize: 10, color: StoreColors.graphite600))),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(fontSize: 11, color: StoreColors.red))),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: () => setState(() { _open = false; _error = null; }), child: const Text('Cancel'))),
          const SizedBox(width: 8),
          Expanded(child: FilledButton(onPressed: _saving ? null : _join, child: _saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Join waitlist'))),
        ]),
      ],
      if (_message != null) Padding(padding: const EdgeInsets.only(top: 9), child: Text(_message!, style: const TextStyle(fontSize: 11, color: StoreColors.green, fontWeight: FontWeight.w700))),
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
