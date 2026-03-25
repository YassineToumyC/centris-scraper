#!/bin/bash
# Run scraper with PID lock (prevents overlapping runs)
set -uo pipefail

# Source env vars written with proper quoting by entrypoint.sh
# shellcheck disable=SC1091
source /app/.env_runtime 2>/dev/null || source /etc/environment 2>/dev/null || true

TIMESTAMP=$(date -u +"%Y-%m-%d_%H-%M-%S")
LOGFILE="/app/logs/scraper_${TIMESTAMP}.log"
PIDFILE="/tmp/scraper.pid"

echo "══════════════════════════════════════════════════"
echo "🚀 [$TIMESTAMP] Starting: scraper"
echo "══════════════════════════════════════════════════"

# Prevent overlapping runs
if [ -f "$PIDFILE" ] && kill -0 "$(cat $PIDFILE)" 2>/dev/null; then
    echo "⚠️  scraper already running (PID $(cat $PIDFILE)) — skip"
    exit 0
fi

echo $$ > "$PIDFILE"
cd /app

python -u centris_scraper.py 2>&1 | tee "$LOGFILE"
EXIT_CODE=$?

rm -f "$PIDFILE"

[ $EXIT_CODE -eq 0 ] && echo "✅ scraper done ($(date -u))" || echo "❌ scraper failed (exit ${EXIT_CODE})"

# Rotate logs older than 30 days
find /app/logs -name "scraper_*.log" -mtime +30 -delete 2>/dev/null || true

exit $EXIT_CODE
