# RLCD 烧录故障处理

## Wi-Fi

- ESP32-S3 只支持 2.4GHz Wi-Fi，不能连接 5GHz SSID。
- SSID 区分大小写。常见问题是大小写看起来很像，但实际扫描名不同。
- 如果连接超时，先开串口监视并看扫描列表：
  - 目标 SSID 是否出现。
  - 是否有 `<-- target` 标记。
  - RSSI 是否过低。
  - 加密类型是否异常。
- 固件里应保留 `WiFi.scanNetworks(false, true)` 诊断日志，直到联网稳定。

## 串口

- 默认串口是 `/dev/cu.usbmodem2101`，但每次插拔后要重新 `board list`。
- 若串口无应用日志，确认板型参数启用了 `CDCOnBoot=cdc`。
- 用监视器时建议关闭 DTR/RTS，避免影响板子状态：

```bash
arduino-cli monitor -p /dev/cu.usbmodem2101 --config baudrate=115200,dtr=off,rts=off
```

## 板型参数

推荐默认：

```text
esp32:esp32:esp32s3:CDCOnBoot=cdc,FlashSize=16M,PartitionScheme=app3M_fat9M_16MB,PSRAM=opi
```

原因：

- `CDCOnBoot=cdc`：让 USB 串口看到应用层 `Serial` 日志。
- `FlashSize=16M`：匹配微雪板子的常见 Flash。
- `PartitionScheme=app3M_fat9M_16MB`：给应用更充足空间。
- `PSRAM=opi`：避免 QSPI PSRAM 配置不匹配警告。

## Mac 服务

- Codex 普通 shell 里 `nohup ... &` 可能在命令结束后被清理，不可靠。
- `launchctl` 可能被 macOS 隐私限制挡住，尤其是服务读取 `Documents/Codex/.../.venv/pyvenv.cfg` 时会报 `Operation not permitted`。
- 推荐用 macOS 自带 `screen`：

```bash
screen -dmS rlcd-companion /bin/bash --noprofile --norc -c 'cd <project-root> && env RLCD_FEISHU_ENABLED=1 work/rlcd_companion/scripts/run_server.sh >> work/rlcd_companion/server/rlcd_server.log 2>> work/rlcd_companion/server/rlcd_server.err.log'
```

## 完成后不要忘记

- 关闭串口监视器，避免占用串口。
- 保留服务日志，方便确认 ESP32 是否持续刷新。
- 不要在最终回复里泄露 Wi-Fi 密码。
