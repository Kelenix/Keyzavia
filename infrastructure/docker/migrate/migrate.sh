#!/bin/sh
# Applies each SQL migration once (tracked in supabase_migrations.schema_migrations, the table the
# Supabase CLI uses), then the seeds, then asks PostgREST to reload its schema cache.
# Default settings always run; demo seeds only when DEMO_DATA=true, which production refuses.
set -eu

export PGHOST=db PGPORT=5432 PGUSER=postgres PGDATABASE=postgres PGPASSWORD="$POSTGRES_PASSWORD"
PSQL="psql -X -q -v ON_ERROR_STOP=1"

if [ "${KEYZAVIA_ENV:-development}" = "production" ] && [ "${DEMO_DATA:-false}" = "true" ]; then
  echo "migrate: DEMO_DATA must not be enabled in production" >&2
  exit 1
fi

$PSQL <<'SQL'
create schema if not exists supabase_migrations;
create table if not exists supabase_migrations.schema_migrations (
  version text primary key,
  statements text[],
  name text
);
SQL

for file in /supabase/migrations/*.sql; do
  base=$(basename "$file" .sql)
  version=${base%%_*}
  name=${base#*_}
  applied=$($PSQL -At -c "select 1 from supabase_migrations.schema_migrations where version = '$version'")
  if [ -z "$applied" ]; then
    echo "migrate: applying $base"
    $PSQL -1 -f "$file" \
      -c "insert into supabase_migrations.schema_migrations (version, name) values ('$version', '$name')"
  fi
done

echo "migrate: settings"
$PSQL -1 -f /supabase/seed/00_settings.sql

if [ "${DEMO_DATA:-false}" = "true" ]; then
  for file in /supabase/seed/10_catalog.sql /supabase/seed/20_users.sql /supabase/seed/30_activity.sql; do
    echo "migrate: demo seed $(basename "$file")"
    $PSQL -1 -v admin_password="$ADMIN_SEED_PASSWORD" -f "$file"
  done
fi

$PSQL -c "notify pgrst, 'reload schema'"
echo "migrate: done"
