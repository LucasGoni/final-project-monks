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
            Row(
              children: [
                Icon(
                  doc.isLockedValid ? Icons.lock : Icons.description,
                  size: 18,
                  color: doc.isLockedValid ? Colors.red : null,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    doc.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              doc.updatedLabel,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 6),
            Text(
              doc.path,
              style: const TextStyle(fontSize: 12),
            ),
            if (doc.lockLabel != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  doc.lockLabel!,
                  style: const TextStyle(fontSize: 12, color: Colors.red),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
