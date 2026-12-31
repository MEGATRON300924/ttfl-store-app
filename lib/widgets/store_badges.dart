import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/theme.dart';

class StoreBadges extends StatelessWidget {
  const StoreBadges({super.key, required this.badges});
  final List<String> badges;
  @override
  Widget build(BuildContext context) {
    final known = badges.where((badge) => _badgeInfo.containsKey(badge)).toList();
    if (known.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: 6, runSpacing: 6, children: known.map((badge) {
      final info = _badgeInfo[badge]!;
      return ActionChip(
        avatar: Icon(info.$1, size: 14, color: info.$3),
        label: Text(info.$2, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
        backgroundColor: StoreColors.cloud100,
        side: const BorderSide(color: StoreColors.line),
        onPressed: () => showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            icon: Icon(info.$1, color: info.$3),
            title: Text(info.$2),
            content: Text(info.$4),
            actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Got it'))],
          ),
        ),
      );
    }).toList());
  }
}
const _badgeInfo = <String, (IconData, String, Color, String)>{
  'REGISTERED': (LucideIcons.store, 'Registered Store', StoreColors.graphite700, 'This store has completed TTFL Store registration and default platform checks. Its legal identity has not yet been approved by TTFL or The Tron Forge Limited.'),
  'VERIFIED': (LucideIcons.badgeCheck, 'Verified Store', StoreColors.green, 'This store’s legal information and supporting documents have been reviewed and approved by TTFL Store / The Tron Forge Limited.'),
  'BUSINESS': (LucideIcons.building2, 'Business Store', StoreColors.graphite700, 'This store has been legally approved as a business by TTFL Store / The Tron Forge Limited. The Business Store badge is awarded together with Verified Store.'),
  'ENTERPRISE': (LucideIcons.building2, 'Enterprise Store', StoreColors.ink, 'This store has an Enterprise Store badge on TTFL Store and has access to advanced storefront features.'),
  'PLATINUM': (LucideIcons.crown, 'Platinum', Color(0xFFB8860B), 'This store has a Platinum badge on TTFL Store, recognizing its premium seller status.'),
};
