#!/usr/bin/env bash
set -euo pipefail

ACTION="${1:-help}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -d "$SCRIPT_DIR/../../../work/rlcd_companion" ]; then
  DEFAULT_PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"
else
  DEFAULT_PROJECT_ROOT="$(pwd)"
fi
PROJECT_ROOT="${RLCD_PROJECT_ROOT:-$DEFAULT_PROJECT_ROOT}"
RLCD_DIR="$PROJECT_ROOT/work/rlcd_companion"
SERVER_DIR="$RLCD_DIR/server"
SKETCH_DIR="$RLCD_DIR/firmware/rlcd_client"
ARDUINO_CONFIG="$PROJECT_ROOT/work/tools/arduino/arduino-cli.yaml"
LIBRARIES="$PROJECT_ROOT/work/vendor/ESP32-S3-RLCD-4.2/01_Arduino_Libraries"
PORT="${PORT:-/dev/cu.usbmodem2101}"
RLCD_PORT="${RLCD_PORT:-8787}"
FQBN="${FQBN:-esp32:esp32:esp32s3:CDCOnBoot=cdc,FlashSize=16M,PartitionScheme=app3M_fat9M_16MB,PSRAM=opi}"
SCREEN_NAME="${SCREEN_NAME:-rlcd-companion}"

require_project() {
  if [ ! -d "$RLCD_DIR" ]; then
    echo "找不到 $RLCD_DIR。请在项目根目录运行，或设置 RLCD_PROJECT_ROOT。"
    exit 1
  fi
}

require_cli() {
  ARDUINO_CLI="$(resolve_arduino_cli)"
}

resolve_arduino_cli() {
  if [ -n "${ARDUINO_CLI:-}" ] && [ -x "$ARDUINO_CLI" ]; then
    printf '%s\n' "$ARDUINO_CLI"
    return 0
  fi
  if [ -x "$PROJECT_ROOT/work/tools/bin/arduino-cli" ]; then
    printf '%s\n' "$PROJECT_ROOT/work/tools/bin/arduino-cli"
    return 0
  fi
  if command -v arduino-cli >/dev/null 2>&1; then
    command -v arduino-cli
    return 0
  fi
  echo "找不到 arduino-cli。请安装 Arduino CLI、设置 ARDUINO_CLI，或放到 work/tools/bin/arduino-cli。" >&2
  exit 2
}

detect_mac_ip() {
  if [ -n "${MAC_IP:-}" ]; then
    echo "$MAC_IP"
    return
  fi
  ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || true
}

write_config() {
  require_project
  local mac_ip
  mac_ip="$(detect_mac_ip)"
  if [ -z "$mac_ip" ]; then
    echo "无法自动获取 Mac IP，请设置 MAC_IP。"
    exit 1
  fi
  if [ -z "${WIFI_SSID:-}" ] || [ -z "${WIFI_PASSWORD:-}" ]; then
    echo "请先设置 WIFI_SSID 和 WIFI_PASSWORD。"
    exit 1
  fi
  WIFI_SSID="$WIFI_SSID" WIFI_PASSWORD="$WIFI_PASSWORD" MAC_IP="$mac_ip" RLCD_PORT="$RLCD_PORT" "$RLCD_DIR/scripts/write_firmware_config.sh"
}

compile_firmware() {
  require_project
  require_cli
  local config_args=()
  if [ -f "$ARDUINO_CONFIG" ]; then
    config_args=(--config-file "$ARDUINO_CONFIG")
  fi
  "$ARDUINO_CLI" \
    "${config_args[@]}" \
    compile \
    --fqbn "$FQBN" \
    --libraries "$LIBRARIES" \
    "$SKETCH_DIR"
}

flash_firmware() {
  require_project
  require_cli
  local config_args=()
  if [ -f "$ARDUINO_CONFIG" ]; then
    config_args=(--config-file "$ARDUINO_CONFIG")
  fi
  if [ ! -f "$SKETCH_DIR/config.h" ]; then
    echo "缺少 $SKETCH_DIR/config.h，请先执行 configure。"
    exit 1
  fi
  "$ARDUINO_CLI" \
    "${config_args[@]}" \
    compile \
    --upload \
    --fqbn "$FQBN" \
    --port "$PORT" \
    --libraries "$LIBRARIES" \
    "$SKETCH_DIR"
}

