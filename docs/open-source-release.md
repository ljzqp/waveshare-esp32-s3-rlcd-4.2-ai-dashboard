# 开源发布清单

这份清单用于把当前本地项目整理成 GitHub 仓库。不要把整个本地目录原样上传。

## 不能提交的内容

这些文件一定不要进公开仓库：

```text
work/rlcd_companion/firmware/rlcd_client/config.h
work/rlcd_companion/server/config.yaml
*.log
*.err.log
work/rlcd_companion/server/.venv/
work/rlcd_companion/server/frame.bin
work/rlcd_companion/server/preview.png
outputs/
```

原因：

- `config.h` 可能包含 Wi-Fi 密码、手机热点密码、公网 token。
- `config.yaml` 可能包含个人位置或本地路径。
- 日志可能包含 IP、token、飞书错误信息。
- `.venv` 和生成图不适合进入源码仓库。

## 生成干净发布包

不要把当前工作目录原样上传。先生成一个干净发布目录：

```bash
scripts/create_release_package.sh
```

默认输出到：

```text
../rlcd-desk-companion-github
```

发布包会包含：

- 项目 README、docs、Skill。
- `work/rlcd_companion` 源码。
- Arduino 配置文件。
- 微雪 vendor 中编译当前固件所需的 U8g2 库源码和基础说明文件。

发布包不会包含：

- 本地 `config.h`、`config.yaml`。
- 日志、缓存、预览图、frame.bin。
- 本地 `.venv`。
- 完整微雪示例目录和出厂固件。
- U8g2 示例目录。
- 本地 `arduino-cli` 二进制。

## 建议提交的内容

```text
README.md
.gitignore
docs/
skills/rlcd-desk-companion/
work/rlcd_companion/
work/vendor/ESP32-S3-RLCD-4.2/README.md
work/vendor/ESP32-S3-RLCD-4.2/README_ZH.md
work/vendor/ESP32-S3-RLCD-4.2/LICENSE
work/vendor/ESP32-S3-RLCD-4.2/01_Arduino_Libraries/U8g2
```

`work/vendor/ESP32-S3-RLCD-4.2/02_Example/`、`03_Firmware/`、`lvgl8`、`lvgl9` 很大，且不是本项目当前固件运行必需。正式开源时可以只保留编译需要的 U8g2，并在文档里链接微雪官方仓库。

## 发布前检查命令

确认没有真实配置：

```bash
test ! -f work/rlcd_companion/firmware/rlcd_client/config.h
test ! -f work/rlcd_companion/server/config.yaml
```

检查疑似敏感信息：

```bash
rg -n "WIFI_PASSWORD|HOTSPOT_PASSWORD|FRAME_BASE_URL|xsec_token|app_secret|client_secret|password|token" .
```

这条命令会扫出模板里的占位词。你要人工确认没有真实密码、真实 token、真实飞书 secret。

重点检查脚本里不能有个人默认值：

```bash
rg -n "47\\.115\\.|rlcd-[a-z0-9]{8,}|CMCC-|Mate70|qwerty|xfzf" README.md docs skills work/rlcd_companion
```

检查项目：

```bash
work/rlcd_companion/scripts/doctor.sh
```

跑测试：

```bash
cd work/rlcd_companion/server
source .venv/bin/activate
pytest -q
```

## 建议的 GitHub 仓库描述

```text
ESP32-S3-RLCD-4.2 桌面小伙伴：飞书日程、会议提醒、天气、温湿度、音乐和 AI Coding 状态屏。
```

## 建议的 README 首屏

README 第一屏只讲三件事：

1. 这是一个什么东西。
2. 能显示什么。
3. 小白从哪里开始。

不要在 README 顶部堆烧录参数。烧录参数放到 `docs/getting-started.md`。

## GitHub 发布步骤

如果当前目录还不是 git 仓库，先在干净发布目录里执行：

```bash
cd ../rlcd-desk-companion-github
git init
git add .
git status --short
```

确认没有敏感文件后：

```bash
git commit -m "docs: add rlcd companion getting started guide"
git branch -M main
git remote add origin <你的 GitHub 仓库地址>
git push -u origin main
```

如果你不想在仓库里带 U8g2，也可以改成下载脚本或 git submodule。但对小白复刻来说，发布包内置 U8g2 会少很多安装问题。

## 给小红书评论区的回复模板

```text
教程我整理好了，准备按“购买清单 -> Mac 服务 -> 烧录 -> 飞书授权 -> 常见问题”的顺序发。这个屏幕主要适合 Mac 用户，ESP32 只能连 2.4G Wi-Fi，公司只有 5G Wi-Fi 的话可以用手机热点。
```

如果有人问“能不能不用飞书”：

```text
可以，飞书不是必需。不开飞书也能显示天气、温湿度、电量、音乐和 AI Coding 状态。
```

如果有人问“不会代码能不能装”：

```text
可以跟着教程装，主要步骤是启动 Mac 服务、写 Wi-Fi 配置、烧录固件。我也会准备一个 Codex Skill，让 AI 帮你一步步检查和执行。
```
