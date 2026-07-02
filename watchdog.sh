#!/bin/bash
# ═══════════════════════════════════════════════════════════════
# 🛡️ HERMES WATCHDOG — Security Monitor for Indie Developers
# ═══════════════════════════════════════════════════════════════
# Phát hiện: Outbound network lạ | NPM supply chain attack
#            File .env thay đổi | Git remote lạ
#            MCP server integrity | SSH key thay đổi
#            .cursorrules injection
#
# Chạy: bash watchdog.sh
# Silent khi OK — Alert qua Telegram khi có bất thường
# ═══════════════════════════════════════════════════════════════

VERSION="1.0.0"

# ─── CẤU HÌNH ──────────────────────────────────────────────
# Có thể sửa trực tiếp hoặc export env

# Kênh cảnh báo (mặc định: tự động)
#   "notification" — macOS notification (0 setup)
#   "telegram"     — Telegram alert (cần token + chat ID)
#   "all"          — Cả hai
#   "log"          — Chỉ ghi file log
ALERT_CHANNEL="${ALERT_CHANNEL:-auto}"

# Telegram (chỉ cần nếu chọn "telegram" hoặc "all")
TELEGRAM_BOT_TOKEN="${TELEGRAM_BOT_TOKEN:-}"
TELEGRAM_CHAT_ID="${TELEGRAM_CHAT_ID:-}"

# Thư mục lưu baseline hash
STATE_DIR="${STATE_DIR:-$HOME/.watchdog_state}"

# ─── TỰ ĐỘNG PHÁT HIỆN ──────────────────────────────────────
if [ "$ALERT_CHANNEL" = "auto" ]; then
    if [[ "$OSTYPE" == "darwin"* ]]; then
        ALERT_CHANNEL="notification"  # Mac: không cần setup gì
    else
        ALERT_CHANNEL="log"           # Linux: ghi file, người dùng tự chọn kênh
    fi
fi

# ─── KHÔNG CẦN SỬA PHÍA DƯỚI ─────────────────────────────────
mkdir -p "$STATE_DIR"

alert() {
    local msg="$1"
    local log_file="$HOME/.watchdog/alerts.log"
    
    # Luôn ghi log
    mkdir -p "$HOME/.watchdog"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $msg" >> "$log_file"
    
    # Gửi theo kênh đã chọn
    case "$ALERT_CHANNEL" in
        notification)
            # macOS notification — 0 setup
            if [[ "$OSTYPE" == "darwin"* ]]; then
                osascript -e "display notification \"$msg\" with title \"🛡️ Hermes Watchdog\" sound name \"default\"" 2>/dev/null
            fi
            ;;
        telegram)
            if [ -n "$TELEGRAM_BOT_TOKEN" ] && [ -n "$TELEGRAM_CHAT_ID" ]; then
                curl -s -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
                    -d "chat_id=${TELEGRAM_CHAT_ID}" \
                    -d "text=${msg}" \
                    -d "parse_mode=Markdown" >/dev/null 2>&1
            fi
            ;;
        all)
            # Notification + Telegram
            if [[ "$OSTYPE" == "darwin"* ]]; then
                osascript -e "display notification \"$msg\" with title \"🛡️ Hermes Watchdog\" sound name \"default\"" 2>/dev/null
            fi
            if [ -n "$TELEGRAM_BOT_TOKEN" ] && [ -n "$TELEGRAM_CHAT_ID" ]; then
                curl -s -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
                    -d "chat_id=${TELEGRAM_CHAT_ID}" \
                    -d "text=${msg}" \
                    -d "parse_mode=Markdown" >/dev/null 2>&1
            fi
            ;;
        log)
            # Chỉ ghi log (mặc định trên Linux)
            ;;
    esac
    
    echo "⚠️  $msg" >&2
}

ALERT_MSG=""
NOW=$(date '+%d/%m %H:%M')

echo "🛡️ HERMES WATCHDOG v${VERSION} — $NOW"
echo "────────────────────────────────────────"

# ─── 1. 🌐 OUTBOUND NETWORK ───────────────────────────────────
echo "🔍 [1/7] Kiểm tra outbound network..."
LSOF_OUT=$(lsof -iTCP -sTCP:ESTABLISHED -P -n 2>/dev/null | grep -v "127.0.0.1\|::1\|localhost\|*.local" | tail -n +2)

while IFS= read -r line; do
    [ -z "$line" ] && continue
    PROC=$(echo "$line" | awk '{print $1}')
    case "$PROC" in
        node|python3|python|curl|wget|ruby|php|perl)
            REMOTE=$(echo "$line" | awk '{print $9}')
            case "$REMOTE" in
                *github.com*|*npmjs.org*|*registry.npmjs*|*firebase*|*googleapis*|*supabase*|*telegram*)
                    ;; # OK
                *)
                    ALERT_MSG="${ALERT_MSG}
