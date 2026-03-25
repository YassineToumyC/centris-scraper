#!/bin/bash

echo "══════════════════════════════════════════════════"
echo "🇨🇦 Centris Service Starting"
echo "   Time: $(date -u)"
echo "══════════════════════════════════════════════════"

env | while IFS='=' read -r k v; do
    [[ "$k" == "no_proxy" || "$k" == "_" ]] && continue
    printf 'export %s=%q\n' "$k" "$v"
done > /app/.env_runtime
printenv | grep -v -E "^(no_proxy|_)=" >> /etc/environment

cat > /etc/cron.d/centris <<'CRON'
SHELL=/bin/bash
PATH=/usr/local/bin:/usr/bin:/bin

# Scraper — every hour (incremental: skips already-scraped listings)
0 * * * * root /app/runner.sh >> /app/logs/cron.log 2>&1

CRON

chmod 0644 /etc/cron.d/centris

echo "✅ Cron schedule installed:"
echo "   Every hour  🕷️  Scraper (incremental)"
echo ""

echo "🔌 Testing MongoDB..."
python -c "
from pymongo import MongoClient
import os
c = MongoClient(os.environ['MONGODB_URI'], serverSelectionTimeoutMS=5000)
c.admin.command('ping')
print('  ✅ MongoDB OK')
c.close()
" || echo "  ❌ MongoDB connection failed"

echo ""
echo "🔄 Running initial scrape on startup..."
/app/runner.sh || echo "⚠️  Startup scrape failed — will retry via cron"

echo "══════════════════════════════════════════════════"
echo "✅ Startup complete — cron daemon starting"
echo "══════════════════════════════════════════════════"

exec cron -f
