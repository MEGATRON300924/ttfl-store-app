import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';

class MarkdownDescription extends StatelessWidget {
  const MarkdownDescription({super.key, required this.value});
  final String value;
  @override
  Widget build(BuildContext context) => MarkdownBody(
    data: value,
    selectable: true,
    styleSheet: MarkdownStyleSheet(
      p: const TextStyle(fontSize: 13.5, height: 1.55, color: StoreColors.graphite700),
      h1: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: StoreColors.ink),
      h2: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: StoreColors.ink),
      h3: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: StoreColors.ink),
      strong: const TextStyle(fontWeight: FontWeight.w800, color: StoreColors.ink),
      em: const TextStyle(fontStyle: FontStyle.italic),
      code: const TextStyle(fontFamily: 'monospace', fontSize: 12, backgroundColor: StoreColors.cloud100),
      blockquote: const TextStyle(fontSize: 13, color: StoreColors.graphite600, fontStyle: FontStyle.italic),
      blockquoteDecoration: const BoxDecoration(border: Border(left: BorderSide(color: StoreColors.danfo, width: 3))),
      listBullet: const TextStyle(fontSize: 13, color: StoreColors.graphite700),
      horizontalRuleDecoration: const BoxDecoration(border: Border(top: BorderSide(color: StoreColors.line))),
      tableHead: const TextStyle(fontWeight: FontWeight.w800, color: StoreColors.ink),
      tableBody: const TextStyle(fontSize: 12, color: StoreColors.graphite700),
    ),
    onTapLink: (text, href, title) async {
      if (href == null) return;
      final uri = Uri.tryParse(href);
      if (uri != null && ['http', 'https', 'mailto'].contains(uri.scheme)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    },
  );
}
