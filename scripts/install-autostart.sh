#!/bin/bash
set -euo pipefail

NAME="ai-card"
WRAPPER_PATH="$HOME/.config/quickshell/ai-card/scripts/ai-card-wrapper.sh"
SERVICE_FILE="$HOME/.config/systemd/user/$NAME.service"

cat > "$SERVICE_FILE" <<EOF
[Unit]
Description=Quickshell widget: $NAME
After=graphical-session.target
PartOf=graphical-session.target

[Service]
Type=simple
ExecStart=$WRAPPER_PATH
Restart=on-failure
RestartSec=2

[Install]
WantedBy=graphical-session.target
EOF

chmod +x "$WRAPPER_PATH"
systemctl --user daemon-reload
systemctl --user enable --now "$NAME.service"

echo "Installed and started $NAME.service"
echo "Check status: systemctl --user status $NAME"
echo "View logs: journalctl --user -u $NAME -f"