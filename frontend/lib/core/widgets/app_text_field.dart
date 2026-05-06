import 'package:flutter/material.dart';

/// Renderiza un campo de texto consistente para formularios.
class AppTextField extends StatelessWidget {
  const AppTextField({
    required this.hintText,
    required this.onChanged,
    super.key,
    this.controller,
    this.obscureText = false,
    this.maxLines = 1,
    this.keyboardType,
  });

  final String hintText;
  final TextEditingController? controller;
  final bool obscureText;
  final int maxLines;
  final TextInputType? keyboardType;

  // ✅ Tipo correcto
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      maxLines: maxLines,
      keyboardType: keyboardType,
      onChanged: onChanged, // ✅ AHORA SÍ SE USA
      decoration: InputDecoration(
        hintText: hintText,
      ),
    );
  }
}