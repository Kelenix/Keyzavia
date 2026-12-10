#!/bin/bash
# Sauvegarde de nuit du backend Keyzavia (/opt/keyzavia), dans /opt/backups/keyzavia : toute la
# base (comptes et données), gardée 14 jours, et les fichiers du stockage, gardés 7 jours.
set -euo pipefail
dir=/opt/backups/keyzavia
mkdir -p -m 700 "$dir"
day=$(date +%F)
docker exec keyzavia-db-1 pg_dump -U supabase_admin -d postgres --clean --if-exists | gzip > "$dir/base-$day.sql.gz.tmp"
mv "$dir/base-$day.sql.gz.tmp" "$dir/base-$day.sql.gz"
tar czf "$dir/fichiers-$day.tar.gz.tmp" -C "$(docker volume inspect -f '{{.Mountpoint}}' keyzavia_storage_data)" .
mv "$dir/fichiers-$day.tar.gz.tmp" "$dir/fichiers-$day.tar.gz"
find "$dir" -name 'base-*.sql.gz' -mtime +14 -delete
find "$dir" -name 'fichiers-*.tar.gz' -mtime +7 -delete
