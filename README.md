# RLCD 桌面小伙伴

把微雪 ESP32-S3-RLCD-4.2 做成一个桌面信息小屏：显示今日节奏、飞书日程、会议提醒、天气、室内温湿度、设备电量、音乐状态，以及 Codex / AI Coding 的工作状态。

这不是一个普通电子钟。它的设计目标是：平时安静放在桌面上，重要事情发生时能提醒你。

## 效果

当前实现包含这些能力：

- 今日节奏条：把一天压缩成时间轴，标出会议、空档和当前时间。
- 飞书日程：展示今天剩余会议；周末无日程时可展示下周一日程。
- 会议提醒：提前 15 分钟、5 分钟、到点提醒，并在提醒页显示会议室。
- AI Coding 状态：显示空闲、编程中、完成、需要确认、中断等状态。
- 天气与环境：显示天气、室内温湿度、电量。
- 音乐状态：AI 空闲时显示当前播放音乐。
- 本地动画与提示音：小伙伴动画在 ESP32 本地刷新，会议和 AI 完成时播放短提示音。

## 先看哪篇

如果你是从小红书来的，按这个顺序看：

1. [购买清单](docs/buying-list.md)
2. [从 0 到 1 复刻教程](docs/getting-started.md)
3. [常见问题 Q&A](docs/qa.md)
4. [用 Codex Skill 辅助安装](docs/codex-skill-install.md)
5. [小红书后续发布素材](docs/xiaohongshu-follow-up.md)

如果你准备把本项目发布到 GitHub，先看：

- [开源发布清单](docs/open-source-release.md)

## 核心原理

本项目采用“Mac 负责取数和画图，ESP32 负责拉图显示”的架构：

```text
飞书 / 天气 / 音乐 / Codex 状态
            ↓
      Mac 本地服务
            ↓  /frame.bin  400x300 黑白位图
        ESP32-S3-RLCD-4.2
            ↓
          桌面屏
```

这样做的好处是硬件端保持简单。你要改布局、改数据源、改提醒规则，大多数时候只需要改 Mac 端服务，不需要频繁折腾底层屏幕驱动。

## 快速启动

先克隆项目并进入目录：

```bash
git clone https://github.com/ljzqp/waveshare-esp32-s3-rlcd-4.2-ai-dashboard.git
cd waveshare-esp32-s3-rlcd-4.2-ai-dashboard
```

运行环境检查：

```bash
work/rlcd_companion/scripts/doctor.sh
```

启动 Mac 服务：

```bash
work/rlcd_companion/scripts/run_server.sh
```

浏览器打开预览：

```text
http://127.0.0.1:8787/preview.png
```

写入固件配置：

```bash
WIFI_SSID='你的 2.4G Wi-Fi 名称' \
WIFI_PASSWORD='你的 Wi-Fi 密码' \
work/rlcd_companion/scripts/write_firmware_config.sh
```

编译和烧录：

```bash
work/rlcd_companion/scripts/compile_firmware.sh
work/rlcd_companion/scripts/flash_firmware.sh
```

如果串口不是默认值，先查看：

```bash
arduino-cli board list
```

再指定串口烧录：

```bash
PORT=/dev/cu.usbmodemXXXX work/rlcd_companion/scripts/flash_firmware.sh
```

## 项目结构

```text
work/rlcd_companion/
├── server/                 # Mac 本地服务：取数、提醒判断、渲染画面
├── firmware/rlcd_client/   # ESP32-S3-RLCD-4.2 Arduino 固件
└── scripts/                # 启动、诊断、烧录、AI 状态上报脚本

docs/
├── buying-list.md          # 购买清单
├── getting-started.md      # 小白复刻教程
├── qa.md                   # 常见问题
├── open-source-release.md  # 开源前检查清单
├── xiaohongshu-follow-up.md # 小红书后续发布和评论区素材
└── codex-skill-install.md  # Skill 安装方式

skills/rlcd-desk-companion/
└── SKILL.md                # 给 Codex 使用的安装联调 Skill
```

## 当前边界

- 当前主要面向 macOS。
- ESP32-S3 只能连接 2.4GHz Wi-Fi，不能连接 5GHz Wi-Fi。
- 飞书功能依赖本机 `lark-cli` 用户授权。
- 公司网络与手机热点不在同一网络时，需要公网服务器做反向隧道，或改回同一局域网。

## 安全提醒

不要把这些文件提交到公开仓库：

- `work/rlcd_companion/firmware/rlcd_client/config.h`
- `work/rlcd_companion/server/config.yaml`
- 任何 `.log`、`.err.log`
- 任何包含 Wi-Fi 密码、飞书凭据、公网 token 的文件

仓库已经提供 `.gitignore`，但开源前仍然要按 [开源发布清单](docs/open-source-release.md) 手动检查一次。

## 生成 GitHub 发布目录

当前开发目录里可能有本地日志、真实 Wi-Fi 配置和运行缓存。发布前先生成干净目录：

```bash
scripts/create_release_package.sh
```

默认输出：

```text
../rlcd-desk-companion-github
```

然后在这个目录里初始化 git 并推送 GitHub。
