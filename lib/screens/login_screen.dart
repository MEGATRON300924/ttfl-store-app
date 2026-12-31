import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api_client.dart';
import '../core/session_store.dart';
import '../core/theme.dart';
import '../state/wishlist_store.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}
class _LoginScreenState extends State<LoginScreen> {
  final _api = ApiClient();
  final _email = TextEditingController(), _password = TextEditingController();
  bool _busy = false, _showPassword = false;
  String? _error;
  @override
  void dispose() { _email.dispose(); _password.dispose(); super.dispose(); }
  Future<void> _submit() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) { setState(() => _error = 'Enter your email and password to continue.'); return; }
    setState(() { _busy = true; _error = null; });
    try {
      final response = await _api.post('/api/auth/mobile/login', body: {'email': _email.text.trim().toLowerCase(), 'password': _password.text});
      final access = response['accessToken'], refresh = response['refreshToken'];
      if (access is! String || refresh is! String) throw ApiException('The server did not return a valid sign-in session.');
      await SessionStore.instance.save(accessToken: access, refreshToken: refresh);
      await WishlistStore.instance.load();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error is ApiException ? error.message : 'We couldn\'t sign you in. Please try again.');
    } finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sign in')),
    body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(22), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Image.asset('assets/icon.png', width: 48, height: 48), const SizedBox(width: 11), const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('TTFL Store', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        Text('THE TRON FORGE MARKETPLACE', style: TextStyle(fontSize: 9, letterSpacing: 1.1, fontWeight: FontWeight.w800, color: StoreColors.graphite600)),
      ])]),
      const SizedBox(height: 40),
      const Text('WELCOME BACK', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.6, color: StoreColors.graphite600)),
      const SizedBox(height: 8),
      const Text('Good to have you back.', style: TextStyle(fontSize: 29, height: 1.1, fontWeight: FontWeight.w900)),
      const SizedBox(height: 9),
      const Text('Sign in to continue shopping, track orders, and manage your TTFL Store account.', style: TextStyle(fontSize: 14, height: 1.5, color: StoreColors.graphite600)),
      const SizedBox(height: 25),
      const Text('Email address', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      const SizedBox(height: 7), TextField(controller: _email, keyboardType: TextInputType.emailAddress, autocorrect: false, decoration: const InputDecoration(prefixIcon: Icon(LucideIcons.mail), hintText: 'you@example.com')),
      const SizedBox(height: 17),
      const Text('Password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      const SizedBox(height: 7), TextField(controller: _password, obscureText: !_showPassword, onSubmitted: (_) => _submit(), decoration: InputDecoration(prefixIcon: const Icon(LucideIcons.lock), hintText: 'Enter your password', suffixIcon: IconButton(onPressed: () => setState(() => _showPassword = !_showPassword), icon: Icon(_showPassword ? LucideIcons.eyeOff : LucideIcons.eye)))),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 13), child: Text(_error!, style: const TextStyle(color: StoreColors.red, fontSize: 12))),
      const SizedBox(height: 20),
      SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : _submit, child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Sign in securely'))),
      const SizedBox(height: 15),
      const Row(children: [Icon(LucideIcons.shieldCheck, size: 16, color: StoreColors.green), SizedBox(width: 8), Expanded(child: Text('Your sign-in is secured and your session is stored on this device.', style: TextStyle(fontSize: 11, color: StoreColors.graphite600)))]),
      Align(alignment: Alignment.centerRight, child: TextButton(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ForgotPasswordScreen())),
        child: const Text('Forgot password?'),
      )),
      const SizedBox(height: 10),
      SizedBox(width: double.infinity, child: OutlinedButton(
        onPressed: () async {
          final created = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const RegisterScreen()));
          if (created == true && context.mounted) Navigator.of(context).pop(true);
        },
        child: const Text('Create an account'),
      )),
      const SizedBox(height: 12),
      Center(child: TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Back to shopping'))),
    ])))),
  );
}
