#!/bin/bash
# Установка TMS (нативный способ) — УЧЕБНЫЙ ПРИМЕР
# ВНИМАНИЕ: не для продакшена без адаптации под вашу среду.
# Требования: Ubuntu/Debian, sudo. .NET Runtime требуется только для НЕ-self-contained сборок.

set -euo pipefail

TMS_USER="tmsusr"
TMS_ROOT="/opt/TMS"
TMS_ARCHIVE="${1:-TMS_version.tar.gz}"  # путь к архиву TMS
PORT="${2:-5000}"

echo "== 1. Проверка архива =="
if [[ ! -f "$TMS_ARCHIVE" ]]; then
  echo "Ошибка: архив $TMS_ARCHIVE не найден. Укажите путь: ./install.sh /path/to/TMS.tar.gz [порт]"
  exit 1
fi

echo "== 2. Создание пользователя и каталогов =="
id -u "$TMS_USER" &>/dev/null || useradd --system --home "$TMS_ROOT" --shell /usr/sbin/nologin "$TMS_USER"
mkdir -p "$TMS_ROOT/www" "$TMS_ROOT/TmsFileStorage" "$TMS_ROOT/ServiceWebHostTMS"

echo "== 3. Распаковка архива =="
tar -xzf "$TMS_ARCHIVE" -C "$TMS_ROOT/www"

echo "== 4. Права =="
chown -R "$TMS_USER:$TMS_USER" "$TMS_ROOT"

echo "== 5. Определение способа запуска =="
# Self-contained сборка (по руководству 2.1.2): .NET не нужен, запускаем бинарь напрямую.
# Обычная сборка: нужен dotnet runtime, путь к которому определяем через command -v.
EXEC_START=""
if [[ -x "$TMS_ROOT/www/TMS.WebUI" ]]; then
  EXEC_START="$TMS_ROOT/www/TMS.WebUI --server.urls=http://0.0.0.0:${PORT}"
  echo "Найдена self-contained сборка (TMS.WebUI), .NET не требуется."
else
  DOTNET_BIN="$(command -v dotnet || true)"
  if [[ -z "$DOTNET_BIN" && -x /usr/share/dotnet/dotnet ]]; then
    DOTNET_BIN="/usr/share/dotnet/dotnet"
  fi
  if [[ -z "$DOTNET_BIN" ]]; then
    echo "Ошибка: TMS.WebUI.dll без dotnet runtime. Установите .NET 10:"
    echo "  https://dotnet.microsoft.com/download/dotnet/10.0"
    exit 1
  fi
  if [[ ! -f "$TMS_ROOT/www/TMS.WebUI.dll" ]]; then
    echo "Ошибка: в архиве нет ни TMS.WebUI, ни TMS.WebUI.dll. Проверьте состав архива."
    exit 1
  fi
  EXEC_START="$DOTNET_BIN $TMS_ROOT/www/TMS.WebUI.dll --server.urls=http://0.0.0.0:${PORT}"
  echo "Используется runtime: $DOTNET_BIN"
fi

echo "== 6. systemd-юнит =="
cat > /etc/systemd/system/tmsapp.service <<EOF
[Unit]
Description=TMS Application
After=network.target

[Service]
WorkingDirectory=$TMS_ROOT/www
ExecStart=$EXEC_START
Restart=always
RestartSec=10
KillSignal=SIGINT
SyslogIdentifier=tmsapp
User=$TMS_USER
Environment=DOTNET_PRINT_TELEMETRY_MESSAGE=false

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now tmsapp

echo "== 7. Health-check =="
for i in $(seq 1 12); do
  CODE=$(curl -s -o /dev/null -w "%{http_code}" --max-time 10 "http://localhost:${PORT}/" || true)
  if [[ "$CODE" == "200" || "$CODE" == "302" ]]; then
    echo "TMS отвечает (HTTP $CODE). Установка завершена."
    echo "Веб-интерфейс: http://<IP>:${PORT}"
    exit 0
  fi
  echo "Попытка $i: HTTP $CODE, ждём 5 сек..."
  sleep 5
done

echo "Предупреждение: служба запущена, но не отвечает. Смотрите: journalctl -u tmsapp -n 100"
exit 0
