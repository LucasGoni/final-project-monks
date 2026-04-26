/// Representa un resultado de búsqueda de documentación.
class SearchResultItem {
  const SearchResultItem({
    required this.id,
    required this.title,
    required this.location,
  });

  final String id;
  final String title;
  final String location;
}
