# RLCD Dual Network Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** 让 RLCD 桌面屏在家里 2.4GHz Wi-Fi 和公司手机热点两种网络下都能自动联网，并为公网服务器中转准备可重复运行的脚本与文档。

**Architecture:** 固件改为多 Wi-Fi profile 自动选择：家里 SSID 精确匹配，手机热点支持包含关键字匹配。显示服务地址改为支持 `FRAME_BASE_URL`，家里可以继续直连 Mac，公司可以固定访问公网服务器反代后的 `/frame.bin` 和 `/ack`。公网中转第一版采用 Mac 主动 SSH 反向隧道到服务器，服务器 Nginx 将带 token 的公网路径转发回 Mac 本地服务。

**Tech Stack:** Arduino ESP32-S3 固件、Bash 配置脚本、pytest 合同测试、OpenSSH reverse tunnel、Nginx reverse proxy。

---

### Task 1: 固件合同测试

**Files:**
- Modify: `work/rlcd_companion/server/tests/test_firmware_contract.py`

**Step 1: Write the failing test**

新增测试覆盖：
- 固件定义 `WifiNetworkConfig` 和 `WIFI_NETWORKS`。
- 固件支持热点 SSID 包含匹配。
- 固件连接时不再直接只用 `WIFI_SSID/WIFI_PASSWORD`。
- 配置脚本支持 `FRAME_BASE_URL`、热点关键字与公网模式。

**Step 2: Run test to verify it fails**

Run: `work/rlcd_companion/server/.venv/bin/python -m pytest work/rlcd_companion/server/tests/test_firmware_contract.py -q`

Expected: FAIL，提示缺少多 Wi-Fi / base URL 相关关键字。

### Task 2: 固件多 Wi-Fi 自动选择

**Files:**
- Modify: `work/rlcd_companion/firmware/rlcd_client/rlcd_client.ino`
- Modify: `work/rlcd_companion/firmware/rlcd_client/config.example.h`

**Implementation:**
- 增加 `WifiNetworkConfig` 结构体。
- 启动时扫描可见 Wi-Fi。
- 按配置顺序选择可见网络，支持 exact/contains 两种匹配。
- 对 contains 匹配使用扫描到的真实 SSID 发起连接。

**Validation:**
- 跑固件合同测试。
- 跑 Arduino 编译。

### Task 3: 配置生成脚本

**Files:**
- Modify: `work/rlcd_companion/scripts/write_firmware_config.sh`

**Implementation:**
- 保持原有交互式家里 Wi-Fi 配置。
- 支持 `HOTSPOT_SSID_CONTAINS` / `HOTSPOT_PASSWORD` 添加手机热点 profile。
- 支持 `FRAME_BASE_URL` 生成 `FRAME_URL` 和 `ACK_URL`。

**Validation:**
- 合同测试通过。
- 手动用 env 生成一次 `config.h`，确认不打印密码。

### Task 4: 公网中转脚本

**Files:**
- Create: `work/rlcd_companion/scripts/run_tunnel.sh`
- Create: `outputs/2026-06-15-rlcd-dual-network-runbook.md`

**Implementation:**
- `run_tunnel.sh` 只负责 Mac 到远程服务器的 SSH reverse tunnel。
- 文档包含 Nginx location 模板、Mac 启动命令、ESP32 配置命令、换 Wi-Fi 操作步骤。

**Validation:**
- `bash -n work/rlcd_companion/scripts/run_tunnel.sh`
- 不直接改远程服务器，等待 SSH 用户/端口确认。

### Task 5: 最小验证与烧录准备

**Commands:**
- `work/rlcd_companion/server/.venv/bin/python -m pytest work/rlcd_companion/server/tests/test_firmware_contract.py -q`
- `work/rlcd_companion/scripts/compile_firmware.sh`

**Burning:**
- 只有在确认最终 `FRAME_BASE_URL` 后再烧录公网模式配置。
- 如果只验证家里直连，可继续使用 `MAC_IP + RLCD_PORT` 生成配置并烧录。
