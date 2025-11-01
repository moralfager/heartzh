#!/bin/bash
# Script to check server errors after deployment
# Usage: ./check-server-errors.sh

SERVER_USER=${SERVER_USER:-"root"}
SERVER_HOST=${SERVER_HOST:-"85.202.192.68"}
SERVER_PATH=${SERVER_PATH:-"/root/psychotest"}

echo "🔍 Checking server errors..."
echo "📍 Server: $SERVER_USER@$SERVER_HOST"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

ssh $SERVER_USER@$SERVER_HOST << 'ENDSSH'
set +e  # Don't exit on errors, we want to see all issues

cd /root/psychotest

echo "1️⃣  DOCKER CONTAINERS STATUS"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
docker-compose -f docker-compose.prod.yml ps
echo ""

echo "2️⃣  APPLICATION LOGS (Last 50 lines)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
docker-compose -f docker-compose.prod.yml logs --tail=50 psychotest
echo ""

echo "3️⃣  NGINX LOGS (Last 30 lines)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
docker-compose -f docker-compose.prod.yml logs --tail=30 nginx
echo ""

echo "4️⃣  DATABASE LOGS (Last 30 lines)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
docker-compose -f docker-compose.prod.yml logs --tail=30 mysql
echo ""

echo "5️⃣  WATCHTOWER LOGS (Last 30 lines - для проверки deploy)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
docker-compose -f docker-compose.prod.yml logs --tail=30 watchtower
echo ""

echo "6️⃣  CONTAINER HEALTH STATUS"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Application container:"
docker inspect workspace-psychotest-1 2>/dev/null | grep -A 10 "Health" || echo "No health info or container not found"
echo ""
echo "MySQL container:"
docker inspect workspace-mysql-1 2>/dev/null | grep -A 10 "Health" || echo "No health info or container not found"
echo ""

echo "7️⃣  DISK SPACE"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
df -h
echo ""

echo "8️⃣  MEMORY USAGE"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
free -h
echo ""

echo "9️⃣  TESTING HEALTH ENDPOINT"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
curl -I http://localhost:3000/api/health 2>&1 || echo "❌ Health endpoint not responding"
echo ""

echo "🔟 CHECKING .env.production"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if [ -f .env.production ]; then
    echo "✅ .env.production exists"
    echo "Environment variables set:"
    grep -v "PASSWORD\|SECRET\|KEY" .env.production | grep "=" || echo "No non-sensitive vars to show"
else
    echo "❌ .env.production NOT FOUND!"
fi
echo ""

echo "1️⃣1️⃣  RECENT DOCKER EVENTS (Last 20)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
docker events --since '5m' --until '0m' 2>&1 | tail -20 || echo "No recent events"
echo ""

echo "1️⃣2️⃣  NETWORK CONNECTIVITY"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Testing ports:"
netstat -tlnp | grep -E ":(80|443|3000|3306)" || echo "No services listening on expected ports"
echo ""

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Diagnostic complete!"
echo ""
echo "📋 QUICK FIXES:"
echo "   Restart all services:"
echo "   docker-compose -f docker-compose.prod.yml restart"
echo ""
echo "   Restart specific service:"
echo "   docker-compose -f docker-compose.prod.yml restart psychotest"
echo ""
echo "   View live logs:"
echo "   docker-compose -f docker-compose.prod.yml logs -f psychotest"
echo ""
echo "   Rebuild and restart:"
echo "   docker-compose -f docker-compose.prod.yml up -d --build --force-recreate"

ENDSSH

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Diagnostic finished!"
