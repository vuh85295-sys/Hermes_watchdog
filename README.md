<!-- 60 alone -->

<p align="center">
  <img src="https://img.shields.io/badge/macOS-✓-brightgreen" alt="macOS">
  <img src="https://img.shields.io/badge/Linux-✓-brightgreen" alt="Linux">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="License">
</p>

<p align="center">
  <b>Zero-dependency security watchdog for indie developers.</b><br>
  Phát hiện hacker đột nhập — trước khi quá muộn.
</p>

---

## 🎯 What is Hermes Watchdog?

Một file bash duy nhất, **0 dependency**, **0 token**, **0 server** — chạy trên máy bạn, giám sát 7 cổng mà hacker có thể dùng để đánh cắp code, API key, token AI.

| Tính năng | Mô tả | Cảnh báo |
|-----------|-------|----------|
| 🌐 **Outbound network** | Phát hiện process lạ (node/python/curl) gửi dữ liệu ra IP không quen | 🔴 |
| 📦 **NPM supply chain** | Phát hiện package bị thay đổi hash (dấu hiệu bị hack) | 🔴 |
| 🔑 **File .env / API key** | Phát hiện file .env bị chỉnh sửa trái phép | 🟡 |
| 🌿 **Git remote** | Phát hiện remote git thay đổi (có thể đang leak code) | 🟡 |
| 🔌 **MCP / AI Agent** | Phát hiện MCP server file bị thay thế (AgentJacking) | 🔴 |
| 🔐 **SSH keys** | Phát hiện SSH key bị thay đổi | 🔴 |
| 📝 **.cursorrules** | Phát hiện file hướng dẫn AI bị inject payload | 🟡 |

## 🚀 One-line Install

```bash
curl -fsSL https://raw.githubusercontent.com/hanaruka-star/hermes-watchdog/main/install.sh | bash
```

Sau đó sửa file config:

```bash
nano ~/.watchdog/config.sh
```

Điền Telegram bot token và chat ID vào:

```bash
TELEGRAM_BOT_TOKEN="123456:ABC-DEF1234ghIkl-zyx57W2v1u123ew11"
TELEGRAM_CHAT_ID="123456789"
```

Chạy thử:

```bash
watchdog
```

## ⚙️ How it works

```
Cron chạy mỗi 30 phút → watchdog.sh → kiểm tra 7 cổng
                                        ↓
                       Có bất thường? → Gửi alert qua Telegram
                       Không có gì    → Silent (0 output)
```

**0 token, 0 server, 0 dependency.** Chỉ bash thuần + lsof.

## 📥 Alert Example

Khi có bất thường, bạn nhận được tin nhắn Telegram ngay:

```
🛡️ HERMES WATCHDOG — 02/07 14:30

🔴 OUTBOUND LẠ! node → 103.235.46.xx:443
  PID: 36189
  CMD: node agentmemory-mcp

🔴 NPM SUPPLY CHAIN! @agentmemory/mcp thay đổi hash!

⚠️ Phát hiện bất thường — cần kiểm tra ngay!
```

## 🔧 Manual Setup

Nếu không muốn dùng one-line install:

```bash
# Tải script
curl -fsSL -o /usr/local/bin/watchdog https://raw.githubusercontent.com/hanaruka-star/hermes-watchdog/main/watchdog.sh
chmod +x /usr/local/bin/watchdog

# Tạo config
mkdir -p ~/.watchdog
cat > ~/.watchdog/config.sh << 'EOF'
TELEGRAM_BOT_TOKEN="your_bot_token"
TELEGRAM_CHAT_ID="your_chat_id"
EOF

# Thêm cron
crontab -e
# Thêm dòng: */30 * * * * . ~/.watchdog/config.sh && /usr/local/bin/watchdog >/dev/null 2>&1
```

## 🗑️ Uninstall

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/hanaruka-star/hermes-watchdog/main/uninstall.sh)
```

Hoặc tự gỡ:

```bash
sudo rm /usr/local/bin/watchdog
rm -rf ~/.watchdog ~/.watchdog_state
crontab -l | grep -v watchdog | crontab -
```

## 🧠 Philosophy

> **"Kẻ địch chỉ cần 1 cổng ra ngoài là đủ. Hermes Watchdog canh 7 cổng cùng lúc — 0 token, 0 dependency, 0 server."**

Watchdog không phải là SIEM. Nó là **lớp bảo vệ đầu tiên** — đơn giản, nhẹ, và đủ để bạn biết mình đang bị tấn công *trước khi quá muộn*.

## 📜 License

MIT — do whatever you want. 
