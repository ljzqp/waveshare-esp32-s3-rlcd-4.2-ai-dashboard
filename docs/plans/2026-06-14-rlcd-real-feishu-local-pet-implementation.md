# RLCD Real Feishu And Local Pet Animation Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Replace sample Feishu meetings with real calendar data, add weekend fallback to next Monday, and move pet animation frames to the ESP32 firmware.

**Architecture:** Keep the Mac service as the data and full-frame renderer, but add agenda metadata and a pet-state response header. The ESP32 still fetches the full frame on its normal interval, then locally redraws the pet region from built-in pixel frames between network fetches.

**Tech Stack:** Python, FastAPI, Pillow, pytest, lark-cli, Arduino C++ for ESP32-S3.

---

### Task 1: Real Feishu Agenda

**Files:**
- Modify: `work/rlcd_companion/server/models.py`
- Modify: `work/rlcd_companion/server/integrations/feishu.py`
- Modify: `work/rlcd_companion/server/data_sources.py`
- Modify: `work/rlcd_companion/server/renderer.py`
- Test: `work/rlcd_companion/server/tests/test_feishu_parse.py`
- Test: `work/rlcd_companion/server/tests/test_renderer.py`

**Steps:**
1. Write failing tests for ISO datetime parsing from `calendar +agenda`.
2. Write failing tests for weekend-empty fallback to next Monday.
3. Add agenda metadata to `DashboardState`.
4. Implement date-bounded `lark-cli calendar +agenda --start YYYY-MM-DD --end YYYY-MM-DD --format json --as user`.
5. Update renderer labels: `今天有N场会` vs `周一有N场会`, `今日日程` vs `周一日程`.
6. Enable real Feishu by default in `run_server.sh` while keeping unit tests isolated.

### Task 2: Pet State Header

**Files:**
- Modify: `work/rlcd_companion/server/app.py`
- Test: `work/rlcd_companion/server/tests/test_app.py`

**Steps:**
1. Write failing test that `/frame.bin` includes `X-RLCD-Pet-State`.
2. Add a small response header using the same `choose_pet_state()` logic as the preview.
3. Keep `/preview.png` unchanged for browser previews.

### Task 3: ESP32 Local Pet Animation

**Files:**
- Modify: `work/rlcd_companion/firmware/rlcd_client/rlcd_client.ino`
- Modify: `work/rlcd_companion/firmware/rlcd_client/config.example.h`
- Modify: `work/rlcd_companion/scripts/write_firmware_config.sh`

**Steps:**
1. Add `PET_ANIMATION_MS` config, default 1000ms.
2. Read `X-RLCD-Pet-State` from the frame HTTP response.
3. After drawing the downloaded frame, clear the pet area and draw the local animated pet.
4. In `loop()`, redraw the cached frame plus the next local pet frame every `PET_ANIMATION_MS` without fetching Mac data.
5. Keep network frame fetch interval unchanged.

### Task 4: Verification

**Files:**
- Output: `outputs/2026-06-14-rlcd-real-feishu-local-pet-preview.png`

**Steps:**
1. Run server tests: `.venv/bin/pytest -q`.
2. Compile firmware: `work/rlcd_companion/scripts/compile_firmware.sh`.
3. Restart Mac service.
4. Generate preview image.
5. Verify real Feishu data with `/state`.
6. Flash firmware and confirm serial/service logs show frame fetches.
