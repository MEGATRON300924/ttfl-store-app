import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/theme.dart';

class AddressBookScreen extends StatefulWidget {
  const AddressBookScreen({super.key});
  @override
  State<AddressBookScreen> createState() => _AddressBookScreenState();
}
class _AddressBookScreenState extends State<AddressBookScreen> {
  final _api = ApiClient();
  final _label = TextEditingController(text: 'Home');
  final _line1 = TextEditingController(), _line2 = TextEditingController(), _city = TextEditingController(), _state = TextEditingController(), _postcode = TextEditingController(), _country = TextEditingController(text: 'Nigeria');
  List<Map<String,dynamic>> _addresses = [];
  bool _loading = true, _saving = false, _showForm = false;
  String? _error;
  @override
  void initState() { super.initState(); unawaited(_load()); }
  @override
  void dispose() { _label.dispose(); _line1.dispose(); _line2.dispose(); _city.dispose(); _state.dispose(); _postcode.dispose(); _country.dispose(); super.dispose(); }
  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final response = await _api.get('/api/addresses', auth: true);
      final raw = response['addresses'] is List ? response['addresses'] as List : const [];
      if (mounted) setState(() { _addresses = raw.whereType<Map>().map((e) => Map<String,dynamic>.from(e)).toList(); _loading = false; });
    } catch (error) {
      if (mounted) setState(() { _loading = false; _error = error is ApiException ? error.message : 'Could not load saved addresses.'; });
    }
  }
  Future<void> _save() async {
    if (_label.text.trim().isEmpty || _line1.text.trim().length < 3 || _city.text.trim().length < 2 || _state.text.trim().length < 2) {
      setState(() => _error = 'Enter a label, street address, city and state.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      await _api.post('/api/addresses', auth: true, body: {
        'label': _label.text.trim(),
        'line1': _line1.text.trim(),
        if (_line2.text.trim().isNotEmpty) 'line2': _line2.text.trim(),
        'city': _city.text.trim(),
        'state': _state.text.trim(),
        if (_postcode.text.trim().isNotEmpty) 'digitalPostcode': _postcode.text.trim(),
        'country': _country.text.trim().isEmpty ? 'Nigeria' : _country.text.trim(),
        'isDefault': _addresses.isEmpty,
      });
      _line1.clear(); _line2.clear(); _city.clear(); _state.clear(); _postcode.clear();
      _label.text = 'Home';
      if (mounted) setState(() => _showForm = false);
      await _load();
    } catch (error) {
      if (mounted) setState(() => _error = error is ApiException ? error.message : 'Could not save this address.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
  Future<void> _setDefault(Map<String,dynamic> address) async {
    try {
      await _api.patch('/api/addresses/' + Uri.encodeComponent(address['id'].toString()), auth: true, body: {'isDefault': true});
      await _load();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error is ApiException ? error.message : 'Could not update the default address.')));
    }
  }
  Future<void> _remove(Map<String,dynamic> address) async {
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Remove address'),
      content: const Text('Delete this saved address?'),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Remove')),
      ],
    ));
    if (confirmed != true) return;
    try {
      await _api.delete('/api/addresses/' + Uri.encodeComponent(address['id'].toString()), auth: true);
      await _load();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error is ApiException ? error.message : 'Could not remove this address.')));
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Saved addresses', style: TextStyle(fontWeight: FontWeight.w900)), actions: [
      IconButton(onPressed: () => setState(() { _showForm = !_showForm; _error = null; }), icon: Icon(_showForm ? LucideIcons.x : LucideIcons.plus)),
    ]),
    body: _loading ? const Center(child: CircularProgressIndicator(color: StoreColors.ink))
      : ListView(padding: const EdgeInsets.all(16), children: [
          if (_showForm) _form(),
          if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_error!, style: const TextStyle(color: StoreColors.red, fontSize: 12))),
          if (_addresses.isEmpty && !_showForm) Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: StoreColors.white, borderRadius: BorderRadius.circular(9), border: Border.all(color: StoreColors.line)), child: const Column(children: [
            Icon(LucideIcons.mapPin, size: 31, color: StoreColors.graphite400),
            SizedBox(height: 10), Text('No saved addresses', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            SizedBox(height: 5), Text('Add an address to make checkout faster.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: StoreColors.graphite600)),
          ])),
          ..._addresses.map(_addressCard),
        ]),
  );
  Widget _form() => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: StoreColors.white, borderRadius: BorderRadius.circular(9), border: Border.all(color: StoreColors.line)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Add a new address', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
      _field('Label', _label, 'Home, Work...'),
      _field('Address', _line1, 'Street address'),
      _field('Address line 2', _line2, 'Apartment / landmark (optional)'),
      _field('Digital Postcode (recommended)', _postcode, 'Digital Postcode'),
      Align(alignment: Alignment.centerLeft, child: TextButton.icon(
        onPressed: () => launchUrl(Uri.parse('https://www.postcode.gov.ng/'), mode: LaunchMode.externalApplication),
        icon: const Icon(LucideIcons.externalLink, size: 14),
        label: const Text('Find your Digital Postcode'),
      )),
      Row(children: [Expanded(child: _field('City', _city, 'City')), const SizedBox(width: 10), Expanded(child: _field('State', _state, 'State'))]),
      _field('Country', _country, 'Country'),
      SizedBox(width: double.infinity, child: FilledButton(onPressed: _saving ? null : _save, child: _saving ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Save address'))),
    ]),
  );
  Widget _addressCard(Map<String,dynamic> address) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: StoreColors.white, borderRadius: BorderRadius.circular(9), border: Border.all(color: StoreColors.line)),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const CircleAvatar(radius: 20, backgroundColor: StoreColors.cloud100, child: Icon(LucideIcons.mapPin, size: 18, color: StoreColors.ink)),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text((address['label'] ?? 'Address').toString(), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
          if (address['isDefault'] == true) const Padding(padding: EdgeInsets.only(left: 7), child: _DefaultBadge()),
        ]),
        const SizedBox(height: 5),
        Text((address['line1'] ?? '').toString(), style: const TextStyle(fontSize: 12)),
        if ((address['line2'] ?? '').toString().isNotEmpty) Text(address['line2'].toString(), style: const TextStyle(fontSize: 11, color: StoreColors.graphite600)),
        Text([
          address['city'], address['state'], address['digitalPostcode'], address['country'] ?? 'Nigeria',
        ].where((value) => value != null && value.toString().isNotEmpty).join(', '), style: const TextStyle(fontSize: 11, color: StoreColors.graphite600)),
        if (address['isDefault'] != true) TextButton(onPressed: () => _setDefault(address), child: const Text('Make default')),
      ])),
      IconButton(onPressed: () => _remove(address), icon: const Icon(LucideIcons.trash2, size: 18, color: StoreColors.red)),
    ]),
  );
  Widget _field(String label, TextEditingController controller, String hint) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      TextField(controller: controller, decoration: InputDecoration(hintText: hint, isDense: true)),
    ]),
  );
}
class _DefaultBadge extends StatelessWidget {
  const _DefaultBadge();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(color: StoreColors.cloud100, borderRadius: BorderRadius.circular(4)),
    child: const Text('DEFAULT', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: StoreColors.graphite600)),
  );
}
