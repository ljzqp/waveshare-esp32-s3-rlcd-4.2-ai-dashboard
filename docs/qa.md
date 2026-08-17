# 常见问题 Q&A

## 屏幕一直不更新

先确认 Mac 服务是否启动：

```bash
curl -sS -o /tmp/rlcd-frame.bin -w "%{http_code} %{size_download}\n" \
  "http://127.0.0.1:8787/frame.bin?battery=88"
```

期望是：

```text
200 15000
```

如果不是，先重启 Mac 服务：

```bash
work/rlcd_companion/scripts/run_server.sh
```

## ESP32 连不上 Wi-Fi

先确认你用的是 2.4GHz Wi-Fi。ESP32-S3 不能连接 5GHz Wi-Fi。

常见问题：

- Wi-Fi 名称写错，SSID 区分大小写。
- 公司 Wi-Fi 只有 5GHz。
- 手机热点没有打开“最大兼容性”或 2.4GHz 兼容模式。
- 热点自动关闭了。

## 公司 Wi-Fi 只有 5GHz 怎么办

有两种方案：

1. 让 ESP32 连手机热点。
2. 如果 Mac 和 ESP32 不在同一个网络，用公网服务器做反向隧道。

如果你只在家里用，通常不需要公网服务器。

## 烧录失败

先排查线：

- 确认 Type-C 线能传数据。
- 换一根线。
- 换一个 USB 口。

再看串口：

```bash
arduino-cli board list
```

如果串口不是默认值，用 `PORT` 指定：

```bash
PORT=/dev/cu.usbmodemXXXX work/rlcd_companion/scripts/flash_firmware.sh
```

## 提示找不到 arduino-cli

安装 Arduino CLI，或把已有 `arduino-cli` 加到 PATH。

脚本会优先使用：

```text
work/tools/bin/arduino-cli
```

也可以临时指定：

```bash
ARDUINO_CLI=/path/to/arduino-cli work/rlcd_companion/scripts/doctor.sh
```

如果不存在，就使用系统 PATH 里的：

```text
arduino-cli
```

## 提示缺少 ESP32 开发板包

固件使用 ESP32-S3，需要 Arduino ESP32 core。安装后检查：

```bash
arduino-cli core list
```

列表里应该有：

```text
esp32:esp32
```

如果没有，先安装 ESP32 core，再重新编译。

## `/frame.bin` 不是 15000 字节

当前屏幕使用 400 x 300 的 1-bit 位图：

```text
400 / 8 * 300 = 15000
```

如果不是 15000，说明 Mac 渲染服务或接口异常，不要先怀疑屏幕。

## 飞书日程不显示

先检查飞书 CLI：

```bash
/opt/homebrew/bin/lark-cli doctor
```

如果没有登录、token 失效、scope 不够，先修飞书授权。

如果你只是想先跑通屏幕，可以先关掉飞书：

```bash
RLCD_FEISHU_ENABLED=0 work/rlcd_companion/scripts/run_server.sh
```

## 周末为什么显示周一日程

这是设计行为：如果今天是周末且今天没有日程，屏幕会自动展示下一个周一的日程，避免只显示空页面。

如果周末当天有真实日程，则优先显示当天日程。

## 会议提醒为什么没有会议室

会议室来自飞书日程详情。如果飞书 CLI 没有权限读取详情，或者会议本身没有绑定会议室，就不会显示会议室。

## 提醒怎么确认

开发板上的 `KEY(GPIO18)` 或 `BOOT(GPIO0)` 可以确认提醒。不要用 `RESET`，`RESET` 是重启开发板。

## 没有声音

先确认你烧录的是本项目固件，不是微雪官方出厂固件。

当前声音链路：

- Codec：ES8311。
- PA：GPIO46。
- 提示音由 ESP32 本地生成。

会议提醒和 AI 完成提醒才会播放声音，普通刷新不会一直响。

## 电量不准

电量来自开发板 ADC 估算。它适合做趋势提醒，不适合当精确电池仪表。

如果一直插着电，电量可能长时间保持在一个数值，这是正常现象。

## 天气不准

天气由 Mac 服务根据配置里的经纬度请求天气接口。

默认位置在深圳南山/西丽附近。要改城市，修改：

```text
work/rlcd_companion/server/config.yaml
```

可以先复制模板：

```bash
cp work/rlcd_companion/server/config.example.yaml work/rlcd_companion/server/config.yaml
```

然后改：

```yaml
weather:
  latitude: 你的纬度
  longitude: 你的经度
```

## AI Coding 状态一直显示旧任务

先手动清空：

```bash
work/rlcd_companion/scripts/rlcd-task idle 没有任务
```

当前逻辑是新状态覆盖旧状态；完成和需要确认类提醒会保留一段时间，避免你错过。

## 可以不用飞书吗

可以。关掉飞书后，屏幕仍然可以显示天气、温湿度、电量、音乐和 AI Coding 状态：

```bash
RLCD_FEISHU_ENABLED=0 work/rlcd_companion/scripts/run_server.sh
```

## Windows 能用吗

当前教程主要支持 macOS。因为音乐读取、Codex 状态脚本、飞书 CLI 路径、后台服务方式都按 Mac 验证过。Windows/Linux 可以移植，但不是当前小白教程范围。
