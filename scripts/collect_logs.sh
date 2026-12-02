#!/usr/bin/env bash
# Collect a container's logs, archive them with a UTC timestamp, upload to the private S3 bucket.
# Config comes from /etc/fieldnote.env (BUCKET, REGION, CONTAINER); any value can be overridden by env vars.
# Usage: sudo /opt/ops/collect_logs.sh [container-name]
set -euo pipefail
export PATH="$PATH:/snap/bin"

[ -f /etc/fieldnote.env ] && . /etc/fieldnote.env
CONTAINER="${1:-${CONTAINER:-web}}"
: "${BUCKET:?BUCKET is not set}"
: "${REGION:?REGION is not set}"

log() { echo "[$(date -u +%FT%TZ)] $*"; }

docker inspect "$CONTAINER" >/dev/null 2>&1 || { log "ERROR: container '$CONTAINER' not found"; exit 1; }

ts="$(date -u +%Y%m%dT%H%M%SZ)"
archive="/tmp/${CONTAINER}-logs-$(hostname)-${ts}.tar.gz"
work="$(mktemp -d)"
trap 'rm -rf "$work" "$archive"' EXIT

log "Collecting logs from '$CONTAINER'"
docker logs --timestamps "$CONTAINER" > "$work/${CONTAINER}.log" 2>&1
docker inspect "$CONTAINER" > "$work/inspect.json"
docker ps -a --filter "name=$CONTAINER" > "$work/ps.txt"

tar -czf "$archive" -C "$work" .
key="logs/$(date -u +%Y/%m/%d)/$(basename "$archive")"

log "Uploading to s3://$BUCKET/$key"
aws s3 cp "$archive" "s3://$BUCKET/$key" --region "$REGION" --sse AES256 --only-show-errors
log "Done ($(du -h "$archive" | cut -f1))"
