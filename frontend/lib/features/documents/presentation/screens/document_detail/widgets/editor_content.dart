import 'package:flutter/material.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_markdown_card.dart';

class EditorContent extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;

  const EditorContent({
    required this.controller,
    required this.focusNode,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return TabBarView(
      children: [
        Column(
          children: [
            const SizedBox(height: 12),

            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).dividerColor,
                  ),
                ),
                padding: const EdgeInsets.all(20),
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  autofocus: false,
                  maxLines: null,
                  expands: true,
                  decoration: const InputDecoration.collapsed(
                    hintText: 'Escribí el contenido del documento.',
                  ),
                ),
              ),
            ),
          ],
        ),

        DocumentMarkdownCard(
          markdown: controller.text,
          scrollable: true,
          emptyMessage:
              'La vista previa aparecerá cuando escribas contenido Markdown.',
        ),
      ],
    );
  }
}