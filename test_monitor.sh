#!/usr/bin/env bash

set -e

PROC_NAME="test-monitoring"
MON_URL="https://test.com/monitoring/test/api"

SCRIPT_PATH="/usr/local/bin/test_monitor.sh"
SERVICE_PATH="/etc/systemd/system/test-monitor.service"
TIMER_PATH="/etc/systemd/system/test-monitor.timer"
LOG_FILE="/var/log/monitoring.log"

echo "Installing test monitor..."

# --- Проверка root ---
if [[ "$EUID" -ne 0 ]]; then
    echo "[ERROR] Run this script as root"
    exit 1
fi

# --- Скрипт мониторинга ---
cat > "$SCRIPT_PATH" << 'EOF'
#!/usr/bin/env bash

PROC_NAME="test-monitoring"
MON_URL="https://test.com/monitoring/test/api"
LOG_FILE="/var/log/monitoring.log"
STATE_FILE="/run/test_monitor.pid"

timestamp() {
    date '+%Y-%m-%d %H:%M:%S'
}

current_pid="$(pgrep -xo "$PROC_NAME" 2>/dev/null || true)"

if [[ -z "$current_pid" ]]; then
    exit 0
fi

if [[ -f "$STATE_FILE" ]]; then
    prev_pid="$(cat "$STATE_FILE" 2>/dev/null || true)"
    if [[ -n "$prev_pid" && "$prev_pid" != "$current_pid" ]]; then
        echo "$(timestamp) [INFO] Process '$PROC_NAME' restarted: old PID=$prev_pid, new PID=$current_pid" >> "$LOG_FILE"
    fi
fi

echo "$current_pid" > "$STATE_FILE"

if ! curl -sS --fail --max-time 5 -o /dev/null "$MON_URL"; then
    echo "$(timestamp) [ERROR] Monitoring server unavailable (URL=$MON_URL)" >> "$LOG_FILE"
fi
EOF

chmod +x "$SCRIPT_PATH"

# --- systemd service ---
cat > "$SERVICE_PATH" << EOF
[Unit]
Description=Monitor process $PROC_NAME

[Service]
Type=oneshot
ExecStart=$SCRIPT_PATH
User=root
Group=root
EOF

# --- systemd timer ---
cat > "$TIMER_PATH" << EOF
[Unit]
Description=Run test-monitor every minute

[Timer]
OnBootSec=1min
OnUnitActiveSec=1min
Unit=test-monitor.service

[Install]
WantedBy=timers.target
EOF

# --- systemd reload + enable ---
systemctl daemon-reload
systemctl enable --now test-monitor.timer

# --- лог ---
touch "$LOG_FILE"
chmod 644 "$LOG_FILE"

echo "Installed successfully"
echo "Monitoring started"
echo "Logs: $LOG_FILE"
echo "Timer status: systemctl status test-monitor.timer"
