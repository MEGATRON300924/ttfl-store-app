import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../state/cart_store.dart';
import 'order_detail_screen.dart';

class PaymentStatusScreen extends StatefulWidget {
  const PaymentStatusScreen({super.key, required this.orderNumber, required this.reference});
  final String orderNumber, reference;
  @override
  State<PaymentStatusScreen> createState() => _PaymentStatusScreenState();
}
class _PaymentStatusScreenState extends State<PaymentStatusScreen> with WidgetsBindingObserver {
  final _api = ApiClient();
  Timer? _timer;
  String _status = 'PENDING';
  bool _checking = true;
  bool _requestRunning = false;
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); _check(); }
  @override
  void dispose() { _timer?.cancel(); WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) { if (state == AppLifecycleState.resumed) _check(); }

  Future<void> _check() async {
    if (_requestRunning || _status == 'PAID') return;\n    if (widget.reference.isEmpty) { if (mounted) setState(() => _checking = false); return; }
    _requestRunning = true;
    _timer?.cancel();
    try {
      final response = await _api.get('/api/orders/verify/' + Uri.encodeComponent(widget.reference));
      final order = response['order'] is Map ? Map<String,dynamic>.from(response['order']) : response;
      final status = (order['paymentStatus'] ?? order['status'] ?? 'PENDING').toString().toUpperCase();
      if (!mounted) return;
      setState(() { _status = status; _checking = false; });
      if (status == 'PAID') {
        await CartStore.instance.clear();
      } else if (!['FAILED','CANCELLED','ABANDONED','REFUNDED'].contains(status)) {
        _timer = Timer(const Duration(seconds: 8), _check);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _checking = false);
      _timer = Timer(const Duration(seconds: 10), _check);
    } finally { _requestRunning = false; }
  }

  @override
  Widget build(BuildContext context) {
    final paid = _status == 'PAID';
    final failed = ['FAILED','CANCELLED','ABANDONED','REFUNDED'].contains(_status);
    final title = paid ? 'Payment confirmed' : failed ? 'Payment not completed' : 'Payment started';
    final copy = paid
      ? 'Your payment has been confirmed and your TTFL order is now moving through the normal order and tracking flow.'
      : failed
        ? 'The payment was not completed. Your cart is still available so you can try again if the order is still awaiting payment.'
        : 'Your payment page has opened. TTFL is checking for confirmation automatically, so you do not need to keep refreshing.';
    return Scaffold(
      appBar: AppBar(title: const Text('Payment')),
      body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Container(
        width: double.infinity, padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: StoreColors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: StoreColors.line)),
        child: Column(children: [
          Container(width: 62, height: 62, decoration: BoxDecoration(color: paid ? const Color(0xFFE7F6ED) : failed ? const Color(0xFFFFEEEE) : StoreColors.cloud100, shape: BoxShape.circle), child: Icon(paid ? LucideIcons.check : failed ? LucideIcons.x : LucideIcons.creditCard, size: 28, color: paid ? StoreColors.green : failed ? StoreColors.red : StoreColors.ink)),
          const SizedBox(height: 16), Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8), Text(copy, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, height: 1.5, color: StoreColors.graphite600)),
          const SizedBox(height: 14), Text('Order ' + widget.orderNumber, style: const TextStyle(fontWeight: FontWeight.w800)),
          if (!paid && !failed && _checking) const Padding(padding: EdgeInsets.only(top: 15), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)), SizedBox(width: 8), Text('Checking payment status…', style: TextStyle(fontSize: 12, color: StoreColors.graphite600))])),
          if (!paid && !failed) TextButton(onPressed: _check, child: const Text('Check payment again')),
          const SizedBox(height: 18),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => OrderDetailScreen(orderNumber: widget.orderNumber))), child: const Text('View order'))),
          TextButton(onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst), child: const Text('Back to TTFL Store')),
        ]),
      ))),
    );
  }
}
