// The caller's rights in force and their signed copy for the keyboard (ADR-044). The app asks at
// start-up and after a rewarded video, then hands the token to the keyboard.
//
// POST /functions/v1/entitlements with the user's access token.
// 200 {rights: [{scope, kind?, slug?, source, until}], token}
import { callerId, fail, userRights } from '../_shared/server.ts';

Deno.serve(async (req) => {
  if (req.method !== 'POST') return fail(405, 'method_not_allowed');
  const userId = await callerId(req);
  if (!userId) return fail(401, 'unauthorized');
  try {
    return Response.json(await userRights(userId));
  } catch (error) {
    console.error('entitlements failed', String(error));
    return fail(500, 'internal_error');
  }
});
