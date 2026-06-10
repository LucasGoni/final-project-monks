import { onCall, CallableRequest } from 'firebase-functions/v2/https';
import * as admin from 'firebase-admin';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { assertAuthenticated } from '../../shared/auth/assert-authenticated.js';
import { AppError, toHttpsError } from '../../shared/errors/app-error.js';
import { normalizeUserRole } from '../../users/domain/user-profile.js';
import {
  assertFolderHasNoChildren,
  assertFolderNode,
  isOwnedByCurrentUser,
  resolveFolderScope,
} from './document-mutation-guards.js';

// Elimina carpetas del árbol documental
// Solo permite borrar carpetas vacías y respeta las reglas de ownership y administración
export async function deleteFolderLogic(request: CallableRequest): Promise<{ success: boolean }> {
  const auth = assertAuthenticated(request);
  const db = getAdminFirestore();

  const { folderId } = request.data as { folderId?: string };
  const normalizedFolderId = (folderId ?? '').trim();

  if (!normalizedFolderId) {
    throw new AppError('invalid-argument', 'Falta folderId');
  }

  const folderRef = db.collection('documents').doc(normalizedFolderId);

  await db.runTransaction(async (tx) => {
    const folderSnap = await tx.get(folderRef);
    if (!folderSnap.exists) {
      throw new AppError('not-found', 'Carpeta no encontrada');
    }

    const folder = folderSnap.data() ?? {};
    assertFolderNode(folder, 'El documento no es una carpeta');

    if (folder.isDeleted) {
      throw new AppError('failed-precondition', 'La carpeta ya está eliminada');
    }

    const userSnap = await tx.get(db.collection('users').doc(auth.uid));
    const userRole = userSnap.data()?.role ?? '';
    const isAdmin = normalizeUserRole(userRole) === 'admin';
    const scope = resolveFolderScope(folder);

    if (scope === 'shared') {
      if (!isAdmin) {
        throw new AppError('permission-denied', 'Solo un administrador puede eliminar carpetas compartidas');
      }
    } else if (!isAdmin && !isOwnedByCurrentUser(folder, auth.uid)) {
      throw new AppError('permission-denied', 'No tenés permisos para eliminar esta carpeta');
    }

    await assertFolderHasNoChildren(tx, db, normalizedFolderId);

    tx.update(folderRef, {
      isDeleted: true,
      deletedBy: auth.uid,
      deletedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  return { success: true };
}

export const deleteFolder = onCall(async (request) => {
  try {
    return await deleteFolderLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});
