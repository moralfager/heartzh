# 🔧 Руководство по устранению проблем сервера

## Сервер упал после deploy on push? Следуйте этому руководству!

---

## 🚀 Быстрый старт

### 1. Проверить ошибки
```bash
./check-server-errors.sh
```

Этот скрипт покажет:
- ✅ Статус всех Docker контейнеров
- 📋 Логи приложения
- 🌐 Логи Nginx
- 💾 Логи базы данных
- 🔄 Логи Watchtower (auto-deploy)
- 💻 Использование ресурсов (диск, память)
- 🏥 Health checks

### 2. Быстрое исправление
```bash
# Простой рестарт (безопасно)
./fix-server.sh restart

# Пересборка с обновлением образов
./fix-server.sh rebuild

# Полная очистка и пересборка
./fix-server.sh clean

# Полный сброс с бэкапом БД
./fix-server.sh full
```

---

## 🔍 Ручная диагностика

### Подключиться к серверу
```bash
ssh root@85.202.192.68
cd /root/psychotest
```

### Проверить статус контейнеров
```bash
docker-compose -f docker-compose.prod.yml ps
```

**Что искать:**
- ❌ Контейнеры с статусом "Exit" или "Restarting"
- ⚠️ Unhealthy контейнеры

### Посмотреть логи приложения
```bash
# Последние 100 строк
docker-compose -f docker-compose.prod.yml logs --tail=100 psychotest

# Следить за логами в реальном времени
docker-compose -f docker-compose.prod.yml logs -f psychotest
```

### Посмотреть логи базы данных
```bash
docker-compose -f docker-compose.prod.yml logs --tail=100 mysql
```

### Посмотреть логи Nginx
```bash
docker-compose -f docker-compose.prod.yml logs --tail=100 nginx
```

### Посмотреть логи Watchtower (deploy on push)
```bash
docker-compose -f docker-compose.prod.yml logs --tail=100 watchtower
```

---

## ❗ Типичные проблемы и решения

### 1. Контейнер приложения падает (Exit/Restarting)

**Причины:**
- Ошибка в коде
- Неправильная конфигурация
- Нет подключения к БД
- Не хватает памяти

**Решение:**
```bash
# Смотрим логи
docker-compose -f docker-compose.prod.yml logs psychotest

# Проверяем .env.production
cat .env.production

# Проверяем подключение к БД
docker-compose -f docker-compose.prod.yml exec psychotest npm run prisma:generate
docker-compose -f docker-compose.prod.yml exec mysql mysql -u psychotest -p -e "SHOW DATABASES;"
```

### 2. База данных не стартует

**Причины:**
- Недостаточно места на диске
- Corrupted data
- Неправильный пароль

**Решение:**
```bash
# Проверить место
df -h

# Проверить логи MySQL
docker-compose -f docker-compose.prod.yml logs mysql

# Если нужно - удалить и пересоздать
docker-compose -f docker-compose.prod.yml down -v
docker-compose -f docker-compose.prod.yml up -d mysql
```

### 3. Nginx не отвечает (502 Bad Gateway)

**Причины:**
- Приложение не запущено
- Приложение не слушает порт 3000
- Неправильная конфигурация Nginx

**Решение:**
```bash
# Проверить приложение
curl http://localhost:3000/api/health

# Проверить конфигурацию Nginx
docker-compose -f docker-compose.prod.yml exec nginx nginx -t

# Перезапустить Nginx
docker-compose -f docker-compose.prod.yml restart nginx
```

### 4. Watchtower не обновляет образ

**Причины:**
- GitHub Actions не собрал образ
- Нет доступа к registry
- Неправильный тег образа

**Решение:**
```bash
# Проверить логи Watchtower
docker-compose -f docker-compose.prod.yml logs watchtower

# Вручную обновить образ
docker-compose -f docker-compose.prod.yml pull psychotest
docker-compose -f docker-compose.prod.yml up -d psychotest

# Проверить какой образ используется
docker images | grep psychotest
```

### 5. Не хватает памяти

**Причины:**
- Слишком много контейнеров
- Утечка памяти в приложении
- Недостаточно RAM на сервере

**Решение:**
```bash
# Проверить использование памяти
free -h
docker stats --no-stream

# Очистить неиспользуемые образы
docker system prune -a

# Рестарт контейнеров
docker-compose -f docker-compose.prod.yml restart
```

### 6. Не хватает места на диске

**Решение:**
```bash
# Проверить место
df -h

# Очистить Docker
docker system prune -a --volumes

# Очистить логи
sudo truncate -s 0 /var/lib/docker/containers/*/*-json.log

# Удалить старые образы
docker image prune -a
```

---

## 🔄 Процесс Deploy on Push

### Как это работает:
1. Вы делаете `git push` в main/master
2. GitHub Actions собирает Docker образ
3. GitHub Actions пушит образ в registry (ghcr.io)
4. Watchtower на сервере каждые 5 минут проверяет новые образы
5. Watchtower скачивает новый образ и перезапускает контейнер

