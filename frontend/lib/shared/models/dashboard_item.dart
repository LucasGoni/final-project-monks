/// Modela una acción o resumen de acceso rápido del dashboard.
class DashboardItem {
  const DashboardItem({
    required this.id,
    required this.title,
    required this.description,
    required this.iconKey,
  });

  final String id;
  final String title;
  final String description;
  final String iconKey;
}
