#!/bin/bash
# Quick fix script for common server issues
# Usage: ./fix-server.sh [option]
# Options: restart, rebuild, clean, full

SERVER_USER=${SERVER_USER:-"root"}
SERVER_HOST=${SERVER_HOST:-"85.202.192.68"}
SERVER_PATH=${SERVER_PATH:-"/root/psychotest"}

FIX_TYPE=${1:-restart}

echo "🔧 Fixing server with option: $FIX_TYPE"
echo "📍 Server: $SERVER_USER@$SERVER_HOST"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

case $FIX_TYPE in
  restart)
    echo "♻️  Restarting all services..."
    ssh $SERVER_USER@$SERVER_HOST << 'ENDSSH'
cd /root/psychotest
docker-compose -f docker-compose.prod.yml restart
echo "✅ Services restarted"
docker-compose -f docker-compose.prod.yml ps
ENDSSH
    ;;
    
  rebuild)
    echo "🔨 Rebuilding and restarting..."
    ssh $SERVER_USER@$SERVER_HOST << 'ENDSSH'
cd /root/psychotest
docker-compose -f docker-compose.prod.yml down
docker-compose -f docker-compose.prod.yml pull
docker-compose -f docker-compose.prod.yml up -d --build
echo "⏳ Waiting for services..."
sleep 30
docker-compose -f docker-compose.prod.yml ps
curl -I http://localhost:3000/api/health || echo "⚠️  Health check failed"
ENDSSH
    ;;
    
  clean)
    echo "🧹 Cleaning and rebuilding..."
    ssh $SERVER_USER@$SERVER_HOST << 'ENDSSH'
cd /root/psychotest
docker-compose -f docker-compose.prod.yml down -v
docker system prune -f
docker-compose -f docker-compose.prod.yml pull
docker-compose -f docker-compose.prod.yml up -d --build
echo "⏳ Waiting for services..."
sleep 30
docker-compose -f docker-compose.prod.yml ps
ENDSSH
    ;;
    
  full)
    echo "🚀 Full reset and redeploy..."
    ssh $SERVER_USER@$SERVER_HOST << 'ENDSSH'
cd /root/psychotest

# Backup database first
echo "💾 Backing up database..."
docker-compose -f docker-compose.prod.yml exec -T mysql mysqldump -u root -p${MYSQL_ROOT_PASSWORD} psychotest > backup_$(date +%Y%m%d_%H%M%S).sql || echo "⚠️  Backup failed"

# Stop everything
docker-compose -f docker-compose.prod.yml down -v

# Clean Docker
docker system prune -af --volumes

# Pull latest images
docker-compose -f docker-compose.prod.yml pull

# Start everything
docker-compose -f docker-compose.prod.yml up -d --build

echo "⏳ Waiting for services..."
sleep 40

# Check status
docker-compose -f docker-compose.prod.yml ps

# Test health
curl -I http://localhost:3000/api/health || echo "⚠️  Health check failed"

echo "✅ Full reset complete"
ENDSSH
    ;;
    
  *)
    echo "❌ Unknown option: $FIX_TYPE"
    echo ""
    echo "Usage: ./fix-server.sh [option]"
    echo ""
    echo "Options:"
    echo "  restart  - Restart all services (default, safe)"
    echo "  rebuild  - Pull latest images and rebuild"
    echo "  clean    - Clean Docker cache and rebuild"
    echo "  full     - Full reset with database backup"
    exit 1
    ;;
esac

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Fix complete!"
echo ""
echo "🔍 Check status: ./check-server-errors.sh"
echo "🌐 Test site: https://heartofzha.ru"
