import * as admin from 'firebase-admin';
import { AppError } from '../../shared/errors/app-error.js';

const LOCK_EXPIRATION_MS = 60 * 60 * 1000;

type MutableDocument = {
  ownerId?: string;
  createdByUid?: string;
  createdBy?: string;
  isDeleted?: boolean;
  isFolder?: boolean;
  folderScope?: string;
  isLocked?: boolean;
  lockedByUserId?: string | null;
  lockedAt?: admin.firestore.Timestamp | null;
};

export function isSharedFolder(node: MutableDocument): boolean {
  return (node.folderScope ?? '').toString().trim().toLowerCase() === 'shared';
}

export function assertSharedFolderAdminOnly(
  node: MutableDocument,
  isAdmin: boolean,
  message: string,
): void {
  if (isSharedFolder(node) && !isAdmin) {
    throw new AppError('permission-denied', message);
  }
}

export function assertFolderScopeAccess(
  node: MutableDocument,
  uid: string,
  isAdmin: boolean,
  message: string,
): void {
  if (isSharedFolder(node)) {
    assertSharedFolderAdminOnly(node, isAdmin, message);
    return;
  }

  if (!isOwnedByCurrentUser(node, uid)) {
    throw new AppError('permission-denied', message);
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