start_service() {
  require_project
  if ! command -v screen >/dev/null 2>&1; then
    echo "找不到 screen。请前台运行：cd $PROJECT_ROOT && RLCD_FEISHU_ENABLED=1 RLCD_PORT=$RLCD_PORT work/rlcd_companion/scripts/run_server.sh"
    exit 1
  fi
  screen -S "$SCREEN_NAME" -X quit 2>/dev/null || true
  : > "$SERVER_DIR/rlcd_server.log"
  : > "$SERVER_DIR/rlcd_server.err.log"
  screen -dmS "$SCREEN_NAME" /bin/bash --noprofile --norc -c "cd '$PROJECT_ROOT' && env RLCD_FEISHU_ENABLED='${RLCD_FEISHU_ENABLED:-1}' RLCD_PORT='$RLCD_PORT' work/rlcd_companion/scripts/run_server.sh >> '$SERVER_DIR/rlcd_server.log' 2>> '$SERVER_DIR/rlcd_server.err.log'"
  sleep 3
  screen -ls || true
}

stop_service() {
  screen -S "$SCREEN_NAME" -X quit 2>/dev/null || true
}

verify_service() {
  require_project
  local result
  result="$(curl -fsS -o /tmp/rlcd_skill_frame.bin -w "%{http_code} %{size_download}" "http://127.0.0.1:${RLCD_PORT}/frame.bin?battery=66")"
  echo "$result"
  if [ "$result" != "200 15000" ]; then
    echo "frame.bin 验证失败，期望：200 15000"
    exit 1
  fi
  tail -30 "$SERVER_DIR/rlcd_server.log" || true
}

monitor_serial() {
  require_cli
  local config_args=()
  if [ -f "$ARDUINO_CONFIG" ]; then
    config_args=(--config-file "$ARDUINO_CONFIG")
  fi
  "$ARDUINO_CLI" "${config_args[@]}" monitor -p "$PORT" --config baudrate=115200,dtr=off,rts=off
}

board_list() {
  require_cli
  local config_args=()
  if [ -f "$ARDUINO_CONFIG" ]; then
    config_args=(--config-file "$ARDUINO_CONFIG")
  fi
  "$ARDUINO_CLI" "${config_args[@]}" board list
}

case "$ACTION" in
  configure)
    write_config
    ;;
  compile)
    compile_firmware
    ;;
  flash)
    flash_firmware
    ;;
  start-service)
    start_service
    ;;
  stop-service)
    stop_service
    ;;
  verify)
    verify_service
    ;;
  monitor)
    monitor_serial
    ;;
  board-list)
    board_list
    ;;
  full)
    write_config
    flash_firmware
    start_service
    verify_service
    ;;
  help|*)
    cat <<'USAGE'
用法：
  rlcd_flash.sh configure      写入 Wi-Fi 和 Mac 服务配置
  rlcd_flash.sh compile        编译固件
  rlcd_flash.sh flash          编译并烧录固件
  rlcd_flash.sh start-service  用 screen 后台启动 Mac 服务
  rlcd_flash.sh stop-service   停止 screen 后台服务
  rlcd_flash.sh verify         验证 frame.bin 和服务日志
  rlcd_flash.sh monitor        打开串口监视器
  rlcd_flash.sh board-list     列出串口/板子
  rlcd_flash.sh full           configure + flash + start-service + verify

常用环境变量：
  RLCD_PROJECT_ROOT  项目根目录；Skill 放在仓库内时自动识别，否则默认当前目录
  WIFI_SSID          2.4GHz Wi-Fi 名称，区分大小写
  WIFI_PASSWORD      Wi-Fi 密码
  MAC_IP             Mac 局域网 IP，不传则读取 en0/en1
  PORT               串口，默认 /dev/cu.usbmodem2101
USAGE
    ;;
esac
