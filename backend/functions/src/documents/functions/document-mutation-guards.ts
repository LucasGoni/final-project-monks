import * as admin from 'firebase-admin';
import type { Firestore } from 'firebase-admin/firestore';
import { AppError } from '../../shared/errors/app-error.js';

const LOCK_EXPIRATION_MS = 60 * 60 * 1000;

// Funciones auxiliares utilizadas por las Cloud Functions de documentos.
// Validan permisos, bloqueos, carpetas y ownership antes de modificar datos.

export type FolderScope = 'personal' | 'shared';

type MutableDocument = {
  ownerId?: string;
  createdByUid?: string;
  createdBy?: string;
  isDeleted?: boolean;
  isFolder?: boolean;
  isLocked?: boolean;
  lockedByUserId?: string | null;
  lockedAt?: admin.firestore.Timestamp | null;
  folderScope?: string;
};

export function resolveFolderScope(node: MutableDocument): FolderScope {
  return node.folderScope === 'shared' ? 'shared' : 'personal';
}

export async function assertFolderHasNoChildren(
  tx: admin.firestore.Transaction,
  db: Firestore,
  folderId: string,
): Promise<void> {
  const childrenQuery = db
    .collection('documents')
    .where('parentId', '==', folderId)
    .where('isDeleted', '==', false)
    .limit(1);

  const childrenSnap = await tx.get(childrenQuery);

  if (!childrenSnap.empty) {
    throw new AppError(
      'failed-precondition',
      'La carpeta no está vacía. Eliminá su contenido antes de borrarla.',
    );
  }
}

export function isLockExpired(lockedAt?: admin.firestore.Timestamp | null): boolean {
  if (!lockedAt) {
    return false;
  }

  return Date.now() - lockedAt.toDate().getTime() > LOCK_EXPIRATION_MS;
}

export function isOwnedByCurrentUser(node: MutableDocument, uid: string): boolean {
  return (
    node.ownerId === uid ||
    node.createdByUid === uid ||
    node.createdBy === uid
  );
}

export function assertCanMutateNode(
  node: MutableDocument,
  uid: string,
  canBypassOwnership: boolean,
  message: string,
): void {
  if (!canBypassOwnership && !isOwnedByCurrentUser(node, uid)) {
    throw new AppError('permission-denied', message);
  }
}

export function assertNodeNotLockedByAnother(
  node: MutableDocument,
  uid: string,
  isAdmin: boolean,
  message: string,
): void {
  if (node.isLocked && !isLockExpired(node.lockedAt) && node.lockedByUserId !== uid && !isAdmin) {
    throw new AppError('failed-precondition', message);
  }
}

export function assertFolderNode(
  node: MutableDocument,
  message = 'La carpeta no existe',
): void {
  if (!node.isFolder) {
    throw new AppError('failed-precondition', message);
  }
}
