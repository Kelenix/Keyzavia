import react from '@vitejs/plugin-react';
import { loadEnv, type Plugin } from 'vite';
import { defineConfig } from 'vitest/config';

/**
 * The Docker image serves /config.js from its environment (nginx/default.conf.template). The
 * development server serves the same file from the repository's .env (public values only).
 */
function devConfig(): Plugin {
  const env = loadEnv('development', '..', '');
  const script = `window.__KEYZAVIA__=${JSON.stringify({
    supabaseUrl: env.PUBLIC_URL || 'http://localhost:8000',
    anonKey: env.ANON_KEY,
  })};`;
  return {
    name: 'keyzavia-dev-config',
    configureServer(server) {
      server.middlewares.use('/config.js', (_req, res) => {
        res.setHeader('Content-Type', 'text/javascript');
        res.end(script);
      });
    },
  };
}

export default defineConfig({
  plugins: [react(), devConfig()],
  // Fonts and logos come from the rest of the repository (mobile/assets, assets/branding).
  server: { port: 3001, strictPort: true, fs: { allow: ['..'] } },
  test: { include: ['tests/**/*.test.ts'] },
});
