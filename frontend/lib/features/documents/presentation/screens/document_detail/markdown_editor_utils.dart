import 'dart:math' as math;
import 'package:flutter/material.dart';

class MarkdownEditorUtils {
  static TextSelection normalizedSelection(TextEditingController controller) {
    final selection = controller.selection;
    if (!selection.isValid) {
      final offset = controller.text.length;
      return TextSelection.collapsed(offset: offset);
    }
    final start = math.max(0, selection.start);
    final end = math.max(start, selection.end);
    return TextSelection(baseOffset: start, extentOffset: end);
  }

  static void applyWrappedFormat({
    required TextEditingController controller,
    required FocusNode focusNode,
    required TextSelection selection,
    required String prefix,
    required String suffix,
    required String placeholder,
  }) {
    final selectedText = controller.text.substring(
      selection.start,
      selection.end,
    );

    final content = selectedText.isEmpty ? placeholder : selectedText;
    final replacement = '$prefix$content$suffix';

    final text = controller.text.replaceRange(
      selection.start,
      selection.end,
      replacement,
    );

    final start = selection.start + prefix.length;
    final end = start + content.length;

    controller.value = controller.value.copyWith(
      text: text,
      selection: TextSelection(baseOffset: start, extentOffset: end),
      composing: TextRange.empty,
    );

    focusNode.requestFocus();
  }

  static void applyHeading({
    required TextEditingController controller,
    required FocusNode focusNode,
    required TextSelection selection,
  }) {
    final selectedText =
        controller.text.substring(selection.start, selection.end).trim();

    final content = selectedText.isEmpty ? 'Título' : selectedText;
    final replacement = '# $content';

    final text = controller.text.replaceRange(
      selection.start,
      selection.end,
      replacement,
    );

    controller.value = controller.value.copyWith(
      text: text,
      selection: TextSelection(
        baseOffset: selection.start + 2,
        extentOffset: selection.start + 2 + content.length,
      ),
      composing: TextRange.empty,
    );

    focusNode.requestFocus();
  }

  static void applyList({
    required TextEditingController controller,
    required FocusNode focusNode,
    required TextSelection selection,
  }) {
    final selectedText = controller.text.substring(
      selection.start,
      selection.end,
    );

    final content = selectedText.isEmpty ? 'Item de lista' : selectedText;

    final lines = content
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .map((line) => line.startsWith('- ') ? line : '- $line')
        .join('\n');

    final text = controller.text.replaceRange(
      selection.start,
      selection.end,
      lines,
    );

    controller.value = controller.value.copyWith(
      text: text,
      selection: TextSelection(
        baseOffset: selection.start,
        extentOffset: selection.start + lines.length,
      ),
      composing: TextRange.empty,
    );

    focusNode.requestFocus();
  }

  static void applyNormalText({
    required TextEditingController controller,
    required FocusNode focusNode,
    required TextSelection selection,
  }) {
    final selectedText = controller.text.substring(
      selection.start,
      selection.end,
    );

    String replacement = selectedText;

    if (selectedText.startsWith('**') && selectedText.endsWith('**')) {
      replacement = selectedText.substring(2, selectedText.length - 2);
    } else if (selectedText.startsWith('# ')) {
      replacement = selectedText.substring(2);
    } else if (selectedText.startsWith('*') &&
        selectedText.endsWith('*')) {
      replacement = selectedText.substring(1, selectedText.length - 1);
    } else if (selectedText.startsWith('`') &&
        selectedText.endsWith('`')) {
      replacement = selectedText.substring(1, selectedText.length - 1);
    } else if (selectedText.startsWith('- ')) {
      replacement = selectedText.substring(2);
    }

    final text = controller.text.replaceRange(
      selection.start,
      selection.end,
      replacement,
    );

    controller.value = controller.value.copyWith(
      text: text,
      selection: TextSelection(
        baseOffset: selection.start,
        extentOffset: selection.start + replacement.length,
      ),
      composing: TextRange.empty,
    );

    focusNode.requestFocus();
  }
}