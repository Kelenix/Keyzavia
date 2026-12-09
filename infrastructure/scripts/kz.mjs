// Local environment commands (INTAKE §20). Run from the repository root through npm:
//   npm run env | up | down | logs [service] | restart | test | reset | wipe | backup | restore <dir>
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '../..');
const BACKUPS = join(ROOT, 'infrastructure/backups');
const [command, ...args] = process.argv.slice(2);

function run(cmd, cmdArgs, { input, capture = false, env } = {}) {
  const result = spawnSync(cmd, cmdArgs, {
    cwd: ROOT,
    input,
    env: { ...process.env, ...env },
    stdio: [input === undefined ? 'inherit' : 'pipe', capture ? 'pipe' : 'inherit', 'inherit'],
    maxBuffer: 1024 * 1024 * 1024,
  });
  if (result.status !== 0) {
    // Never print the database password; long values (the theme schema) are cut.
    const shown = cmdArgs.map((a) =>
      a.startsWith('PGPASSWORD=') ? 'PGPASSWORD=***' : a.length > 80 ? `${a.slice(0, 77)}...` : a);
    console.error(`\n✖ ${cmd} ${shown.join(' ')} (exit ${result.status})`);
    process.exit(result.status ?? 1);
  }
  return result.stdout;
}
const compose = (composeArgs, options) => run('docker', ['compose', ...composeArgs], options);
const envFile = () => {
  if (!existsSync(join(ROOT, '.env'))) {
    console.error('No .env: run "npm run env" first.');
    process.exit(1);
  }
  return Object.fromEntries(
    readFileSync(join(ROOT, '.env'), 'utf8').split(/\r?\n/).filter((l) => /^[A-Z0-9_]+=/.test(l))
      .map((l) => [l.slice(0, l.indexOf('=')), l.slice(l.indexOf('=') + 1)]),
  );
};
/** psql inside the database container, as the superuser (backups, tests). */
const dbExec = (tool, toolArgs, options) =>
  compose(['exec', '-T', '-e', `PGPASSWORD=${envFile().POSTGRES_PASSWORD}`, 'db', tool, '-h', '127.0.0.1', '-U', 'supabase_admin', ...toolArgs], options);
const requireYes = (what) => {
  if (!args.includes('--yes')) {
    console.error(`${what} Add --yes to confirm.`);
    process.exit(1);
  }
};

