// Edge Runtime entry point: forwards /<function>/... to the worker of that function.
// Each function checks its own caller (JWT, signature or none for public endpoints).

const env = Deno.env.get('KEYZAVIA_ENV') ?? 'development';
if (env === 'production' && Deno.env.get('ALLOW_MOCKS') === 'true') {
  // ADR-008: simulations can never run in production.
  throw new Error('ALLOW_MOCKS must not be enabled in production');
}

const FUNCTION_NAME = /^[a-z][a-z0-9-]{0,62}$/;
const MOCKS_ALLOWED = env !== 'production' && Deno.env.get('ALLOW_MOCKS') === 'true';
const envVars = Object.entries(Deno.env.toObject());

Deno.serve(async (req) => {
  const name = new URL(req.url).pathname.split('/')[1] ?? '';
  // The simulations (mock-*) answer only where they are allowed (ADR-008).
  if (!FUNCTION_NAME.test(name) || name === 'main' || (name.startsWith('mock-') && !MOCKS_ALLOWED)) {
    return Response.json({ error: 'not_found' }, { status: 404 });
  }
  try {
    const worker = await EdgeRuntime.userWorkers.create({
      servicePath: `/home/deno/functions/${name}`,
      memoryLimitMb: 150,
      workerTimeoutMs: 60_000,
      noModuleCache: false,
      envVars,
    });
    return await worker.fetch(req);
  } catch (error) {
    const missing = String(error).includes('could not find an appropriate entrypoint') ||
      String(error).includes('No such file');
    if (missing) return Response.json({ error: 'not_found' }, { status: 404 });
    console.error(`function ${name} failed to start`, error);
    return Response.json({ error: 'internal_error' }, { status: 500 });
  }
});
