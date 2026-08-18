# 从 0 到 1 复刻教程

这篇写给不懂硬件、不熟悉代码的人。目标不是解释每一行代码，而是让你照着步骤把屏幕跑起来。

## 你会得到什么

完成后，桌面屏可以显示：

- 当前时间、天气、室内温湿度、电量。
- 今日节奏条和剩余会议。
- 会议提前 15 分钟、5 分钟、到点提醒。
- AI Coding / Codex 任务状态。
- 空闲时的音乐状态。

## 第 0 步：准备材料

先看 [购买清单](buying-list.md)。

必须有：

- ESP32-S3-RLCD-4.2。
- 能传数据的 Type-C 线。
- 一台 Mac。
- 2.4GHz Wi-Fi，或者手机热点。

## 第 1 步：下载源码

```bash
git clone https://github.com/ljzqp/waveshare-esp32-s3-rlcd-4.2-ai-dashboard.git
cd waveshare-esp32-s3-rlcd-4.2-ai-dashboard
```

如果你不会用命令行，可以先让 Codex 帮你执行这些命令。

## 第 2 步：环境检查

运行：

```bash
work/rlcd_companion/scripts/doctor.sh
```

它会检查：

- Python 是否可用。
- Arduino CLI 是否可用。
- Arduino ESP32 开发板包是否安装。
- 微雪 Arduino 库是否存在。
- 固件配置是否存在。
- Mac 服务是否正在运行。
- 如果服务已启动，`/frame.bin` 是否返回 15000 字节。
- 飞书 CLI 是否可用。

看到缺什么，就按输出提示补什么。

## 第 3 步：先启动 Mac 服务

如果你还没有配置飞书，也可以先用示例数据启动：

```bash
RLCD_FEISHU_ENABLED=0 work/rlcd_companion/scripts/run_server.sh
```

如果你已经配置好飞书：

```bash
work/rlcd_companion/scripts/run_server.sh
```

启动后浏览器打开：

```text
http://127.0.0.1:8787/preview.png
```

如果能看到一张 400 x 300 的黑白预览图，说明 Mac 端服务已经跑起来。

## 第 4 步：配置飞书

飞书不是第一步必需。你可以先让屏幕显示示例数据，之后再接真实飞书。

如果要显示真实日程，需要本机安装并登录 `lark-cli`。先检查：

```bash
/opt/homebrew/bin/lark-cli doctor
```

如果失败，先修复飞书授权。飞书没通时，屏幕仍然可以显示天气、环境、AI 状态和示例日程。

## 第 5 步：写入 Wi-Fi 和服务地址

ESP32 需要知道：

- 要连哪个 Wi-Fi。
- 去哪里请求 Mac 生成的屏幕画面。

家里使用时，Mac 和 ESP32 在同一个 Wi-Fi 下：

```bash
WIFI_SSID='你的 2.4G Wi-Fi 名称' \
WIFI_PASSWORD='你的 Wi-Fi 密码' \
work/rlcd_companion/scripts/write_firmware_config.sh
```

如果公司没有 2.4GHz Wi-Fi，ESP32 连手机热点，同时通过公网服务器访问 Mac：

```bash
WIFI_SSID='家里 2.4G Wi-Fi 名称' \
WIFI_PASSWORD='家里 Wi-Fi 密码' \
HOTSPOT_SSID_CONTAINS='手机热点名称关键字' \
HOTSPOT_PASSWORD='手机热点密码' \
FRAME_BASE_URL='http://你的服务器域名或IP/rlcd/你的长token' \
work/rlcd_companion/scripts/write_firmware_config.sh
```

生成的真实配置会写入：

```text
work/rlcd_companion/firmware/rlcd_client/config.h
```

这个文件包含 Wi-Fi 密码，不要提交到公开仓库。

## 第 6 步：编译固件

```bash
work/rlcd_companion/scripts/compile_firmware.sh
```

如果提示找不到 `arduino-cli`，先安装 Arduino CLI，或把它放到系统 PATH。
如果你已经有 `arduino-cli`，但不在 PATH 里，可以临时指定：

```bash
ARDUINO_CLI=/path/to/arduino-cli work/rlcd_companion/scripts/doctor.sh
ARDUINO_CLI=/path/to/arduino-cli work/rlcd_companion/scripts/compile_firmware.sh
```

如果提示缺少 ESP32 开发板包，先安装 Arduino ESP32 core。安装完成后再次运行：

```bash
arduino-cli core list
```

应该能看到 `esp32:esp32`。

## 第 7 步：连接开发板并烧录

先用 Type-C 数据线连接开发板，然后查看串口：

```bash
arduino-cli board list
```

常见串口类似：

```text
/dev/cu.usbmodem2101
/dev/cu.usbmodem101
```

烧录：

```bash
work/rlcd_companion/scripts/flash_firmware.sh
```

如果串口不是默认值：

```bash
PORT=/dev/cu.usbmodemXXXX work/rlcd_companion/scripts/flash_firmware.sh
```

看到 `Hash of data verified`，说明固件写入成功。

如果你用 Agent 辅助，可以让它使用项目内置烧录 Skill：

```text
使用 skills/rlcd-flash/SKILL.md，帮我检查串口、写配置、编译烧录并验证 frame.bin。
```

也可以在项目根目录直接运行：

```bash
skills/rlcd-flash/scripts/rlcd_flash.sh full
```

## 第 8 步：验证屏幕是否连上

Mac 端验证：

```bash
curl -sS -o /tmp/rlcd-frame.bin -w "%{http_code} %{size_download}\n" \
  "http://127.0.0.1:8787/frame.bin?battery=88"
```

期望输出：

```text
200 15000
```

如果屏幕还不更新，看服务日志：

```bash
tail -f work/rlcd_companion/server/rlcd_server.log
```

正常情况下能看到 ESP32 请求：

```text
GET /frame.bin?... 200 OK
```

## 第 9 步：让 AI Coding 状态显示到屏幕

手动测试：

```bash
work/rlcd_companion/scripts/rlcd-task start 正在测试桌面屏
work/rlcd_companion/scripts/rlcd-task done 测试完成
work/rlcd_companion/scripts/rlcd-task idle 没有任务
```

包裹一条命令：

```bash
work/rlcd_companion/scripts/rlcd-run 跑测试 -- pytest -q
```

命令开始时屏幕显示“编程中”，成功后显示“完成”，失败时显示“需要确认”。

## 第 10 步：日常使用

在家：

```bash
work/rlcd_companion/scripts/run_server.sh
```

如果你配置了公网隧道，还要启动：

```bash
RLCD_TUNNEL_HOST='你的服务器 IP' \
RLCD_TUNNEL_USER='你的服务器用户名' \
work/rlcd_companion/scripts/run_tunnel.sh
```

如果想后台常驻，可以用 `screen`：

```bash
screen -dmS rlcd_server bash -lc 'work/rlcd_companion/scripts/run_server.sh > work/rlcd_companion/server/rlcd_server.log 2> work/rlcd_companion/server/rlcd_server.err.log'
```

## 最小成功标准

不要凭感觉判断“应该好了”。至少确认这三件事：

1. 浏览器能打开 `http://127.0.0.1:8787/preview.png`。
2. `/frame.bin` 返回 `200 15000`。
3. 服务日志里能看到 ESP32 请求 `/frame.bin`。
