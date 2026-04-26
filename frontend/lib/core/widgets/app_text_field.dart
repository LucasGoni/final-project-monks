import 'package:flutter/material.dart';

/// Renderiza un campo de texto consistente para formularios.
class AppTextField extends StatelessWidget {
  const AppTextField({
    required this.hintText,
    super.key,
    this.obscureText = false,
    this.maxLines = 1,
  });

  final String hintText;
  final bool obscureText;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextField(
      obscureText: obscureText,
      maxLines: maxLines,
      decoration: InputDecoration(hintText: hintText),
    );
  }
}