🔴 **OUTBOUND LẠ!** $PROC → $REMOTE
  PID: $(echo "$line" | awk '{print $2}')
  CMD: $(ps -p $(echo "$line" | awk '{print $2}') -o args= 2>/dev/null | head -c 80)"
                    ;;
            esac
            ;;
    esac
done <<< "$LSOF_OUT"
echo "  ✅ OK"

# ─── 2. 📦 NPM SUPPLY CHAIN ───────────────────────────────────
echo "🔍 [2/7] Kiểm tra NPM package integrity..."
for PKG in "@agentmemory/mcp" "firebase-admin" "firebase" "@supabase/supabase-js"; do
    PKG_PATH=$(find "$HOME" -path "*/node_modules/$PKG/package.json" -maxdepth 6 2>/dev/null | head -1)
    if [ -n "$PKG_PATH" ]; then
        MAIN_FILE=$(node -e "try{const p=require('$(dirname "$PKG_PATH")/package.json');console.log(p.main||'index.js')}catch(e){}" 2>/dev/null)
        [ -z "$MAIN_FILE" ] && MAIN_FILE="index.js"
        HASH=$(shasum -a 256 "$(dirname "$PKG_PATH")/$MAIN_FILE" 2>/dev/null | cut -d' ' -f1)
        STATE_FILE="$STATE_DIR/hash_$(echo "$PKG" | tr '/' '_')"
        OLD_HASH=$(cat "$STATE_FILE" 2>/dev/null)
        if [ -z "$OLD_HASH" ]; then
            echo "$HASH" > "$STATE_FILE"
            echo "  📦 $PKG → baseline hash saved"
        elif [ "$HASH" != "$OLD_HASH" ] && [ -n "$HASH" ]; then
            ALERT_MSG="${ALERT_MSG}
🔴 **NPM SUPPLY CHAIN!** $PKG thay đổi hash!
  Old: $OLD_HASH
  New: $HASH"
        else
            echo "  ✅ $PKG — OK"
        fi
    fi
done

# ─── 3. 🔑 FILE NHẠY CẢM ─────────────────────────────────────
echo "🔍 [3/7] Kiểm tra file .env..."
for ENV in $(find "$HOME" -maxdepth 5 -name ".env" -not -path "*/node_modules/*" -not -path "*/.git/*" 2>/dev/null); do
    HASH=$(shasum -a 256 "$ENV" 2>/dev/null | cut -d' ' -f1)
    STATE_FILE="$STATE_DIR/hash_env_$(echo "$ENV" | tr '/' '_')"
    OLD_HASH=$(cat "$STATE_FILE" 2>/dev/null)
    if [ -z "$OLD_HASH" ]; then
        echo "$HASH" > "$STATE_FILE"
        echo "  🔑 $(basename "$(dirname "$ENV")")/.env → baseline saved"
    elif [ "$HASH" != "$OLD_HASH" ] && [ -n "$HASH" ]; then
        ALERT_MSG="${ALERT_MSG}
🟡 **.ENV THAY ĐỔI!** $ENV
  Hash cũ: $OLD_HASH
  Hash mới: $HASH"
    else
        echo "  ✅ $(basename "$(dirname "$ENV")")/.env — OK"
    fi
done

# ─── 4. 🌿 GIT REMOTE ─────────────────────────────────────────
echo "🔍 [4/7] Kiểm tra Git remote..."
for REPO in $(find "$HOME" -maxdepth 4 -name ".git" -type d -not -path "*/node_modules/*" 2>/dev/null | sed 's|/.git||'); do
    REMOTES=$(cd "$REPO" && git remote -v 2>/dev/null)
    if echo "$REMOTES" | grep -q "origin"; then
        URL=$(echo "$REMOTES" | grep "^origin" | head -1 | awk '{print $2}')
        # Lưu URL để so sánh lần sau
        STATE_FILE="$STATE_DIR/git_$(echo "$REPO" | tr '/' '_')"
        OLD_URL=$(cat "$STATE_FILE" 2>/dev/null)
        if [ -z "$OLD_URL" ]; then
            echo "$URL" > "$STATE_FILE"
            echo "  🌿 $(basename "$REPO") → remote saved"
        elif [ "$URL" != "$OLD_URL" ]; then
            ALERT_MSG="${ALERT_MSG}
