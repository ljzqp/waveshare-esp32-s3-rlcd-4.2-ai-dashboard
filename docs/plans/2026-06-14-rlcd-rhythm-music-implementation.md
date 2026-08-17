# RLCD Rhythm Music Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Make the rhythm timeline self-explanatory and show current Mac music playback on the RLCD dashboard.

**Architecture:** Add a small `MusicStatus` model to `DashboardState`, fetch it through a cached Mac integration in `data_sources.py`, and render it as a compact one-line status in the left column. Keep the timeline rendering pure and testable through helper functions.

**Tech Stack:** Python, FastAPI, Pillow, pytest, macOS AppleScript via `osascript`.

---

### Task 1: Model and Tests

**Files:**
- Modify: `work/rlcd_companion/server/models.py`
- Modify: `work/rlcd_companion/server/tests/test_renderer.py`
- Modify: `work/rlcd_companion/server/tests/test_app.py`

**Steps:**
1. Add tests for compact focus label formatting.
2. Add tests that music status appears in `/state`.
3. Run targeted tests and verify they fail because the new model/helper does not exist yet.
4. Add `MusicStatus` dataclass and `DashboardState.music`.
5. Re-run targeted tests.

### Task 2: Music Integration

**Files:**
- Create: `work/rlcd_companion/server/integrations/music.py`
- Modify: `work/rlcd_companion/server/data_sources.py`
- Test: `work/rlcd_companion/server/tests/test_music.py`

**Steps:**
1. Write tests for parsing AppleScript output and fallback status.
2. Run tests and verify failure.
3. Implement `fetch_music_status()` with safe timeouts and no hard failure on missing apps.
4. Cache music status for 10 seconds in `data_sources.py`.
5. Re-run music tests.

### Task 3: Renderer Layout

**Files:**
- Modify: `work/rlcd_companion/server/renderer.py`
- Test: `work/rlcd_companion/server/tests/test_renderer.py`

**Steps:**
1. Add a test for the compact focus label.
2. Update timeline title, labels, and legend.
3. Move focus label into one line.
4. Add one-line music rendering in the left column.
5. Generate preview and inspect it visually.

### Task 4: Verification and Service Restart

**Files:**
- Output: `outputs/2026-06-14-rlcd-rhythm-music-preview.png`

**Steps:**
1. Run `pytest -q`.
2. Restart the local RLCD service on port 8787.
3. Generate `preview.png`.
4. Inspect the preview image for overlap.
5. Confirm `/state` includes `music`.
