import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:intl/intl.dart';
import '../core/api_client.dart';
import '../core/session_store.dart';
import '../core/theme.dart';

class ReviewsSection extends StatefulWidget {
  const ReviewsSection({super.key, required this.productId, required this.avgRating, required this.reviewCount});
  final String productId;
  final double? avgRating;
  final int reviewCount;
  @override
  State<ReviewsSection> createState() => _ReviewsSectionState();
}
class _ReviewsSectionState extends State<ReviewsSection> {
  List<Map<String,dynamic>>? _reviews;
  String? _eligibleOrderItemId, _error, _currentUserId;
  bool _alreadyReviewed = false, _showForm = false;
  @override
  void initState() { super.initState(); unawaited(_loadReviews()); unawaited(_loadEligibility()); }
  Future<void> _loadReviews() async {
    try {
      final response = await ApiClient().get('/api/reviews/product/' + Uri.encodeComponent(widget.productId));
      final raw = response['items'] is List ? response['items'] as List : const [];
      if (mounted) setState(() => _reviews = raw.whereType<Map>().map((e) => Map<String,dynamic>.from(e)).toList());
    } catch (error) {
      if (mounted) setState(() { _reviews = []; _error = error is ApiException ? error.message : 'Could not load reviews.'; });
    }
  }
  Future<void> _loadEligibility() async {
    if (await SessionStore.instance.accessToken == null) { return; }
    try {
      final me = await ApiClient().get('/api/auth/me', auth: true);
      final user = me['user'] is Map ? Map<String,dynamic>.from(me['user']) : me;
      _currentUserId = user['id']?.toString();
      final response = await ApiClient().get('/api/orders/me', auth: true);
      final orders = response['orders'] is List ? response['orders'] as List : const [];
      for (final rawOrder in orders.whereType<Map>()) {
        final order = Map<String,dynamic>.from(rawOrder);
        if (order['paymentStatus'] != 'PAID') continue;
        final vendorOrders = order['vendorOrders'] is List ? order['vendorOrders'] as List : const [];
        for (final rawVendorOrder in vendorOrders.whereType<Map>()) {
          final vendorOrder = Map<String,dynamic>.from(rawVendorOrder);
          final items = vendorOrder['items'] is List ? vendorOrder['items'] as List : const [];
          for (final rawItem in items.whereType<Map>()) {
            final item = Map<String,dynamic>.from(rawItem);
            if (item['productId']?.toString() == widget.productId) {
              if (mounted) setState(() => _eligibleOrderItemId = item['id']?.toString());
              return;
            }
          }
        }
      }
    } catch (_) {}
  }
  void _checkAlreadyReviewed() {
    final reviews = _reviews;
    if (reviews == null) return;
    _alreadyReviewed = reviews.any((review) {
      final customer = review['customer'] is Map ? Map<String,dynamic>.from(review['customer']) : <String,dynamic>{};
      return _currentUserId != null && customer['id']?.toString() == _currentUserId;
    });
  }
  @override
  Widget build(BuildContext context) {
    _checkAlreadyReviewed();
    return Container(
      margin: const EdgeInsets.only(top: 30),
      padding: const EdgeInsets.only(top: 22),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: StoreColors.line))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Reviews', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            if (widget.reviewCount > 0) Row(children: [
              const Icon(Icons.star, size: 16, color: Color(0xFFB8860B)),
              const SizedBox(width: 5),
              Text((widget.avgRating ?? 0).toStringAsFixed(1), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              const SizedBox(width: 5),
              Text('(' + widget.reviewCount.toString() + (widget.reviewCount == 1 ? ' review)' : ' reviews)'), style: const TextStyle(fontSize: 11, color: StoreColors.graphite600)),
            ]) else const Text('No reviews yet', style: TextStyle(fontSize: 12, color: StoreColors.graphite600)),
          ])),
          if (_eligibleOrderItemId != null && !_alreadyReviewed) OutlinedButton(
            onPressed: () => setState(() => _showForm = !_showForm),
            child: Text(_showForm ? 'Cancel' : 'Write a review'),
          ),
        ]),
        if (_showForm && _eligibleOrderItemId != null) _ReviewForm(
          productId: widget.productId,
          orderItemId: _eligibleOrderItemId!,
          onSubmitted: (review) {
            setState(() {
              _reviews = [review, ...(_reviews ?? [])];
              _alreadyReviewed = true;
              _showForm = false;
            });
          },
        ),
        const SizedBox(height: 16),
        if (_reviews == null) const Text('Loading reviews…', style: TextStyle(fontSize: 12, color: StoreColors.graphite600))
        else if (_reviews!.isEmpty) Text(_error ?? 'Be the first to review this product.', style: const TextStyle(fontSize: 12, color: StoreColors.graphite600))
        else ..._reviews!.map(_reviewTile),
      ]),
    );
  }
  Widget _reviewTile(Map<String,dynamic> review) {
    final customer = review['customer'] is Map ? Map<String,dynamic>.from(review['customer']) : <String,dynamic>{};
    final first = (customer['firstName'] ?? 'Customer').toString();
    final last = (customer['lastName'] ?? '').toString();
    final date = review['createdAt'] is String ? DateTime.tryParse(review['createdAt'] as String)?.toLocal() : null;
    final rating = (review['rating'] as num?)?.toInt() ?? 0;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: StoreColors.cloud100))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Row(children: List.generate(5, (index) => Icon(Icons.star, size: 14, color: index < rating ? const Color(0xFFB8860B) : StoreColors.graphite400))),
          const SizedBox(width: 8),
          Text(first + (last.isEmpty ? '' : ' ' + last.substring(0, 1) + '.'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
          const Spacer(),
          if (date != null) Text(DateFormat('d MMM yyyy', 'en_NG').format(date), style: const TextStyle(fontSize: 10, color: StoreColors.graphite400)),
        ]),
        if ((review['comment'] ?? '').toString().isNotEmpty) Padding(padding: const EdgeInsets.only(top: 7), child: Text(review['comment'].toString(), style: const TextStyle(fontSize: 12, height: 1.5, color: StoreColors.graphite700))),
      ]),
    );
  }
}

