#!/bin/bash
set -euo pipefail

NAME="ai-card"

systemctl --user disable --now "$NAME.service" 2>/dev/null || true
rm -f "$HOME/.config/systemd/user/$NAME.service"
systemctl --user daemon-reload

echo "Uninstalled $NAME.service"