---
name: rlcd-flash
description: ESP32-S3-RLCD-4.2 桌面屏烧录与联调流程。用于微雪 ESP32-S3-RLCD-4.2、RLCD 信息屏、Arduino CLI 固件编译烧录、Wi-Fi 配置、串口诊断、Mac 本地渲染服务启动、确认开发板请求 frame.bin、排查烧录或联网失败的场景。
---

# RLCD 烧录

## 使用边界

这个 Skill 用于本地已经有项目源码后的硬件烧录闭环。完整小白安装流程先读 `skills/rlcd-desk-companion/SKILL.md`。

## 核心流程

1. 先确认项目根目录，默认应包含 `work/rlcd_companion`。
2. 确认当前 Mac 局域网 IP：优先用 `ipconfig getifaddr en0`，失败时再看 `en1` 或手动设置 `MAC_IP`。
3. 确认 ESP32 串口：运行 `arduino-cli board list`，常见是 `/dev/cu.usbmodem2101`。
4. 写入固件配置：必须使用 2.4GHz Wi-Fi，SSID 区分大小写。
5. 编译并烧录：使用 ESP32-S3，启用 USB CDC、16MB Flash、OPI PSRAM。
6. 启动 Mac 本地服务：优先用 `screen` detached 会话承载，避免普通后台进程被 shell 清理。
7. 验证闭环：`/frame.bin` 返回 `200` 且大小为 `15000` 字节；日志里出现 ESP32 IP 请求。

## 快速命令

在项目根目录运行：

```bash
skills/rlcd-flash/scripts/rlcd_flash.sh full
```

需要提前提供：

```bash
export WIFI_SSID='2.4GHz Wi-Fi 名称'
export WIFI_PASSWORD='Wi-Fi 密码'
```

常用单步：

```bash
skills/rlcd-flash/scripts/rlcd_flash.sh board-list
skills/rlcd-flash/scripts/rlcd_flash.sh configure
skills/rlcd-flash/scripts/rlcd_flash.sh flash
skills/rlcd-flash/scripts/rlcd_flash.sh start-service
skills/rlcd-flash/scripts/rlcd_flash.sh verify
skills/rlcd-flash/scripts/rlcd_flash.sh monitor
```

如果这个 Skill 是单独安装到 Codex 全局目录，也可以从项目根目录运行：

```bash
~/.codex/skills/rlcd-flash/scripts/rlcd_flash.sh full
```

## 默认参数

- `RLCD_PROJECT_ROOT`：项目根目录；Skill 放在仓库内时自动识别，否则默认当前目录。
- `PORT`：烧录串口，默认 `/dev/cu.usbmodem2101`。
- `MAC_IP`：Mac 局域网 IP；不传时自动读取 `en0/en1`。
- `RLCD_PORT`：服务端口，默认 `8787`。
- `FQBN`：默认 `esp32:esp32:esp32s3:CDCOnBoot=cdc,FlashSize=16M,PartitionScheme=app3M_fat9M_16MB,PSRAM=opi`。
- `ARDUINO_CLI`：可选；不传时依次查找 `work/tools/bin/arduino-cli` 和系统 PATH。

## 验证标准

必须拿到这些证据后再说烧录完成：

- `esptool` 成功连接 ESP32-S3。
- `Hash of data verified`。
- 串口日志显示 `Wi-Fi connected: <ESP32_IP>`。
- 串口日志显示 `GET http://<MAC_IP>:8787/frame.bin?battery=...`。
- 服务日志显示 `<ESP32_IP> "GET /frame.bin?... HTTP/1.1" 200 OK`。
- 本机请求 `http://127.0.0.1:8787/frame.bin?battery=66` 返回 `200 15000`。

不要把 Wi-Fi 密码、飞书密钥、公网 token 写进聊天、Issue、README 或提交记录。

## 故障处理

遇到 Wi-Fi、串口、后台服务问题时，先读 `references/troubleshooting.md`。
