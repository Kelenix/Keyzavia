#!/usr/bin/env bash
# Pulls the images of the given docker compose services before `docker compose up` in CI.
# The Supabase images come from Amazon's public registry (public.ecr.aws), which throttles
# anonymous pulls ("Rate exceeded") from the GitHub runners' shared addresses, all the more
# when two jobs pull the same images at once. One service at a time, retried with a growing
# pause.
set -euo pipefail

export COMPOSE_PARALLEL_LIMIT=1
for attempt in 1 2 3 4 5; do
  if docker compose pull --quiet --ignore-buildable "$@"; then
    exit 0
  fi
  if [ "$attempt" -lt 5 ]; then
    echo "Registre d'images saturé : nouvel essai dans $((attempt * 30)) s." >&2
    sleep $((attempt * 30))
  fi
done
echo "Images toujours refusées par le registre après 5 essais." >&2
exit 1
