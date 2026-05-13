import type { UserRecord } from 'firebase-admin/auth';
import { FieldValue } from 'firebase-admin/firestore';
import {
  DEFAULT_ROLE,
  DEFAULT_STATUS,
  DEFAULT_WORKSPACE_ID,
} from '../../config/constants.js';
import { getAdminAuth } from '../../core/firebase/admin-app.js';
import { AppError } from '../../shared/errors/app-error.js';
import type {
  SessionBootstrap,
  UserProfile,
  UserRole,
  UserStatus,
} from '../domain/user-profile.js';
import type { UserProfileRepository } from '../data/user-profile.repository.js';

/// Construye el perfil interno inicial para un usuario recién creado.
export function buildInitialProfile(user: UserRecord): UserProfile {
  return {
    uid: user.uid,
    email: user.email ?? '',
    fullName:
      user.displayName ?? user.email?.split('@')[0] ?? 'MonkDoc User',
    photoUrl: user.photoURL ?? null,
    provider: user.providerData[0]?.providerId ?? 'password',
    role: DEFAULT_ROLE,
    status: DEFAULT_STATUS,
    workspaceId: DEFAULT_WORKSPACE_ID,
    createdAt: FieldValue.serverTimestamp(),
    lastLoginAt: FieldValue.serverTimestamp(),
    emailVerified: user.emailVerified,
  };
}

/// Provisiona el perfil interno y claims cuando aparece un usuario nuevo.
export async function provisionUserProfile(
  repository: UserProfileRepository,
  user: UserRecord,
) {
  const existingProfile = await repository.findById(user.uid);
  if (!existingProfile) {
    await repository.set(buildInitialProfile(user));
  }

  await getAdminAuth().setCustomUserClaims(user.uid, {
    role: existingProfile?.role ?? DEFAULT_ROLE,
    status: existingProfile?.status ?? DEFAULT_STATUS,
    workspaceId: existingProfile?.workspaceId ?? DEFAULT_WORKSPACE_ID,
  });
}

/// Marca el perfil como deshabilitado al eliminar la cuenta en Auth.
export async function archiveUserProfile(
  repository: UserProfileRepository,
  uid: string,
) {
  await repository.update(uid, {
    status: 'disabled',
  });
}

/// Sincroniza el último acceso y devuelve la sesión de negocio del usuario.
export async function bootstrapUserSession(
  repository: UserProfileRepository,
  uid: string,
): Promise<SessionBootstrap> {
  const profile = await repository.findById(uid);
  if (!profile) {
    throw new AppError('not-found', 'Internal user profile was not found.');
  }

  if (profile.status !== 'active') {
    throw new AppError('permission-denied', 'User access is not active.');
  }

  await repository.update(uid, {
    lastLoginAt: FieldValue.serverTimestamp(),
  });

  return {
    uid: profile.uid,
    email: profile.email,
    fullName: profile.fullName,
    role: profile.role,
    status: profile.status,
    workspaceId: profile.workspaceId,
    emailVerified: profile.emailVerified,
  };
}

/// Actualiza el rol del usuario y sincroniza claims administrativas.
export async function updateUserRole(
  repository: UserProfileRepository,
  uid: string,
  role: UserRole,
) {
  const profile = await repository.findById(uid);
  if (!profile) {
    throw new AppError('not-found', 'Internal user profile was not found.');
  }

  await repository.update(uid, { role });
  await getAdminAuth().setCustomUserClaims(uid, {
    role,
    status: profile.status,
    workspaceId: profile.workspaceId,
  });
}

/// Actualiza el estado del usuario y sincroniza claims administrativas.
export async function updateUserStatus(
  repository: UserProfileRepository,
  uid: string,
  status: UserStatus,
) {
  const profile = await repository.findById(uid);
  if (!profile) {
    throw new AppError('not-found', 'Internal user profile was not found.');
  }

  await repository.update(uid, { status });
  await getAdminAuth().setCustomUserClaims(uid, {
    role: profile.role,
    status,
    workspaceId: profile.workspaceId,
  });
}
