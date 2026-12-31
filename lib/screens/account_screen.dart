import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/api_client.dart';
import '../core/session_store.dart';
import '../core/theme.dart';
import '../state/wishlist_store.dart';
import 'login_screen.dart';
import 'address_book_screen.dart';
import 'wishlist_screen.dart';
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}
class _AccountScreenState extends State<AccountScreen> {
  final _api = ApiClient();
  Map<String,dynamic>? _user;
  bool _loading = true;
  String? _error;
  @override
  void initState() { super.initState(); unawaited(_load()); }
  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    final token = await SessionStore.instance.accessToken;
    if (token == null) { if (mounted) setState(() { _loading = false; _user = null; }); return; }
    try {
      final result = await _api.get('/api/auth/me', auth: true);
      if (!mounted) return;
      setState(() { _user = result['user'] is Map ? Map<String,dynamic>.from(result['user']) : result; _loading = false; });
    } catch (error) {
      if (!mounted) return;
      setState(() { _loading = false; _error = error is ApiException ? error.message : 'Could not load your account.'; });
    }
  }
  Future<void> _signIn() async {
    final result = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const LoginScreen()));
    if (result == true) _load();
  }
  Future<void> _signOut() async {
    try { await _api.post('/api/auth/logout', auth: true); } catch (_) {}
    await SessionStore.instance.clear();
    WishlistStore.instance.clear();
    if (mounted) setState(() => _user = null);
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Account', style: TextStyle(fontWeight: FontWeight.w900)), actions: [IconButton(onPressed: _load, icon: const Icon(LucideIcons.refreshCw))]),
    body: _loading ? const Center(child: CircularProgressIndicator(color: StoreColors.ink))
      : _user == null ? Center(child: Padding(padding: const EdgeInsets.all(26), child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(LucideIcons.userRound, size: 40, color: StoreColors.graphite400),
          const SizedBox(height: 12), const Text('Sign in to your account', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6), const Text('Sign in to manage your profile and view your orders.', textAlign: TextAlign.center, style: TextStyle(color: StoreColors.graphite600)),
          const SizedBox(height: 15), FilledButton(onPressed: _signIn, child: const Text('Sign in')),
          if (_error != null) Text(_error!, style: const TextStyle(color: StoreColors.red)),
        ])))
      : ListView(padding: const EdgeInsets.all(16), children: [
          Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: StoreColors.white, borderRadius: BorderRadius.circular(9), border: Border.all(color: StoreColors.line)), child: Row(children: [
            const CircleAvatar(radius: 27, backgroundColor: StoreColors.cloud100, child: Icon(LucideIcons.userRound, color: StoreColors.ink)),
            const SizedBox(width: 13), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text((_user!['firstName'] ?? '').toString() + ' ' + (_user!['lastName'] ?? '').toString(), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              Text((_user!['email'] ?? '').toString(), style: const TextStyle(fontSize: 12, color: StoreColors.graphite600)),
            ])),
          ])),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: StoreColors.red))),
          const SizedBox(height: 18),
          Container(decoration: BoxDecoration(color: StoreColors.white, borderRadius: BorderRadius.circular(9), border: Border.all(color: StoreColors.line)), child: Column(children: [
            ListTile(leading: const Icon(LucideIcons.mapPin), title: const Text('Saved addresses'), trailing: const Icon(LucideIcons.chevronRight), onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AddressBookScreen()))),
            const Divider(height: 1),
            ListTile(leading: const Icon(LucideIcons.heart), title: const Text('My wishlist'), trailing: const Icon(LucideIcons.chevronRight), onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const WishlistScreen()))),
          ])),
          const SizedBox(height: 18),
          OutlinedButton.icon(onPressed: _signOut, icon: const Icon(LucideIcons.logOut), label: const Text('Sign out')),
        ]),
  );
}
