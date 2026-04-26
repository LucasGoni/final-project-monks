import 'package:flutter/material.dart';

/// Resuelve íconos coherentes a partir de claves simples de negocio.
IconData resolveAppIcon(String iconKey) {
  return switch (iconKey) {
    'document' => Icons.description_outlined,
    'folder' => Icons.folder_open_outlined,
    'search' => Icons.search,
    'create' => Icons.edit_outlined,
    'history' => Icons.history,
    'compare' => Icons.compare_arrows,
    'review' => Icons.task_alt_outlined,
    'user' => Icons.person_outline,
    'settings' => Icons.settings_outlined,
    'logout' => Icons.logout,
    _ => Icons.circle_outlined,
  };
}
