/// Modela una opción navegable de la pantalla de ajustes.
class SettingsItem {
  const SettingsItem({
    required this.id,
    required this.title,
    required this.leadingLabel,
    this.trailingText,
  });

  final String id;
  final String title;
  final String leadingLabel;
  final String? trailingText;
}
