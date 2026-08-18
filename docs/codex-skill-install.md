# 用 Codex / Agent 辅助安装

如果你会使用 Codex、WorkBuddy，或其他能读取 GitHub 仓库的 AI Agent，可以让 Agent 按项目内置 Skill 一步步安装和联调。

## 这些 Skill 做什么

`skills/rlcd-desk-companion` 会引导 Codex：

1. 检查项目目录和系统环境。
2. 检查 Python、Arduino CLI、飞书 CLI。
3. 启动 Mac 本地服务。
4. 写入 Wi-Fi 和屏幕服务地址。
5. 编译并烧录 ESP32 固件。
6. 验证 `/preview.png`、`/frame.bin` 和设备请求日志。
7. 遇到常见问题时按 Q&A 排查。

`skills/rlcd-flash` 专门处理硬件闭环：

1. 检查 ESP32 串口。
2. 写入 Wi-Fi 和 Mac 服务地址。
3. 编译并烧录 ESP32-S3 固件。
4. 用 `screen` 启动 Mac 服务。
5. 验证 `/frame.bin` 返回 `200 15000`。
6. 用串口和服务日志排查 Wi-Fi、Type-C 线、板型参数问题。

## 导入方式

### 导入整个仓库

如果你的 Agent 支持导入 GitHub 仓库，直接导入：

```text
https://github.com/ljzqp/waveshare-esp32-s3-rlcd-4.2-ai-dashboard
```

然后让 Agent 阅读：

```text
README.md
docs/getting-started.md
skills/rlcd-desk-companion/SKILL.md
skills/rlcd-flash/SKILL.md
```

### 只导入 Skill

把仓库里的 Skill 复制到 Codex skills 目录：

```bash
mkdir -p ~/.codex/skills
cp -R skills/rlcd-desk-companion ~/.codex/skills/
cp -R skills/rlcd-flash ~/.codex/skills/
```

然后重启 Codex，让它重新加载 skills。

WorkBuddy 或其他 Agent 如果支持导入 Skill / 工作流 / 知识库，可以导入这两个目录：

```text
skills/rlcd-desk-companion
skills/rlcd-flash
```

## 推荐提示词

在 Codex / WorkBuddy / 其他 Agent 里输入：

```text
使用 rlcd-desk-companion skill，帮我从 0 到 1 安装 RLCD 桌面小伙伴。先做环境检查，再启动 Mac 服务，然后指导我写 Wi-Fi 配置、烧录固件并验证屏幕是否刷新。
```

如果你已经买好硬件并插上线：

```text
使用 rlcd-desk-companion skill。我的 ESP32-S3-RLCD-4.2 已经用 Type-C 接到 Mac，请帮我检查串口、写入 Wi-Fi 配置、编译并烧录。
```

如果只想处理烧录：

```text
使用 rlcd-flash skill。我的 ESP32-S3-RLCD-4.2 已经接到 Mac，请帮我检查串口、写入 Wi-Fi 配置、编译烧录，并用 frame.bin 和服务日志验证闭环。
```

如果只是先跑 Mac 预览：

```text
使用 rlcd-desk-companion skill。我还没有接硬件，先帮我启动 Mac 本地服务，并确认 preview.png 和 frame.bin 正常。
```

## 不要把密码直接发给别人

Wi-Fi 密码、飞书凭据、公网 token 都只应该在你自己的电脑上输入。不要发到公开评论区，也不要提交到 GitHub。

如果 Codex 需要 Wi-Fi 密码，最好让它运行 `write_firmware_config.sh`，你在本机终端输入。
