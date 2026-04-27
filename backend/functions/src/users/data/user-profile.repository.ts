import type { UserProfile } from '../domain/user-profile.js';

/// Define el contrato de persistencia del perfil interno de usuario.
export interface UserProfileRepository {
  findById(uid: string): Promise<UserProfile | null>;
  set(profile: UserProfile): Promise<void>;
  update(uid: string, data: Partial<UserProfile>): Promise<void>;
}
