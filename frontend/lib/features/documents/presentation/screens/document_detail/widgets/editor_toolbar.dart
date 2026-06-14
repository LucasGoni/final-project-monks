import 'package:flutter/material.dart';

class EditorToolbar extends StatelessWidget {
  final VoidCallback onBold;
  final VoidCallback onItalic;
  final VoidCallback onHeading;
  final VoidCallback onList;
  final VoidCallback onCode;
  final VoidCallback onNormal;

  const EditorToolbar({
    required this.onBold,
    required this.onItalic,
    required this.onHeading,
    required this.onList,
    required this.onCode,
    required this.onNormal,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: onBold,
          icon: const Icon(Icons.format_bold),
          label: const Text('Negrita'),
        ),
        OutlinedButton.icon(
          onPressed: onItalic,
          icon: const Icon(Icons.format_italic),
          label: const Text('Cursiva'),
        ),
        OutlinedButton.icon(
          onPressed: onHeading,
          icon: const Icon(Icons.title),
          label: const Text('Título'),
        ),
        OutlinedButton.icon(
          onPressed: onList,
          icon: const Icon(Icons.format_list_bulleted),
          label: const Text('Lista'),
        ),
        OutlinedButton.icon(
          onPressed: onCode,
          icon: const Icon(Icons.code),
          label: const Text('Código'),
        ),
        OutlinedButton.icon(
          onPressed: onNormal,
          icon: const Icon(Icons.text_fields),
          label: const Text('Texto normal'),
        ),
      ],
    );
  }
}