# RLCD 安装流程参考

Use this file only when the user asks for a step-by-step install.

Order:

1. Run `work/rlcd_companion/scripts/doctor.sh`.
2. Start `RLCD_FEISHU_ENABLED=0 work/rlcd_companion/scripts/run_server.sh`.
3. Open `http://127.0.0.1:8787/preview.png`.
4. Verify `/frame.bin` returns `200 15000`.
5. Run `write_firmware_config.sh`.
6. Run `compile_firmware.sh`.
7. Run `arduino-cli board list`.
8. Run `PORT=<serial> flash_firmware.sh`.
9. Watch `work/rlcd_companion/server/rlcd_server.log` for ESP32 `/frame.bin` requests.
10. Enable Feishu after the display loop works.

Never collect secrets in chat. Have the user type Wi-Fi and token values into the terminal prompt or environment variables locally.