### Проверить статус GitHub Actions:
```bash
# В локальном репозитории
gh workflow list
gh run list --limit 5
gh run view [run-id] --log
```

### Если deploy не происходит:
```bash
# Проверить логи Watchtower
ssh root@85.202.192.68 "cd /root/psychotest && docker-compose -f docker-compose.prod.yml logs watchtower"

# Вручную обновить
ssh root@85.202.192.68 "cd /root/psychotest && docker-compose -f docker-compose.prod.yml pull && docker-compose -f docker-compose.prod.yml up -d"
```

---

## 🏥 Health Checks

### Проверить health endpoints:
```bash
# На сервере
curl http://localhost:3000/api/health

# Снаружи
curl https://heartofzha.ru/api/health
```

### Проверить здоровье контейнеров:
```bash
docker inspect workspace-psychotest-1 | grep -A 20 "Health"
docker inspect workspace-mysql-1 | grep -A 20 "Health"
```

---

## 📊 Мониторинг

### Живые логи всех сервисов:
```bash
ssh root@85.202.192.68 "cd /root/psychotest && docker-compose -f docker-compose.prod.yml logs -f"
```

### Только приложение:
```bash
ssh root@85.202.192.68 "cd /root/psychotest && docker-compose -f docker-compose.prod.yml logs -f psychotest"
```

### Статистика контейнеров:
```bash
ssh root@85.202.192.68 "docker stats"
```

---

## 🆘 Экстренное восстановление

### Если ничего не помогает:

#### 1. Полный рестарт с бэкапом
```bash
./fix-server.sh full
```

#### 2. Ручной процесс
```bash
ssh root@85.202.192.68

cd /root/psychotest

# Бэкап БД
docker-compose -f docker-compose.prod.yml exec mysql mysqldump -u root -p psychotest > backup.sql

# Остановить все
docker-compose -f docker-compose.prod.yml down -v

# Очистить Docker
docker system prune -af --volumes

# Запустить заново
docker-compose -f docker-compose.prod.yml up -d

# Подождать
sleep 40

# Проверить
docker-compose -f docker-compose.prod.yml ps
curl http://localhost:3000/api/health
```

---

## 📞 Полезные команды

### Перезапуск конкретного сервиса
```bash
docker-compose -f docker-compose.prod.yml restart psychotest
docker-compose -f docker-compose.prod.yml restart mysql
docker-compose -f docker-compose.prod.yml restart nginx
```

### Посмотреть переменные окружения
```bash
docker-compose -f docker-compose.prod.yml exec psychotest env
```

### Войти в контейнер
```bash
docker-compose -f docker-compose.prod.yml exec psychotest sh
docker-compose -f docker-compose.prod.yml exec mysql bash
```

### Проверить сеть
```bash
docker network ls
docker network inspect workspace_default
```

### Обновить образы вручную
```bash
docker-compose -f docker-compose.prod.yml pull
docker-compose -f docker-compose.prod.yml up -d
```

---

## 📝 Checklist после исправления

- [ ] Все контейнеры запущены: `docker-compose ps`
- [ ] Health check работает: `curl http://localhost:3000/api/health`
- [ ] Сайт открывается: `https://heartofzha.ru`
- [ ] Тесты работают: `https://heartofzha.ru/tests`
- [ ] Админ панель доступна: `https://heartofzha.ru/admin`
- [ ] Нет ошибок в логах: `docker-compose logs --tail=50`
- [ ] Watchtower работает: `docker-compose logs watchtower`

---

## 🔗 Связанные файлы

- `check-server-errors.sh` - Скрипт диагностики
- `fix-server.sh` - Скрипт быстрого исправления
- `docker-compose.prod.yml` - Конфигурация production
- `.env.production` - Переменные окружения
- `DEPLOYMENT-CHECKLIST.md` - Чеклист деплоя

---

## 💡 Советы

1. **Всегда смотрите логи первым делом**: `./check-server-errors.sh`
2. **Не паникуйте**: В 90% случаев помогает простой рестарт
3. **Делайте бэкапы БД**: Перед серьезными изменениями
4. **Проверяйте GitHub Actions**: Часто проблема в сборке
5. **Мониторьте ресурсы**: `df -h` и `free -h`
6. **Watchtower обновляет каждые 5 минут**: Подождите после push
7. **Сохраняйте логи**: Перед очисткой скопируйте важные логи

---

## 🎯 Быстрая справка команд

```bash
# Диагностика
./check-server-errors.sh

# Быстрое исправление
./fix-server.sh restart      # Рестарт
./fix-server.sh rebuild      # Пересборка
./fix-server.sh clean        # Очистка
./fix-server.sh full         # Полный reset

# Подключение к серверу
ssh root@85.202.192.68

# На сервере
cd /root/psychotest
docker-compose -f docker-compose.prod.yml ps          # Статус
docker-compose -f docker-compose.prod.yml logs -f     # Логи
docker-compose -f docker-compose.prod.yml restart     # Рестарт
docker-compose -f docker-compose.prod.yml pull        # Обновить
```

---

Удачи! 🚀
