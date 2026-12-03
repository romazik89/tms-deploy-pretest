#!/bin/bash
# Откат TMS (нативный способ) — УЧЕБНЫЙ ПРИМЕР
# Возвращает предыдущую версию веб-интерфейса из архива и перезапускает службу.
# Использование: ./rollback.sh /path/to/TMS_prev.tar.gz [порт]

set -euo pipefail

TMS_USER="tmsusr"
TMS_ROOT="/opt/TMS"
PREV_ARCHIVE="${1:-}"
PORT="${2:-5000}"

if [[ -z "$PREV_ARCHIVE" || ! -f "$PREV_ARCHIVE" ]]; then
  echo "Ошибка: укажите архив предыдущей версии: ./rollback.sh /path/to/TMS_prev.tar.gz [порт]"
  exit 1
fi

echo "== 1. Остановка службы =="
systemctl stop tmsapp

echo "== 2. Резервная копия текущей версии =="
BACKUP_DIR="$TMS_ROOT/www.backup.$(date +%Y%m%d_%H%M%S)"
mv "$TMS_ROOT/www" "$BACKUP_DIR"
echo "Текущая версия сохранена: $BACKUP_DIR"

echo "== 3. Распаковка предыдущей версии =="
mkdir -p "$TMS_ROOT/www"
tar -xzf "$PREV_ARCHIVE" -C "$TMS_ROOT/www"
chown -R "$TMS_USER:$TMS_USER" "$TMS_ROOT/www"

echo "== 4. Запуск службы =="
systemctl start tmsapp

echo "== 5. Health-check =="
for i in $(seq 1 12); do
  CODE=$(curl -s -o /dev/null -w "%{http_code}" --max-time 10 "http://localhost:${PORT}/" || true)
  if [[ "$CODE" == "200" || "$CODE" == "302" ]]; then
    echo "TMS отвечает (HTTP $CODE). Откат выполнен."
    exit 0
  fi
  echo "Попытка $i: HTTP $CODE, ждём 5 сек..."
  sleep 5
done

echo "Ошибка: служба не поднялась после отката. Смотрите: journalctl -u tmsapp -n 100"
exit 1