class _ReviewForm extends StatefulWidget {
  const _ReviewForm({required this.productId, required this.orderItemId, required this.onSubmitted});
  final String productId, orderItemId;
  final ValueChanged<Map<String,dynamic>> onSubmitted;
  @override
  State<_ReviewForm> createState() => _ReviewFormState();
}
class _ReviewFormState extends State<_ReviewForm> {
  final _comment = TextEditingController();
  int _rating = 5;
  bool _busy = false;
  String? _error;
  @override
  void dispose() { _comment.dispose(); super.dispose(); }
  Future<void> _submit() async {
    setState(() { _busy = true; _error = null; });
    try {
      final response = await ApiClient().post('/api/reviews', auth: true, body: {
        'productId': widget.productId,
        'orderItemId': widget.orderItemId,
        'rating': _rating,
        if (_comment.text.trim().isNotEmpty) 'comment': _comment.text.trim(),
      });
      final raw = response['review'] is Map ? Map<String,dynamic>.from(response['review']) : response;
      final userResponse = await ApiClient().get('/api/auth/me', auth: true);
      final user = userResponse['user'] is Map ? Map<String,dynamic>.from(userResponse['user']) : <String,dynamic>{};
      raw['customer'] = {'id': user['id'], 'firstName': user['firstName'], 'lastName': user['lastName']};
      if (mounted) widget.onSubmitted(raw);
    } catch (error) {
      if (mounted) setState(() => _error = error is ApiException ? error.message : 'Could not submit your review.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 14),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: StoreColors.white, borderRadius: BorderRadius.circular(9), border: Border.all(color: StoreColors.line)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: List.generate(5, (index) => IconButton(
        visualDensity: VisualDensity.compact,
        onPressed: () => setState(() => _rating = index + 1),
        icon: Icon(Icons.star, color: index < _rating ? const Color(0xFFB8860B) : StoreColors.graphite400),
      ))),
      TextField(controller: _comment, maxLines: 3, decoration: const InputDecoration(hintText: 'Share your experience with this product (optional)')),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(fontSize: 11, color: StoreColors.red))),
      const SizedBox(height: 10),
      SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : _submit, child: _busy ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Submit review'))),
    ]),
  );
}