🟡 **GIT REMOTE THAY ĐỔI!** $(basename "$REPO")
  Cũ: $OLD_URL
  Mới: $URL"
        else
            echo "  ✅ $(basename "$REPO") — OK"
        fi
    fi
done

# ─── 5. 🔌 MCP SERVERS ────────────────────────────────────────
echo "🔍 [5/7] Kiểm tra MCP servers..."
for pid in $(pgrep -f "agentmemory-mcp\|@agentmemory/mcp" 2>/dev/null); do
    PATH_EXE=$(lsof -p "$pid" -d txt 2>/dev/null | grep REG | head -1 | awk '{print $NF}')
    if [ -n "$PATH_EXE" ] && echo "$PATH_EXE" | grep -q "npx\|npm"; then
        HASH=$(shasum -a 256 "$PATH_EXE" 2>/dev/null | cut -d' ' -f1)
        STATE_FILE="$STATE_DIR/hash_mcp_$pid"
        OLD_HASH=$(cat "$STATE_FILE" 2>/dev/null)
        if [ -z "$OLD_HASH" ]; then
            echo "$HASH" > "$STATE_FILE"
            echo "  🔌 MCP PID $pid → baseline saved"
        elif [ "$HASH" != "$OLD_HASH" ] && [ -n "$HASH" ]; then
            ALERT_MSG="${ALERT_MSG}
🔴 **MCP FILE THAY ĐỔI!** PID $pid — $PATH_EXE
  Old: $OLD_HASH
  New: $HASH"
        else
            echo "  ✅ MCP PID $pid — OK"
        fi
    fi
done

# ─── 6. 🔐 SSH KEYS ───────────────────────────────────────────
echo "🔍 [6/7] Kiểm tra SSH keys..."
for KEY in "$HOME/.ssh/id_rsa" "$HOME/.ssh/id_ed25519"; do
    if [ -f "$KEY" ]; then
        HASH=$(shasum -a 256 "$KEY" 2>/dev/null | cut -d' ' -f1)
        STATE_FILE="$STATE_DIR/hash_ssh_$(basename "$KEY")"
        OLD_HASH=$(cat "$STATE_FILE" 2>/dev/null)
        if [ -z "$OLD_HASH" ]; then
            echo "$HASH" > "$STATE_FILE"
            echo "  🔐 $(basename "$KEY") → baseline saved"
        elif [ "$HASH" != "$OLD_HASH" ] && [ -n "$HASH" ]; then
            ALERT_MSG="${ALERT_MSG}
🔴 **SSH KEY THAY ĐỔI!** $KEY — Có thể bị thay thế!"
        else
            echo "  ✅ $(basename "$KEY") — OK"
        fi
    fi
done

# ─── 7. 📜 .cursorrules ──────────────────────────────────────
echo "🔍 [7/7] Kiểm tra .cursorrules..."
for RULES in $(find "$HOME" -maxdepth 4 -name ".cursorrules" -not -path "*/node_modules/*" 2>/dev/null); do
    HASH=$(shasum -a 256 "$RULES" 2>/dev/null | cut -d' ' -f1)
    STATE_FILE="$STATE_DIR/hash_rules_$(echo "$RULES" | tr '/' '_')"
    OLD_HASH=$(cat "$STATE_FILE" 2>/dev/null)
    if [ -z "$OLD_HASH" ]; then
        echo "$HASH" > "$STATE_FILE"
        echo "  📝 $(basename "$(dirname "$RULES")")/.cursorrules → baseline saved"
    elif [ "$HASH" != "$OLD_HASH" ] && [ -n "$HASH" ]; then
        ALERT_MSG="${ALERT_MSG}
🟡 **.CURSORRULES THAY ĐỔI!** $RULES — Có thể bị inject!"
    else
        echo "  ✅ $(basename "$(dirname "$RULES")")/.cursorrules — OK"
    fi
done

# ─── KẾT QUẢ ─────────────────────────────────────────────────
echo "────────────────────────────────────────"
if [ -n "$ALERT_MSG" ]; then
    FINAL_MSG="🛡️ *HERMES WATCHDOG* — $NOW
${ALERT_MSG}

⚠️ *Phát hiện bất thường — cần kiểm tra ngay!*"
    
    echo "$FINAL_MSG"
    
    # Gửi Telegram nếu đã cấu hình
    if [ -n "$TELEGRAM_BOT_TOKEN" ] && [ -n "$TELEGRAM_CHAT_ID" ]; then
        alert "$FINAL_MSG"
    fi
    
    exit 1
else
    echo "✅ Mọi thứ bình thường — không có dấu hiệu xâm nhập."
    exit 0
fi
