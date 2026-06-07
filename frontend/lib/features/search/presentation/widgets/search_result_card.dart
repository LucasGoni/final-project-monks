import 'package:flutter/material.dart';
import 'package:monk_doc/shared/models/search_result_item.dart';

/// Card visual reutilizable para resultados de búsqueda.
class SearchResultCard extends StatelessWidget {
  const SearchResultCard({
    required this.result,
    required this.onTap,
    super.key,
  });

  final SearchResultItem result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final doc = result.doc;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// 🧾 HEADER (icono + nombre + estado)
            Row(
              children: [
                /// 🔒 lock o 📄 documento
                Icon(
                  doc.isLockedValid ? Icons.lock : Icons.description,
                  size: 18,
                  color: doc.isLockedValid ? Colors.red : null,
                ),

                const SizedBox(width: 8),

                /// 📄 nombre
                Expanded(
                  child: Text(
                    doc.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),

                /// ✅ estado del documento (nuevo)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(doc.status).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getStatusIcon(doc.status),
                        size: 14,
                        color: _getStatusColor(doc.status),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _getStatusLabel(doc.status),
                        style: TextStyle(
                          fontSize: 11,
                          color: _getStatusColor(doc.status),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            /// ⏱️ última actualización
            Text(
              doc.updatedLabel,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 6),

            /// 📁 path
            Text(
              doc.path,
              style: const TextStyle(fontSize: 12),
            ),

            /// 🔒 detalle de lock
            if (doc.lockLabel != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  doc.lockLabel!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.red,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 🎨 color según estado
  Color _getStatusColor(String? status) {
    switch (status) {
      case 'Publicado':
        return Colors.green;
      case 'Rechazado':
        return Colors.red;
      case 'Pendiente':
        return Colors.blue;
      default:
        return Colors.orange; // borrador
    }
  }

  /// 🎯 icono según estado
  IconData _getStatusIcon(String? status) {
    switch (status) {
      case 'Publicado':
        return Icons.check_circle;
      case 'Rechazado':
        return Icons.cancel;
      case 'Pendiente':
        return Icons.hourglass_bottom;
      default:
        return Icons.edit;
    }
  }

  /// 🏷️ label según estado
  String _getStatusLabel(String? status) {
    switch (status) {
      case 'Publicado':
        return 'Publicado';
      case 'Rechazado':
        return 'Rechazado';
      case 'Pendiente':
        return 'En revisión';
      default:
        return 'Borrador';
    }
  }
}