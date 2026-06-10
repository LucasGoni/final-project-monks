import { onCall, CallableRequest } from 'firebase-functions/v2/https';
import * as admin from 'firebase-admin';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { assertAuthenticated } from '../../shared/auth/assert-authenticated.js';
import { AppError, toHttpsError } from '../../shared/errors/app-error.js';
import { getUserFullName } from '../../shared/users/get-user-full-name.js';
import { canManageAnyDocument } from '../../shared/auth/user-role.js';
import { normalizeUserRole } from '../../users/domain/user-profile.js';
import { assertCanMutateNode, assertFolderNode, resolveFolderScope } from './document-mutation-guards.js';

// Permite cambiar el nombre de una carpeta del árbol documental
// Aplica validaciones de ownership y administración antes de guardar los cambios
export async function renameFolderLogic(request: CallableRequest): Promise<{ success: boolean }> {
  const auth = assertAuthenticated(request);
  const db = getAdminFirestore();

  const { folderId, newName } = request.data as {
    folderId?: string;
    newName?: string;
  };

  const normalizedFolderId = (folderId ?? '').trim();
  const normalizedName = (newName ?? '').trim();

  if (!normalizedFolderId || !normalizedName) {
    throw new AppError('invalid-argument', 'Faltan parámetros');
  }

  const displayName = (await getUserFullName(db, auth.uid)).trim() || auth.uid;
  const folderRef = db.collection('documents').doc(normalizedFolderId);

  await db.runTransaction(async (tx) => {
    const folderSnap = await tx.get(folderRef);
    if (!folderSnap.exists) {
      throw new AppError('not-found', 'Carpeta no encontrada');
    }

    const folder = folderSnap.data() ?? {};
    assertFolderNode(folder, 'El documento no es una carpeta');
    if (folder.isDeleted) {
      throw new AppError('failed-precondition', 'La carpeta está eliminada');
    }

    const userSnap = await tx.get(db.collection('users').doc(auth.uid));
    const userRole = userSnap.data()?.role ?? '';
    const isAdmin = normalizeUserRole(userRole) === 'admin';
    const scope = resolveFolderScope(folder);

    if (scope === 'shared') {
      if (!isAdmin) {
        throw new AppError('permission-denied', 'Solo un administrador puede renombrar carpetas compartidas');
      }
    } else {
      const canBypassOwnership = canManageAnyDocument(userRole);
      assertCanMutateNode(folder, auth.uid, canBypassOwnership, 'No tenés permisos para renombrar esta carpeta');
    }

    if ((folder.title ?? '') === normalizedName) {
      return;
    }

    tx.update(folderRef, {
      title: normalizedName,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedBy: displayName,
      updatedByUid: auth.uid,
    });
  });

  return { success: true };
}

export const renameFolder = onCall(async (request) => {
  try {
    return await renameFolderLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});
