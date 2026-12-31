import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}
class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  bool _busy = false;
  String? _error, _message;
  @override
  void dispose() { _email.dispose(); super.dispose(); }
  Future<void> _submit() async {
    if (_email.text.trim().isEmpty) { setState(() => _error = 'Enter the email connected to your TTFL account.'); return; }
    setState(() { _busy = true; _error = null; _message = null; });
    try {
      final result = await ApiClient().post('/api/auth/forgot-password', body: {'email': _email.text.trim().toLowerCase()});
      if (mounted) setState(() => _message = result['message']?.toString() ?? 'If an account exists for that address, TTFL has sent password reset instructions.');
    } catch (error) {
      if (mounted) setState(() => _error = error is ApiException ? error.message : 'Could not send reset instructions. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Reset your password')),
    body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(22), child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Reset your password', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        const Text('Enter the email connected to your TTFL account and we will send password reset instructions.', style: TextStyle(fontSize: 13, height: 1.5, color: StoreColors.graphite600)),
        const SizedBox(height: 22),
        const Text('Email address', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        TextField(controller: _email, keyboardType: TextInputType.emailAddress, autocorrect: false, decoration: const InputDecoration(hintText: 'you@example.com')),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(fontSize: 12, color: StoreColors.red))),
        if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!, style: const TextStyle(fontSize: 12, color: StoreColors.green))),
        const SizedBox(height: 17),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : _submit, child: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Send reset link'))),
      ]),
    ))),
  );
}
