// Public liveness probe for the Edge Functions (no data, no authentication).
Deno.serve(() =>
  Response.json({ status: 'ok', environment: Deno.env.get('KEYZAVIA_ENV') ?? 'development' })
);
