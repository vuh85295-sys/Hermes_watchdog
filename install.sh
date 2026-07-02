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
    echo "✅ macOS detected — macOS notification support"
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

# Download watchdog script
echo "📥 Downloading watchdog.sh..."
if command -v curl &>/dev/null; then
    if curl -fsSL "$WATCHDOG_URL" -o "$INSTALL_DIR/watchdog" 2>/dev/null; then
        echo "✅ Installed to: $INSTALL_DIR/watchdog"
    else
        echo "⚠️  Cannot write to $INSTALL_DIR, trying ~/.local/bin..."
        INSTALL_DIR="$HOME/.local/bin"
        mkdir -p "$INSTALL_DIR"
        curl -fsSL "$WATCHDOG_URL" -o "$INSTALL_DIR/watchdog"
        echo "✅ Installed to: $INSTALL_DIR/watchdog"
    fi
else
    echo "❌ curl not found"
    exit 1
fi

chmod +x "$INSTALL_DIR/watchdog"

# Add to PATH if needed
if ! echo "$PATH" | grep -q "$INSTALL_DIR"; then
    echo "⚠️  $INSTALL_DIR chưa có trong PATH."
    echo "   Thêm dòng này vào ~/.zshrc hoặc ~/.bashrc:"
    echo "   export PATH=\"$INSTALL_DIR:\$PATH\""
    echo ""
fi

# Create config with auto-detection
cat > "$CONFIG_DIR/config.sh" << 'CONF'
#!/bin/bash
# 🛡️ Hermes Watchdog Configuration
# Không cần sửa gì — alert tự động qua macOS notification (hoặc log file trên Linux)

# --- ALERT CHANNELS ---

# [TỰ ĐỘNG] 1. macOS Notification (trên macOS — không cần cài đặt)
#          2. Log file (~/.watchdog/alerts.log)
#          3. Terminal echo (khi chạy tay)

# --- OPTIONAL: Telegram (chỉ khi muốn nhận alert trên điện thoại) ---
# Cách lấy:
#   1. Vào @BotFather trên Telegram → /newbot → đặt tên → copy token
#   2. Vào @userinfobot → /start → copy ID của bạn
#   3. Điền 2 dòng dưới đây (bỏ # ở đầu dòng)
# TELEGRAM_BOT_TOKEN="1234567890:ABCdef..."
# TELEGRAM_CHAT_ID="123456789"

# Cấu hình nâng cao (mặc định đã OK)
STATE_DIR="${HOME}/.watchdog_state"
CONF

echo "✅ Created config: $CONFIG_DIR/config.sh"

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
echo "📋 Alert channels đang hoạt động:"

if [[ "$OSTYPE" == "darwin"* ]]; then
    echo "   🖥️  macOS Notification → KHÔNG cần cài đặt gì"
fi
echo "   📄 Log file → ~/.watchdog/alerts.log"
echo ""
echo "📱 Muốn nhận alert trên điện thoại? (optional)"
echo "   Sửa file: nano $CONFIG_DIR/config.sh"
echo "   Bỏ comment 2 dòng TELEGRAM_... và điền token + ID"
echo ""
echo "🧪 Chạy thử: watchdog"
echo ""
