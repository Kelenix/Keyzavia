// Deletes the caller's account and the data attached to it (RGPD art. 17, ADR-054), from the app
// (Profil › Compte) or from the public web page once the e-mail code is checked. Purchases and
// subscriptions stay recorded without anyone attached: Google Play can restore them later.
// An administrator's account is managed from the back-office, never from here.
//
// POST /functions/v1/account-delete with the user's access token.
// 200 {deleted: true} · 401 not signed in · 403 administrator · 500 temporary failure: a new
// attempt finishes the job.
import { callerId, fail, rest, rpc, SERVICE_HEADERS, SUPABASE_URL } from '../_shared/server.ts';

Deno.serve(async (req) => {
  if (req.method !== 'POST') return fail(405, 'method_not_allowed');
  const userId = await callerId(req);
  if (!userId) return fail(401, 'unauthorized');
  try {
    const admins = await rest<unknown[]>(`administrators?user_id=eq.${userId}&select=user_id`);
    if (admins.length) return fail(403, 'administrator_account');
    await rpc('account_delete_data', { p_user: userId });
    const res = await fetch(`${SUPABASE_URL}/auth/v1/admin/users/${userId}`, {
      method: 'DELETE',
      headers: SERVICE_HEADERS,
    });
    if (!res.ok) throw new Error(`auth ${res.status}`);
    return Response.json({ deleted: true });
  } catch (error) {
    console.error('account-delete failed', String(error));
    return fail(500, 'internal_error');
  }
});
