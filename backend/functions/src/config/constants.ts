/// Centraliza nombres de colecciones y defaults de auth del backend.
export const COLLECTIONS = {
  users: 'users',
} as const;

/// Define el workspace inicial usado por el flujo de login/auth.
export const DEFAULT_WORKSPACE_ID = 'default';

/// Define el rol inicial asignado a usuarios creados por email o Google.
export const DEFAULT_ROLE = 'reader';

/// Define el estado inicial de acceso para usuarios nuevos.
export const DEFAULT_STATUS = 'active';
