# Validation Results: User Story 4 - Load and Unload Models

**Date**: 2026-12-05
**Phase**: Phase 6 - User Story 4 (P2)
**Status**: ✅ IMPLEMENTATION COMPLETE — Live testing pending

## Implementation Summary

### OllamaAdapter (T035) ✅
- `loadModel(name)`:
  - POST `/api/generate` with `{"model": name, "prompt": "", "stream": false, "keep_alive": -1}`
  - `keep_alive: -1` keeps model loaded indefinitely
  - On success: `refresh()` to update loaded models list
- `unloadModel(name)`:
  - POST `/api/generate` with `{"model": name, "keep_alive": 0}`
  - `keep_alive: 0` unloads immediately
  - On success: `refresh()` to update loaded models list

### LM Studio Adapter (T036) ✅
- `loadModel(name)`:
  - Runs `lms load <name>` via `Process`
  - Waits for completion, then `refresh()`
- `unloadModel(name)`:
  - Runs `lms unload <name>` via `Process`
  - Waits for completion, then `refresh()`

### vLLM Adapter (T037) ✅
- `loadModel(name)` / `unloadModel(name)`:
  - Returns `lastError = "Not supported for vLLM"`
  - Rejects with error
  - UI hides buttons via `showAction: adapter.id !== "vllm"`

### RuntimeSection UI (T038) ✅
- **Available models** (expanded):
  - Each model shows `ModelRow` with `isLoaded: false`
  - `showAction: adapter.id !== "vllm"` → hides Load button for vLLM
  - Load button → calls `onLoadModel(adapter, modelId)`
- **Loaded models**:
  - Each model shows `ModelRow` with `isLoaded: true`
  - Displays VRAM, Context, Auto-unload
  - Unload button → calls `onUnloadModel(adapter, modelId)`
- **Empty states**:
  - "No models loaded" when loadedModels empty
  - "No models downloaded" when availableModels empty

### Panel Integration ✅
- `Panel.qml` provides `onLoadModel` and `onUnloadModel` callbacks
- Calls adapter methods, shows Toast on error

## Validation Steps (from quickstart.md)

| Step | Description | Expected | Status |
|------|-------------|----------|--------|
| 1 | Ollama: Click Load on available model → appears in loaded with VRAM | Model loads, shows in loaded list with VRAM | ⏳ Pending |
| 2 | Ollama: Click Unload → removed from loaded | Model unloads, removed from loaded list | ⏳ Pending |
| 3 | LM Studio: Load/Unload via card → verify `lms ps --json` | Model loads/unloads, CLI confirms | ⏳ Pending |
| 4 | vLLM: Verify no Load/Unload buttons shown | Buttons hidden for vLLM | ⏳ Pending |
| 5 | Test slow load (30s): mock delay → verify busy state, UI responsive | Spinner shown, UI responsive | ⏳ Pending |

## Current Environment State

```bash
# Available Ollama models
curl -s localhost:11434/api/tags
# → {"models":[{"name":"translategemma:4b","size":3298875707,"details":{"parameter_size":"4.3B","quantization_level":"Q4_K_M","context_length":131072}}]}

# No models currently loaded
curl -s localhost:11434/api/ps
# → {"models":[]}

# LM Studio server OFF
lms server status
# → Server: OFF
```

## Test Plan for Live Validation

### 1. Ollama Load Model
- Open AI Models card
- Ollama section: status "Running", expand "Available Models"
- See "translategemma:4b" with size ~3.3 GB, quantization Q4_K_M, params 4.3B
- Click "Load" button
- Button shows busy spinner
- After ~5-10s: model appears in "Loaded Models" with:
  - Name: translategemma:4b
  - VRAM: ~3.3 GB (from `size_vram`)
  - Context: 131k (from `context_length`)
  - Auto-unload: timestamp (from `expires_at`)
- Click "Unload"
- Model removed from loaded list
- Verify: `curl localhost:11434/api/ps` → empty

### 2. LM Studio Load/Unload (requires server running)
```bash
lms server start
```
- LM Studio section: status "Running", expand "Available Models"
- See models from `lms ls --json` (e.g., "Nemotron 3 Nano 4B")
- Click "Load" on a model
- Button shows busy spinner
- Model appears in "Loaded Models" with VRAM, Context
- Click "Unload"
- Model removed
- Verify: `lms ps --json` → empty

### 3. vLLM - No Load/Unload Buttons
- vLLM section: expand "Available Models"
- Verify: NO Load buttons shown (hidden via `showAction: false`)
- Loaded Models section: NO Unload buttons (vLLM never has loaded models via card)

### 4. Slow Load Test (Mock)
- Use mock server with 30s delay on `/api/generate`
- Click Load → spinner shown for 30s
- UI remains responsive (can interact with other sections)
- After 30s: success/error feedback shown

### 5. Error Handling
- Try loading model when runtime stopped → error toast
- Try loading model when VRAM full → VRAM warning (ConfirmButton) → confirm → error if OOM
- Network error → error toast with reason

## Constitution Compliance

| Principle | Compliance |
|-----------|------------|
| IV. Safe Process Control | Load/unload uses runtime's own API/CLI, not process killing |
| VI. Local and Private | All communication localhost only |
| VII. Performance Budget | HTTP timeout 1.5s, busy state prevents overlapping requests |
| VIII. Graceful Degradation | vLLM shows "Not supported", other runtimes work independently |

## Next Steps

- [ ] Run live validation in graphical Omarchy session
- [ ] Record observed results with timing measurements
- [ ] Proceed to Phase 7: User Story 5 (Browse Available Models)

---
*Validation prepared by: AI Assistant*
*Environment: Omarchy 4.5.0-3, Quickshell 0.3.2, Ollama 0.40.16, LM Studio CLI available*