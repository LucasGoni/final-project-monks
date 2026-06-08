import { normalizeUserRole, type UserRole } from '../../users/domain/user-profile.js';

export function getNormalizedUserRole(rawRole: unknown): UserRole | null {
  if (typeof rawRole !== 'string') {
    return null;
  }

  return normalizeUserRole(rawRole);
}

export function canManageAnyDocument(rawRole: unknown): boolean {
  const role = getNormalizedUserRole(rawRole);
  return role === 'admin' || role === 'editor';
}

export function canManageRoles(rawRole: unknown): boolean {
  return getNormalizedUserRole(rawRole) === 'admin';
}
