---
name: rlcd-desk-companion
description: Install, configure, flash, and troubleshoot the ESP32-S3-RLCD-4.2 desk companion project. Use when a user wants Codex to help replicate the RLCD desktop screen from GitHub, run the Mac service, configure Wi-Fi, flash firmware, connect Feishu/Lark calendar data, verify /preview.png and /frame.bin, or debug common ESP32-S3-RLCD-4.2 setup issues.
---

# RLCD 桌面小伙伴安装

## Overview

Use this skill to guide a beginner through installing the RLCD desk companion. The project architecture is Mac-side data aggregation/rendering plus an ESP32-S3-RLCD-4.2 display client.

## Rules

- Answer in Chinese when helping Chinese users.
- Do not ask the user to paste Wi-Fi passwords, Feishu secrets, or public tunnel tokens into chat.
- Prefer running the project scripts over rewriting commands from memory.
- For compile, flash, serial monitor, and `/frame.bin` verification, read `skills/rlcd-flash/SKILL.md` and use its script when available.
- Do not claim flashing is complete until there is evidence: Arduino upload succeeded, `/frame.bin` is `200 15000`, and the server log shows the device requesting `/frame.bin`.
- If RLCD status reporting fails, continue the real installation task and mention the status-sync failure only as side information.

## Workflow

1. Confirm the user has the required hardware:
   - Waveshare ESP32-S3-RLCD-4.2.
   - Data-capable USB-C cable.
   - Mac.
   - 2.4GHz Wi-Fi or phone hotspot.
2. Confirm the repository root contains `work/rlcd_companion`.
3. Run:
   ```bash
   work/rlcd_companion/scripts/doctor.sh
   ```
4. Start Mac preview mode first:
   ```bash
   RLCD_FEISHU_ENABLED=0 work/rlcd_companion/scripts/run_server.sh
   ```
   Verify `http://127.0.0.1:8787/preview.png`.
5. Verify frame bytes:
   ```bash
   curl -sS -o /tmp/rlcd-frame.bin -w "%{http_code} %{size_download}\n" \
     "http://127.0.0.1:8787/frame.bin?battery=88"
   ```
   Expected: `200 15000`.
6. Configure firmware by running `write_firmware_config.sh`. Let the user type secrets locally:
   ```bash
   work/rlcd_companion/scripts/write_firmware_config.sh
   ```
7. Compile:
   ```bash
   work/rlcd_companion/scripts/compile_firmware.sh
   ```
8. Detect serial port:
   ```bash
   arduino-cli board list
   ```
9. Flash:
   ```bash
   PORT=/dev/cu.usbmodemXXXX work/rlcd_companion/scripts/flash_firmware.sh
   ```
10. Verify the running screen:
    - `tail -f work/rlcd_companion/server/rlcd_server.log`
    - Look for `GET /frame.bin?... 200 OK`.
11. Enable Feishu only after the screen loop is working:
    ```bash
    /opt/homebrew/bin/lark-cli doctor
    work/rlcd_companion/scripts/run_server.sh
    ```

## Reference Docs

Read only the doc needed for the current step:

- Beginner flow: `docs/getting-started.md`
- Buying list: `docs/buying-list.md`
- Common troubleshooting: `docs/qa.md`
