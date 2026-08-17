# RLCD Rhythm Companion Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Add rhythm timeline, next-focus-slot guidance, Feishu message summary slot, and companion copy to the RLCD screen.

**Architecture:** Extend the existing Mac-side state model and renderer only. ESP32 continues polling `/frame.bin`; no firmware changes are required.

**Tech Stack:** Python, FastAPI, Pillow, pytest.

---

### Task 1: Add Feishu Message Summary Model

**Files:**
- Modify: `work/rlcd_companion/server/models.py`
- Modify: `work/rlcd_companion/server/app.py`
- Test: `work/rlcd_companion/server/tests/test_app.py`

**Steps:**

1. Add `FeishuMessageSummary` dataclass.
2. Add `feishu_messages` field to `DashboardState`.
3. Add memory-backed `/feishu/messages` endpoint.
4. Test that posting a summary affects `/state`.

### Task 2: Add Rhythm Helpers

**Files:**
- Modify: `work/rlcd_companion/server/renderer.py`
- Test: `work/rlcd_companion/server/tests/test_renderer.py`

**Steps:**

1. Add helper that classifies current schedule gap.
2. Add helper that builds short companion copy.
3. Test no-meeting, short-gap, deep-work, and in-meeting cases.

### Task 3: Update Layout

**Files:**
- Modify: `work/rlcd_companion/server/renderer.py`
- Test: `work/rlcd_companion/server/tests/test_renderer.py`

**Steps:**

1. Draw rhythm timeline in right panel.
2. Draw next focus slot below timeline.
3. Reduce schedule list to 3 rows.
4. Draw Feishu message summary in left panel.
5. Run renderer smoke tests.

### Task 4: Verify End To End

**Files:**
- Modify: `outputs/2026-06-14-rlcd-data-flow.md`
- Modify: `outputs/2026-06-14-rlcd-desk-companion-runbook.md`

**Steps:**

1. Run all server tests.
2. Restart RLCD server.
3. Hit `/preview.png`, `/state`, `/feishu/messages`.
4. Update docs with new display and data flow.
