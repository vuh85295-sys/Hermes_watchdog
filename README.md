<p align="center">
  <img src="https://img.shields.io/badge/macOS-0_setup-brightgreen" alt="macOS">
  <img src="https://img.shields.io/badge/Linux-log_file-yellow" alt="Linux">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="License">
</p>

<p align="center">
  <b>Zero-dependency security watchdog for indie developers.</b><br>
  Phát hiện hacker đột nhập — trước khi quá muộn.<br>
  <b>Mac: 0 setup. Linux: 1 câu lệnh.</b>
</p>

---

## 🎯 What is Hermes Watchdog?

Một file bash duy nhất, **0 dependency**, **0 token**, **0 server** — chạy trên máy bạn, giám sát 7 cổng mà hacker có thể dùng để đánh cắp code, API key, token AI.

**Mac users:** Cảnh báo hiện ra ngay trên màn hình — không cần cài đặt gì.  
**Linux users:** Cảnh báo ghi vào file log — có thể dùng Telegram nếu muốn.

| Tính năng | Mô tả | Cảnh báo |
|-----------|-------|----------|
| 🌐 **Outbound network** | Phát hiện process lạ gửi dữ liệu ra IP không quen | 🔴 |
| 📦 **NPM supply chain** | Phát hiện package bị thay đổi hash (dấu hiệu bị hack) | 🔴 |
| 🔑 **File .env / API key** | Phát hiện file .env bị chỉnh sửa trái phép | 🟡 |
| 🌿 **Git remote** | Phát hiện remote git thay đổi (có thể đang leak code) | 🟡 |
| 🔌 **MCP / AI Agent** | Phát hiện MCP server file bị thay thế (AgentJacking) | 🔴 |
| 🔐 **SSH keys** | Phát hiện SSH key bị thay đổi | 🔴 |
| 📝 **.cursorrules** | Phát hiện file hướng dẫn AI bị inject payload | 🟡 |

## 🚀 One-line Install

### macOS — 0 setup
```bash
curl -fsSL https://raw.githubusercontent.com/hanaruka-star/hermes-watchdog/main/install.sh | bash
```
Chạy xong là có cảnh báo ngay. Không cần config gì thêm.

### Linux — Log file
```bash
curl -fsSL https://raw.githubusercontent.com/hanaruka-star/hermes-watchdog/main/install.sh | bash
```
Cảnh báo ghi vào `~/.watchdog/alerts.log`. Có thể dùng Telegram nếu muốn (xem bên dưới).

### Telegram (tuỳ chọn — cho cả Mac & Linux)
Nếu muốn nhận cảnh báo qua Telegram khi không ở gần máy:

1. Vào @BotFather trên Telegram → tạo bot → copy token
2. Vào @userinfobot → lấy chat ID
3. Chạy:
```bash
echo 'TELEGRAM_BOT_TOKEN="123...your_token..."' >> ~/.watchdog/config.sh
echo 'TELEGRAM_CHAT_ID="456...your_chat_id..."' >> ~/.watchdog/config.sh
echo 'ALERT_CHANNEL="all"' >> ~/.watchdog/config.sh
```

## ⚙️ How it works

```
Cron chạy mỗi 30 phút → watchdog.sh → kiểm tra 7 cổng
                                        ↓
                       Có bất thường? → macOS notification (Mac)
                                        ↓
                                       Ghi file log (Mac + Linux)
                                        ↓
                                       Telegram (nếu cấu hình)
```

## 📥 Alert Example

### Mac — notification popup
Một cửa sổ notification hiện ra trên màn hình ngay lập tức.

### Telegram — tin nhắn
Khi có bất thường, bạn nhận được tin nhắn ngay:

```
🛡️ HERMES WATCHDOG — 02/07 14:30

🔴 OUTBOUND LẠ! node → 103.235.46.xx:443
  PID: 36189
  CMD: node agentmemory-mcp

🔴 NPM SUPPLY CHAIN! @agentmemory/mcp thay đổi hash!

⚠️ Phát hiện bất thường — cần kiểm tra ngay!
```

## 🧠 Philosophy

> **"Kẻ địch chỉ cần 1 cổng ra ngoài là đủ. Hermes Watchdog canh 7 cổng cùng lúc — 0 dependency, 0 server, 0 setup."**

## 📜 License

MIT — do whatever you want.