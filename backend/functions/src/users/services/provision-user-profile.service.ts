import type { UserRecord } from 'firebase-admin/auth';
import { FieldValue } from 'firebase-admin/firestore';
import { getAdminAuth } from '../../core/firebase/admin-app.js';
import {
  DEFAULT_STATUS,
  DEFAULT_WORKSPACE_ID,
  DEFAULT_ROLE,
} from '../../config/constants.js';
import { AppError } from '../../shared/errors/app-error.js';
import type {
  SessionBootstrap,
  UserProfile,
  UserRole,
  UserStatus,
} from '../domain/user-profile.js';
import { normalizeUserRole } from '../domain/user-profile.js';
import type { UserProfileRepository } from '../data/user-profile.repository.js';

export function buildInitialProfile(user: UserRecord): UserProfile {
  const email = (user.email ?? '').trim();
  if (!email) {
    throw new AppError('failed-precondition', 'Auth user email is required.');
  }

  return {
    uid: user.uid,
    email,
    fullName:
      user.displayName?.trim() || email.split('@')[0] || 'MonkDoc User',
    initials: buildInitials(
      user.displayName?.trim() || email.split('@')[0] || 'MonkDoc User',
    ),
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

function buildInitials(fullName: string): string {
  const parts = fullName.trim().split(' ');
  if (parts.length === 0 || parts[0].trim().length === 0) {
    return '';
  }

  if (parts.length === 1) {
    return parts[0][0].toUpperCase();
  }

  return (parts[0][0] + parts[1][0]).toUpperCase();
}

export async function provisionUserProfile(
  repository: UserProfileRepository,
  user: UserRecord,
) {
  const existingProfile = await repository.findById(user.uid);
  const normalizedExistingRole = normalizeUserRole(existingProfile?.role ?? null);

  if (!existingProfile) {
    await repository.set(buildInitialProfile(user));
  } else if (
    normalizedExistingRole !== null &&
    normalizedExistingRole !== existingProfile.role
  ) {
    await repository.update(user.uid, {
      role: normalizedExistingRole,
    });
  }

  await getAdminAuth().setCustomUserClaims(user.uid, {
    role: normalizedExistingRole ?? existingProfile?.role ?? DEFAULT_ROLE,
    status: existingProfile?.status ?? DEFAULT_STATUS,
    workspaceId: existingProfile?.workspaceId ?? DEFAULT_WORKSPACE_ID,
  });
}

export async function archiveUserProfile(
  repository: UserProfileRepository,
  uid: string,
) {
  await repository.update(uid, {
    status: 'disabled',
  });
}

export async function bootstrapUserSession(
  repository: UserProfileRepository,
  uid: string,
): Promise<SessionBootstrap> {
  let profile = await repository.findById(uid);
  if (!profile) {
    const authUser = await getAdminAuth().getUser(uid);
    profile = buildInitialProfile(authUser);
    await provisionUserProfile(repository, authUser);
  }

  if (!profile) {
    throw new AppError('not-found', 'Internal user profile was not found.');
  }

  if (profile.status !== 'active') {
    throw new AppError('permission-denied', 'User access is not active.');
  }

  const normalizedRole = normalizeUserRole(profile.role) ?? DEFAULT_ROLE;
  if (normalizedRole !== profile.role) {
    await repository.update(uid, {
      role: normalizedRole,
    });
    await getAdminAuth().setCustomUserClaims(uid, {
      role: normalizedRole,
      status: profile.status,
      workspaceId: profile.workspaceId,
    });
  }

  await repository.update(uid, {
    lastLoginAt: FieldValue.serverTimestamp(),
  });

  return {
    uid: profile.uid,
    email: profile.email,
    fullName: profile.fullName,
    role: normalizedRole,
    status: profile.status,
    workspaceId: profile.workspaceId,
    emailVerified: profile.emailVerified,
  };
}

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

export async function updateUserFullName(
  repository: UserProfileRepository,
  uid: string,
  fullName: string,
) {
  const profile = await repository.findById(uid);
  if (!profile) {
    throw new AppError('not-found', 'Internal user profile was not found.');
  }

  const normalizedFullName = fullName.trim();
  if (!normalizedFullName) {
    throw new AppError('invalid-argument', 'Full name is required.');
  }

  await repository.update(uid, {
    fullName: normalizedFullName,
    initials: buildInitials(normalizedFullName),
  });

  await getAdminAuth().updateUser(uid, {
    displayName: normalizedFullName,
  });
}
