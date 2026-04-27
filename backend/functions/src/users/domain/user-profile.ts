/// Define los roles soportados por la capa backend de auth.
export type UserRole = 'admin' | 'editor' | 'reviewer' | 'reader';

/// Define los estados de acceso soportados por el backend.
export type UserStatus = 'active' | 'disabled' | 'pending_invite';

/// Modela el perfil interno persistido en Firestore.
export interface UserProfile {
  uid: string;
  email: string;
  fullName: string;
  photoUrl: string | null;
  provider: string;
  role: UserRole;
  status: UserStatus;
  workspaceId: string;
  createdAt: FirebaseFirestore.FieldValue | FirebaseFirestore.Timestamp;
  lastLoginAt: FirebaseFirestore.FieldValue | FirebaseFirestore.Timestamp;
  emailVerified: boolean;
}

/// Modela la carga segura que consume el frontend al bootstrapear sesión.
export interface SessionBootstrap {
  uid: string;
  email: string;
  fullName: string;
  role: UserRole;
  status: UserStatus;
  workspaceId: string;
  emailVerified: boolean;
}
