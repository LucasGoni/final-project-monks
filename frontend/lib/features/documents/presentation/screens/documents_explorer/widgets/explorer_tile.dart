import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/core/notifications/app_notifications.dart';
import 'package:monk_doc/features/documents/data/application/documents_controller.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

class ExplorerTile extends ConsumerWidget {
  final DocumentNode node;
  final VoidCallback onTap;

  const ExplorerTile({required this.node, required this.onTap, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    /// 🔥 liberar lock si expiró (antes estaba en el screen)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!node.isLockExpired) return;
      unawaited(
        ref.read(lockServiceProvider).releaseLockIfExpired(node).catchError((
          Object error,
          StackTrace stackTrace,
        ) {
          debugPrint(
            'No pudimos liberar el lock expirado de ${node.id}: $error',
          );
          debugPrintStack(stackTrace: stackTrace);
        }),
      );
    });

    final updatedAtText = (node.updatedAt ?? '').trim();

    final baseTile = ListTile(
      leading: Icon(
        node.isFolder ? Icons.folder : Icons.description,
        color: node.isFolder
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).iconTheme.color,
      ),

      title: Text(node.name),

      /// 📅 SUBTITLE
      subtitle: updatedAtText.isNotEmpty
          ? Text('Actualizado $updatedAtText')
          : null,

      /// 🔒 LOCK
      trailing: (!node.isFolder && node.isLockedValid)
          ? Tooltip(
              message: node.lockedByFullName != null
                  ? 'En edición por ${node.lockedByFullName}'
                  : 'Documento en edición',
              child: const Icon(Icons.lock, color: Colors.orange, size: 18),
            )
          : null,

      onTap: onTap,
    );

    /// 📄 DOCUMENTO → draggable
    if (!node.isFolder) {
      return Draggable<String>(
        data: node.id,
        feedback: Material(
          color: Colors.transparent,
          child: SizedBox(width: 280, child: baseTile),
        ),
        childWhenDragging: Opacity(opacity: 0.4, child: baseTile),
        child: baseTile,
      );
    }

    /// 📁 CARPETA → drag target + hover visual
    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) async {
        try {
          await ref
              .read(documentsControllerProvider)
              .move(
                documentId: details.data,
                folderId: node.id,
                category: node.name,
              );
        } catch (error) {
          if (!context.mounted) return;
          showAppError(context, error);
        }
      },
      builder: (context, candidateData, _) {
        final isHovering = candidateData.isNotEmpty;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: isHovering
                ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.08)
                : null,
            border: isHovering
                ? Border.all(
                    color: Theme.of(context).colorScheme.primary,
                    width: 2,
                  )
                : null,
            borderRadius: BorderRadius.circular(6),
          ),
          child: baseTile,
        );
      },
    );
  }
}
