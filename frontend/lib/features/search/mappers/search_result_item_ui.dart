import 'package:flutter/material.dart';
import 'package:monk_doc/shared/models/search_result_item.dart';

class SearchResultItemUI {
  final String id;
  final String title;
  final String updatedLabel;
  final String path;
  final String? lockLabel;
  final IconData icon;
  final Color? iconColor;

  SearchResultItemUI({
    required this.id,
    required this.title,
    required this.updatedLabel,
    required this.path,
    required this.icon,
    this.iconColor,
    this.lockLabel,
  });

  factory SearchResultItemUI.from(SearchResultItem item) {
    final doc = item.doc;

    final isLocked = doc.isLockedValid;

    return SearchResultItemUI(
      id: doc.id,
      title: doc.name,
      updatedLabel: doc.updatedLabel,
      path: doc.path,
      lockLabel: doc.lockLabel,
      icon: isLocked ? Icons.lock : Icons.description,
      iconColor: isLocked ? Colors.red : null,
    );
  }
}