#!/bin/bash
set -e

# 🛡️ Hermes Watchdog — Installation Script
# Chạy: curl -fsSL https://raw.githubusercontent.com/hanaruka-star/hermes-watchdog/main/install.sh | bash

INSTALL_DIR="${INSTALL_DIR:-/usr/local/bin}"
CONFIG_DIR="${HOME}/.watchdog"
WATCHDOG_URL="https://raw.githubusercontent.com/hanaruka-star/hermes-watchdog/main/watchdog.sh"

echo "🛡️  Installing Hermes Watchdog..."
echo ""

# Check OS
if [[ "$OSTYPE" == "darwin"* ]]; then
    echo "✅ macOS detected"
elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
    echo "✅ Linux detected"
else
    echo "❌ Unsupported OS: $OSTYPE"
    exit 1
fi

# Check dependencies
for cmd in bash curl lsof shasum; do
    if ! command -v $cmd &>/dev/null; then
        echo "❌ Missing dependency: $cmd"
        exit 1
    fi
done
echo "✅ All dependencies found"

# Create config directory
mkdir -p "$CONFIG_DIR"
echo "✅ Created config directory: $CONFIG_DIR"

# Download watchdog script
echo "📥 Downloading watchdog.sh..."
if command -v curl &>/dev/null; then
    curl -fsSL "$WATCHDOG_URL" -o "$INSTALL_DIR/watchdog" 2>/dev/null || {
        echo "⚠️  Cannot write to $INSTALL_DIR, trying ~/.local/bin..."
        INSTALL_DIR="$HOME/.local/bin"
        mkdir -p "$INSTALL_DIR"
        curl -fsSL "$WATCHDOG_URL" -o "$INSTALL_DIR/watchdog"
    }
else
    echo "❌ curl not found"
    exit 1
fi

chmod +x "$INSTALL_DIR/watchdog"
echo "✅ Installed to: $INSTALL_DIR/watchdog"

# Setup config
if [ ! -f "$CONFIG_DIR/config.sh" ]; then
    cat > "$CONFIG_DIR/config.sh" << 'CONF'
# 🛡️ Hermes Watchdog Configuration
# Sửa các giá trị dưới đây trước khi chạy

# Telegram alert (bắt buộc để nhận cảnh báo)
# Lấy token từ @BotFather, chat ID từ @userinfobot
TELEGRAM_BOT_TOKEN="CHANGE_ME"
TELEGRAM_CHAT_ID="CHANGE_ME"

# Thư mục lưu baseline hash (mặc định)
STATE_DIR="${HOME}/.watchdog_state"
CONF
    echo "✅ Created config: $CONFIG_DIR/config.sh"
    echo ""
    echo "⚠️  QUAN TRỌNG: Sửa file $CONFIG_DIR/config.sh"
    echo "   Điền TELEGRAM_BOT_TOKEN và TELEGRAM_CHAT_ID vào!"
fi

# Setup cron (chạy mỗi 30 phút)
CRON_JOB="*/30 * * * * . $CONFIG_DIR/config.sh && $INSTALL_DIR/watchdog >/dev/null 2>&1"
if ! crontab -l 2>/dev/null | grep -q "watchdog"; then
    (crontab -l 2>/dev/null; echo "$CRON_JOB") | crontab -
    echo "✅ Cron job added (every 30 minutes)"
else
    echo "⏭️  Cron job already exists"
fi

echo ""
echo "🎉 Hermes Watchdog installed successfully!"
echo ""
echo "📋 Next steps:"
echo "   1. Sửa file: nano $CONFIG_DIR/config.sh"
echo "   2. Điền Telegram bot token + chat ID"
echo "   3. Chạy thử: watchdog"
echo ""
echo "📖 Docs: https://github.com/hanaruka-star/hermes-watchdog"
echo ""
