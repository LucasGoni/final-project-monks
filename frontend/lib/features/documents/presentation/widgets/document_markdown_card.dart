import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

/// Unifica el render Markdown usado en visualizaciÃ³n y preview.
class DocumentMarkdownCard extends StatelessWidget {
  const DocumentMarkdownCard({
    required this.markdown,
    super.key,
    this.scrollable = false,
    this.emptyMessage = 'Todavia no hay contenido para mostrar.',
  });

  final String markdown;
  final bool scrollable;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final trimmedMarkdown = markdown.trim();
    final child = trimmedMarkdown.isEmpty
        ? Center(child: Text(emptyMessage))
        : MarkdownBody(
            data: trimmedMarkdown,
            selectable: true,
          );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      padding: const EdgeInsets.all(20),
      child: scrollable ? SingleChildScrollView(child: child) : child,
    );
  }
}
