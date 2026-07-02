#!/bin/bash
# 🛡️ Hermes Watchdog — Uninstall

echo "🗑️  Uninstalling Hermes Watchdog..."

# Remove binary
sudo rm -f /usr/local/bin/watchdog 2>/dev/null || rm -f ~/.local/bin/watchdog 2>/dev/null
echo "✅ Removed watchdog binary"

# Remove config
rm -rf ~/.watchdog
echo "✅ Removed config directory"

# Remove state
rm -rf ~/.watchdog_state
echo "✅ Removed state directory"

# Remove cron
crontab -l 2>/dev/null | grep -v "watchdog" | crontab -
echo "✅ Removed cron job"

echo ""
echo "👋 Hermes Watchdog has been removed."
echo "    Cài lại bất cứ lúc nào:"
echo "    curl -fsSL https://raw.githubusercontent.com/hanaruka-star/hermes-watchdog/main/install.sh | bash"
