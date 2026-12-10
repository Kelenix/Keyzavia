import type { Session } from '@supabase/supabase-js';
import { supabase } from '../lib/supabase';

export interface Admin {
  userId: string;
  email: string;
  displayName: string;
  role: 'admin' | 'super_admin';
}

/**
 * Where the visitor stands: signed out, an administrator who still has to set up (enroll) or give
 * (verify) the code of an authenticator app, or ready (second factor given: session `aal2`).
 */
export type AuthState =
  | { step: 'loading' }
  | { step: 'signed-out'; notice?: string }
  | { step: 'enroll' | 'verify' | 'ready'; admin: Admin };

export const IDLE_NOTICE = 'Session fermée après 30 minutes d’inactivité.';
export const NO_ACCESS_NOTICE = 'Ce compte n’a pas accès au back-office.';

/** The state of a session; anyone who is not an active administrator gets NO_ACCESS_NOTICE. */
export async function resolveState(session: Session | null): Promise<AuthState> {
  if (!session) return { step: 'signed-out' };
  const { data: row, error } = await supabase
    .from('administrators')
    .select('display_name,is_active,role:roles(slug)')
    .eq('user_id', session.user.id)
    .maybeSingle();
  if (error) throw error;
  if (!row?.is_active) return { step: 'signed-out', notice: NO_ACCESS_NOTICE };
  const role = (row.role as unknown as { slug: Admin['role'] } | null)?.slug ?? 'admin';
  const admin: Admin = { userId: session.user.id, email: session.user.email ?? '', displayName: row.display_name, role };
  const { data: level } = await supabase.auth.mfa.getAuthenticatorAssuranceLevel();
  if (level?.currentLevel === 'aal2') return { step: 'ready', admin };
  const { data: factors } = await supabase.auth.mfa.listFactors();
  return { step: factors?.totp.length ? 'verify' : 'enroll', admin };
}

/** Creates a new TOTP factor, after removing any factor left unfinished by an earlier attempt. */
export async function enrollTotp() {
  const { data: factors } = await supabase.auth.mfa.listFactors();
  for (const factor of factors?.all ?? []) {
    if (factor.status === 'unverified') await supabase.auth.mfa.unenroll({ factorId: factor.id });
  }
  const { data, error } = await supabase.auth.mfa.enroll({ factorType: 'totp', friendlyName: 'Keyzavia back-office' });
  if (error) throw error;
  return data;
}

/** Checks a code of the authenticator app; the session then reaches `aal2`. */
export async function verifyTotp(code: string, factorId?: string): Promise<void> {
  let id = factorId;
  if (!id) {
    const { data } = await supabase.auth.mfa.listFactors();
    id = data?.totp[0]?.id;
  }
  if (!id) throw new Error('No TOTP factor');
  const { error } = await supabase.auth.mfa.challengeAndVerify({ factorId: id, code });
  if (error) throw error;
}
