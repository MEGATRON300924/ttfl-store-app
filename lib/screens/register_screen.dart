import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api_client.dart';
import '../core/session_store.dart';
import '../core/theme.dart';
import '../state/wishlist_store.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}
class _RegisterScreenState extends State<RegisterScreen> {
  final _api = ApiClient();
  final _first = TextEditingController(), _last = TextEditingController(), _email = TextEditingController(), _phone = TextEditingController(), _password = TextEditingController();
  bool _busy = false, _showPassword = false;
  String? _error;
  @override
  void dispose() { _first.dispose(); _last.dispose(); _email.dispose(); _phone.dispose(); _password.dispose(); super.dispose(); }
  String? _validate() {
    if ([_first, _last, _email, _phone, _password].any((field) => field.text.trim().isEmpty)) return 'Complete all fields.';
    if (!RegExp(r'^\S+@\S+\.\S+$').hasMatch(_email.text.trim())) return 'Enter a valid email address.';
    if (_phone.text.trim().length < 7) return 'A valid phone number is required.';
    final password = _password.text;
    if (password.length < 8 || !RegExp(r'[a-z]').hasMatch(password) || !RegExp(r'[A-Z]').hasMatch(password) || !RegExp(r'[0-9]').hasMatch(password)) return 'Password needs at least 8 characters, an uppercase letter, a lowercase letter and a number.';
    return null;
  }
  Future<void> _submit() async {
    final validation = _validate();
    if (validation != null) { setState(() => _error = validation); return; }
    setState(() { _busy = true; _error = null; });
    try {
      final response = await _api.post('/api/auth/mobile/register/customer', body: {
        'firstName': _first.text.trim(),
        'lastName': _last.text.trim(),
        'email': _email.text.trim().toLowerCase(),
        'phone': _phone.text.trim(),
        'password': _password.text,
      });
      final access = response['accessToken'], refresh = response['refreshToken'];
      if (access is! String || refresh is! String) throw ApiException('The server did not return a valid sign-up session.');
      await SessionStore.instance.save(accessToken: access, refreshToken: refresh);
      await WishlistStore.instance.load();
      if (!mounted) { return; }
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = error is ApiException ? error.message : 'Unable to create your account right now.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Create your account')),
    body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(22), child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Image.asset('assets/icon.png', width: 46, height: 46), const SizedBox(width: 11), const Text('TTFL Store', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900))]),
        const SizedBox(height: 28),
        const Text('Create your account', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
        const SizedBox(height: 5),
        const Text('Join TTFL Store and start shopping.', style: TextStyle(fontSize: 13, color: StoreColors.graphite600)),
        const SizedBox(height: 22),
        Row(children: [
          Expanded(child: _field('First name', _first, 'First name')),
          const SizedBox(width: 10),
          Expanded(child: _field('Last name', _last, 'Last name')),
        ]),
        _field('Email address', _email, 'you@example.com', keyboard: TextInputType.emailAddress),
        _field('Phone number', _phone, '080...', keyboard: TextInputType.phone),
        _field('Password', _password, 'At least 8 characters', obscure: !_showPassword, suffix: IconButton(onPressed: () => setState(() => _showPassword = !_showPassword), icon: Icon(_showPassword ? LucideIcons.eyeOff : LucideIcons.eye))),
        const SizedBox(height: 5),
        const Text('Use at least 8 characters with uppercase, lowercase and a number.', style: TextStyle(fontSize: 10, color: StoreColors.graphite600)),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(fontSize: 12, color: StoreColors.red))),
        const SizedBox(height: 17),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : _submit, child: _busy ? const SizedBox(width: 19, height: 19, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Create account'))),
        const SizedBox(height: 15),
        Center(child: TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Already have an account? Sign in'))),
      ]),
    ))),
  );
  Widget _field(String label, TextEditingController controller, String hint, {TextInputType keyboard = TextInputType.text, bool obscure = false, Widget? suffix}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      TextField(controller: controller, keyboardType: keyboard, obscureText: obscure, autocorrect: false, decoration: InputDecoration(hintText: hint, suffixIcon: suffix)),
    ]),
  );
}
