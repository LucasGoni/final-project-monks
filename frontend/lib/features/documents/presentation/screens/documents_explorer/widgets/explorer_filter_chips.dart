import 'package:flutter/material.dart';

enum DocumentFilter { mine, shared }

class ExplorerFilterChips extends StatelessWidget {
  final DocumentFilter selected;
  final ValueChanged<DocumentFilter> onChanged;

  const ExplorerFilterChips({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Tooltip(
          message: 'Documentos propios aprobados o en borrador.',
          child: ChoiceChip(
            label: const Text('Mis documentos'),
            selected: selected == DocumentFilter.mine,
            onSelected: (_) => onChanged(DocumentFilter.mine),
          ),
        ),
        const SizedBox(width: 8),
        Tooltip(
          message: 'Documentos aprobados del equipo.',
          child: ChoiceChip(
            label: const Text('Compartidos'),
            selected: selected == DocumentFilter.shared,
            onSelected: (_) => onChanged(DocumentFilter.shared),
          ),
        ),
      ],
    );
  }
}