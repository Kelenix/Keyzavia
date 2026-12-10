import { useIdle } from '@mantine/hooks';
import { useQueryClient } from '@tanstack/react-query';
import type { Session } from '@supabase/supabase-js';
import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from 'react';
import { supabase } from '../lib/supabase';
import { IDLE_NOTICE, NO_ACCESS_NOTICE, resolveState, type AuthState } from './session';

const IDLE_TIMEOUT_MS = 30 * 60 * 1000;

interface AuthContextValue {
  state: AuthState;
  /** True after opening a password reset link, until the new password is set. */
  recovery: boolean;
  endRecovery: () => void;
  signOut: (notice?: string) => Promise<void>;
}

const AuthContext = createContext<AuthContextValue | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const [state, setState] = useState<AuthState>({ step: 'loading' });
  const [recovery, setRecovery] = useState(false);
  const notice = useRef<string | undefined>(undefined);
  const idle = useIdle(IDLE_TIMEOUT_MS, { initialState: false });
  const queries = useQueryClient();

  useEffect(() => {
    let latest = 0;
    const update = (session: Session | null) => {
      const run = ++latest;
      // Outside the auth callback: calling the auth client from inside it can lock it.
      setTimeout(async () => {
        const next: AuthState = await resolveState(session).catch(() => ({
          step: 'signed-out',
          notice: 'Serveur injoignable : vérifiez que le serveur est démarré.',
        }));
        if (run !== latest) return;
        if (session && next.step === 'signed-out' && next.notice === NO_ACCESS_NOTICE) {
          // Not an administrator: the session is closed at once; its sign-out event shows the notice.
          notice.current = NO_ACCESS_NOTICE;
          await supabase.auth.signOut({ scope: 'local' });
          return;
        }
        if (next.step === 'signed-out' && !next.notice && notice.current) next.notice = notice.current;
        notice.current = undefined;
        // Nothing read during a session stays in memory after it.
        if (next.step === 'signed-out') queries.clear();
        setState(next);
      });
    };
    const { data } = supabase.auth.onAuthStateChange((event, session) => {
      if (event === 'PASSWORD_RECOVERY') setRecovery(true);
      if (event !== 'TOKEN_REFRESHED') update(session);
    });
    return () => data.subscription.unsubscribe();
  }, [queries]);

  const signOut = useCallback(async (reason?: string) => {
    notice.current = reason;
    setRecovery(false);
    await supabase.auth.signOut();
  }, []);

  useEffect(() => {
    if (idle && state.step !== 'signed-out' && state.step !== 'loading') void signOut(IDLE_NOTICE);
  }, [idle, state.step, signOut]);

  const value = useMemo(
    () => ({ state, recovery, endRecovery: () => setRecovery(false), signOut }),
    [state, recovery, signOut],
  );
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth(): AuthContextValue {
  const value = useContext(AuthContext);
  if (!value) throw new Error('useAuth outside AuthProvider');
  return value;
}

/** The signed-in administrator (only under RequireAdmin). */
export function useAdmin() {
  const { state } = useAuth();
  if (state.step !== 'ready') throw new Error('useAdmin outside a ready session');
  return state.admin;
}