const commands = {
  env: () => run('node', ['infrastructure/scripts/env/init-env.mjs', ...args]),
  up: () => compose(['up', '-d', '--build', ...args]),
  down: () => compose(['down', ...args]),
  logs: () => compose(['logs', '-f', '--tail', '200', ...args]),
  restart: () => compose(['restart', ...args]),

  // Database tests (pgTAP): each file runs in a transaction that is rolled back.
  test: () => {
    const dir = join(ROOT, 'backend/supabase/tests');
    // The shared theme schema, to check that the database copy is in sync with it.
    const schema = JSON.stringify(JSON.parse(readFileSync(join(ROOT, 'shared/theme-schema/keyboard-theme.schema.json'), 'utf8')));
    let failed = 0;
    for (const file of readdirSync(dir).filter((f) => f.endsWith('.sql')).sort()) {
      const psqlArgs = ['-d', 'postgres', '-X', '-q', '-t', '-A', '-v', 'ON_ERROR_STOP=1', '-v', `theme_schema=${schema}`, '-f', '-'];
      const out = dbExec('psql', psqlArgs, {
        input: readFileSync(join(dir, file)),
        capture: true,
      }).toString();
      const failures = out.split('\n').filter((line) => /^not ok|^# Looks like/.test(line));
      const passes = out.split('\n').filter((line) => /^ok /.test(line)).length;
      console.log(`${failures.length ? '✖' : '✔'} ${file}: ${passes} passed${failures.length ? `, ${failures.length} failed` : ''}`);
      failures.forEach((line) => console.log(`    ${line}`));
      failed += failures.length;
    }
    process.exit(failed ? 1 : 0);
  },

  // Restores the demo data to its initial state (keeps everything else).
  reset: () => compose(['up', '--force-recreate', '--no-deps', 'migrate', 'seed-assets']),

  // Deletes every local volume (database and files).
  wipe: () => {
    requireYes('This deletes the local database and every stored file.');
    compose(['down', '--volumes', '--remove-orphans']);
  },

  backup: () => {
    const stamp = new Date().toISOString().replace(/[:.]/g, '-').slice(0, 19);
    const target = join(BACKUPS, stamp);
    mkdirSync(target, { recursive: true });
    const dump = dbExec('pg_dump', ['-d', 'postgres', '-Fc'], { capture: true });
    const files = compose(['exec', '-T', 'storage', 'tar', '-C', '/var/lib/storage', '-cf', '-', '.'], { capture: true });
    writeFileSync(join(target, 'database.dump'), dump);
    writeFileSync(join(target, 'storage.tar'), files);
    console.log(`Backup written to ${target}`);
  },

  // Replaces the local database and files with a backup, on fresh volumes.
  restore: () => {
    const source = args.find((a) => !a.startsWith('--'));
    if (!source || !existsSync(join(source, 'database.dump'))) {
      console.error('Usage: npm run restore -- <backup directory> --yes');
      process.exit(1);
    }
    requireYes('This replaces the local database and files with the backup.');
    const dump = readFileSync(join(source, 'database.dump'));
    compose(['down', '--volumes', '--remove-orphans']);
    compose(['up', '-d', '--wait', 'db']);
    const result = spawnSync('docker', ['compose', 'exec', '-T', '-e', `PGPASSWORD=${envFile().POSTGRES_PASSWORD}`, 'db',
      'pg_restore', '-h', '127.0.0.1', '-U', 'supabase_admin', '-d', 'postgres', '--clean', '--if-exists'], {
      cwd: ROOT, input: dump, stdio: ['pipe', 'inherit', 'pipe'], maxBuffer: 1024 * 1024 * 1024,
    });
    // Objects created by the image itself already exist: those warnings are expected.
    const errors = result.stderr.toString().split('\n').filter((l) => /error:/i.test(l) && !/already exists|must be owner|cannot drop/i.test(l));
    if (errors.length) console.warn(`pg_restore reported ${errors.length} unexpected error(s):\n${errors.slice(0, 20).join('\n')}`);
    // A dump stores privileges as grants on top of the owner's defaults, but the Supabase image
    // grants everything in public to the API roles when a table is created: that would undo the
    // migrations' revokes (column privileges of profiles, append-only consents). So the API roles
    // lose every privilege in public, then get back exactly those of the backup.
    const script = compose(['exec', '-T', 'db', 'pg_restore', '--schema-only', '--schema=public', '-f', '-'], {
      input: dump, capture: true,
    }).toString();
    const grants = script.split(/\n(?=--\n-- Name: )/).filter((block) => /^-- Name: .*; Type: ACL; Schema: public;/m.test(block));
    const roles = 'anon, authenticated, service_role';
    dbExec('psql', ['-d', 'postgres', '-X', '-q', '-1', '-v', 'ON_ERROR_STOP=1', '-f', '-'], {
      input: [
        `revoke all on all tables in schema public from ${roles};`,
        `revoke all on all sequences in schema public from ${roles};`,
        `revoke all on all functions in schema public from ${roles};`,
        ...grants,
      ].join('\n'),
    });
    compose(['run', '--rm', '--no-deps', '-T', '--entrypoint', 'tar', 'storage', '-C', '/var/lib/storage', '-xf', '-'], {
      input: readFileSync(join(source, 'storage.tar')),
    });
    // Seeds must not overwrite the restored data.
    compose(['up', '-d', '--build'], { env: { DEMO_DATA: 'false' } });
    console.log(`Restored from ${source}`);
  },
};

if (!commands[command]) {
  console.error(`Unknown command "${command ?? ''}". Available: ${Object.keys(commands).join(', ')}`);
  process.exit(1);
}
commands[command]();
