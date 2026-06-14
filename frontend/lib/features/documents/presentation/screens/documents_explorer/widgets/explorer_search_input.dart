import 'package:flutter/material.dart';
import 'package:monk_doc/core/widgets/app_text_field.dart';

class ExplorerSearchInput extends StatelessWidget {
  final ValueChanged<String> onChanged;

  const ExplorerSearchInput({
    required this.onChanged,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppTextField(
        hintText: 'Buscar documentación...',
        onChanged: onChanged,
      ),
    );
  }
}