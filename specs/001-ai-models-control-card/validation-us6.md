# Validation Results: User Story 6 - GPU Memory Monitoring and VRAM Warning

**Date**: 2026-12-05
**Phase**: Phase 8 - User Story 6 (P3)
**Status**: ✅ IMPLEMENTATION COMPLETE — Live testing pending

## Implementation Summary

### VramBar (T045) ✅
- Horizontal progress bar at top of panel
- Shows: "used / total GB (usage%)" + temperature
- Format: "875 / 4096 MB (46°C)" using monospace font
- Color: green → yellow → red based on usage %
- Updates via `GpuMemory.gpuStatusChanged` signal (every 2s)

### ConfirmButton (T047) ✅
- Two-state: first click shows warning + "Confirm" button; second click executes
- Uses `ThemeAdapter` urgent color for warning
- Auto-dismisses after 10s if no second click
- Keyboard accessible (Tab/Enter)

### VRAM Warning Logic (T046) ✅
- **Before Start Runtime**:
  - Estimates base VRAM per runtime: Ollama ~1.5 GB, LM Studio ~1 GB, vLLM ~2 GB
  - Compares: `estimated > freeVram * threshold / 100` (default threshold 80%)
  - If exceeded: shows ConfirmButton with message
- **Before Load Model**:
  - Uses model `sizeBytes` from metadata (or runtime base estimate)
  - Same comparison logic
  - Shows ConfirmButton with model-specific message
- **Warning Message Format**:
  - "This will likely exceed available VRAM (X / Y GB used, ~Z GB needed for start/runtime)"
  - Includes used/total/free VRAM numbers
- **Two-Click Confirmation**:
  - First click: shows warning text + "Confirm" button
  - Second click: executes the action
  - Cancel button on first click
  - Auto-dismisses after 10s
  - Warning reappears on next attempt (not suppressed)

## Validation Steps (from quickstart.md)

| Step | Description | Expected | Status |
|------|-------------|----------|--------|
| 1 | Observe VramBar → updates every 2-3s with used/total/temp | Live updating bar | ⏳ Pending |
| 2 | Fill VRAM (load large model) → start another runtime → warning appears with numbers | Warning modal with VRAM numbers | ⏳ Pending |
| 3 | Click Confirm → action proceeds | Action executes after confirm | ⏳ Pending |
| 4 | Dismiss warning, click again → warning reappears | Warning not suppressed | ⏳ Pending |
| 5 | Two-runtime VRAM test: Start Ollama + LM Studio → verify combined VRAM shown | Combined VRAM in bar | ⏳ Pending |

## Current Environment State

```bash
# GPU: GTX 1650 (4 GB VRAM)
nvidia-smi --query-gpu=memory.used,memory.total,temperature.gpu --format=csv,noheader,nounits
# → NVIDIA GeForce GTX 1650, 875, 4096, 46

# Free VRAM: ~3.2 GB (4096 - 875 MB)
# Threshold: 80% of free = ~2.56 GB
# Ollama base estimate: 1.5 GB → would trigger warning if free < ~1.875 GB
# LM Studio base estimate: 1.0 GB → would trigger warning if free < ~1.25 GB
```

## Test Plan for Live Validation

### 1. VramBar Live Updates
- Open AI Models card
- Observe VramBar at top of panel
- Format: "875 / 4096 MB (46°C)" in monospace font
- Bar color: green (21% usage)
- Wait 2-3s → bar updates automatically
- Load a model in Ollama → bar usage increases

### 2. VRAM Warning on Start
- Fill VRAM by loading large model (e.g., 3B+ param model)
- Free VRAM drops below threshold
- Click "Start" on another runtime (e.g., LM Studio)
- ConfirmButton modal appears:
  - Warning text with used/total/needed GB
  - "Confirm" button + "Cancel" button
- Click "Cancel" → modal dismisses, no action
- Click "Start" again → warning reappears
- Click "Confirm" → runtime starts

### 3. VRAM Warning on Load Model
- Free VRAM low
- Expand "Available Models" on a runtime
- Click "Load" on a large model
- ConfirmButton appears with model-specific message
- "This will likely exceed available VRAM (X/Y GB used, ~Z GB needed for load MODEL_NAME)"
- Click "Confirm" → model loads

### 4. Warning Not Suppressed
- Trigger warning (low VRAM)
- Click "Cancel" or dismiss modal
- Click same action again → warning appears again
- Verify: not a one-time suppression

### 5. Two-Runtime Combined VRAM
- Start Ollama (loads model) → VRAM increases
- Start LM Studio (loads model) → VRAM increases further
- VramBar shows combined usage
- Verify: total used reflects both runtimes

### 5. Threshold Configuration
- Default threshold: 80% (from config.toml)
- Can be changed in `~/.config/aicard/config.toml`:
```toml
[ui]
vram_warning_threshold_percent = 80
```

## Constitution Compliance

| Principle | Compliance |
|-----------|------------|
| VII. Performance Budget | VramBar updates via GpuMemory signal (no polling), check only on action |
| VIII. Graceful Degradation | Warning doesn't block if GpuMemory unavailable |
| III. Verify, Don't Assume | Uses actual `nvidia-smi` free VRAM, model sizes from runtime metadata |

## Next Steps

- [ ] Run live validation in graphical Omarchy session
- [ ] Record observed results with timing measurements
- [ ] Proceed to Phase 9: User Story 7 (Theme and Rounding Fidelity)

---
*Validation prepared by: AI Assistant*
*Environment: Omarchy 4.5.0-3, Quickshell 0.3.2, GTX 1650 (4GB VRAM), nvidia-smi streaming*