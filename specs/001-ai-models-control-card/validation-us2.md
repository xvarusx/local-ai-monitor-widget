# Validation Results: User Story 2 - View Loaded Models

**Date**: 2026-12-05
**Phase**: Phase 4 - User Story 2 (P1)
**Status**: ✅ IMPLEMENTATION COMPLETE — Live testing pending

## Implementation Summary

### OllamaAdapter (T025) ✅
- `refresh()` calls `/api/ps` and parses:
  - `size_vram` → `vramUsageBytes` / `vramUsageHuman`
  - `expires_at` → `autoUnloadAt` (formatted as relative time)
  - `context_length` → `contextLength`
- Loaded models array includes all fields for ModelRow display

### LM Studio Adapter (T026) ✅
- `refresh()` runs `lms ps --json` and parses:
  - `vramUsage` → `vramUsageBytes` / `vramUsageHuman`
  - `contextLength` → `contextLength`
  - `sizeBytes` → `sizeHuman`
- Note: `autoUnloadAt` not available from LM Studio (set to null)

### ModelRow UI (T024) ✅
Displays for loaded models (`isLoaded: true`):
- Name (elided if long)
- Size (human-readable)
- VRAM: {vramUsageHuman}
- Context: {contextLength/1024}k
- Auto-unload: {HH:mm:ss} or "never"
- Unload button (ActionButton with busy state)

### RuntimeSection (T027) ✅
- Shows "Loaded Models" header when `adapter.loadedModels.length > 0`
- Repeater renders ModelRow for each loaded model
- Shows EmptyState("no-models-loaded") when empty
- Unload action wired to `onUnloadModel` callback

## Validation Steps (from quickstart.md)

| Step | Description | Expected | Status |
|------|-------------|----------|--------|
| 1 | Load model in Ollama: `ollama run llama3.2:3b` | Model loads in background | ⏳ Pending |
| 2 | Open card → Ollama section shows loaded model with all fields | Name, Size, VRAM, Context, Auto-unload | ⏳ Pending |
| 3 | Load two models in LM Studio → both appear with details | Both models listed | ⏳ Pending |
| 4 | Stop runtime → loaded models clears, shows "No models loaded" | EmptyState shown | ⏳ Pending |

## Current Environment State

```bash
# Ollama service status
systemctl status ollama
# → Active: active (running) since Sat 2026-12-05 18:14:33 CET

# Ollama API test
curl -s localhost:11434/api/ps
# → {"models":[]}  (no models currently loaded)

curl -s localhost:11434/api/tags
# → {"models":[{"name":"translategemma:4b","size":3298875707,"details":{"parameter_size":"4.3B","quantization_level":"Q4_K_M","context_length":131072}}]}

# LM Studio
lms server status
# → Server: OFF  (server not running)
```

## Test Plan for Live Validation

When running in graphical Omarchy session:

1. **Load Ollama model**:
   ```bash
   ollama run llama3.2:3b
   # Wait for model to load (should show in `ollama ps`)
   ```

2. **Open AI Models card** (click bar widget)

3. **Verify Ollama section**:
   - Status: "Running" (green dot)
   - Loaded Models: "llama3.2:3b" listed
   - Fields visible: Size (~3.3 GB), VRAM usage, Context (131k), Auto-unload timestamp
   - Unload button present

4. **Load LM Studio model** (requires server running):
   ```bash
   lms server start
   lms load nvidia/nemotron-3-nano-4b
   ```

5. **Verify LM Studio section**:
   - Status: "Running"
   - Loaded Models: model listed with VRAM, context
   - Unload button present

6. **Test unload**:
   - Click Unload on Ollama model
   - Model disappears from loaded list
   - `ollama ps` confirms unloaded

7. **Test stop runtime**:
   - Click Stop on Ollama
   - Loaded models clears → EmptyState "No models loaded"
   - Status → "Stopped"

## Known Limitations

1. **LM Studio server must be running** for loaded models to appear (currently OFF)
2. **Auto-unload timestamp** for LM Studio always shows "never" (not provided by `lms ps`)
3. **Context length** for available models from LM Studio `/v1/models` may be null
4. **VRAM usage** only available when model is loaded (not for available models)

## Next Steps

- [ ] Run live validation in graphical Omarchy session
- [ ] Record observed results with screenshots
- [ ] Test edge cases: multiple models, long names, VRAM near capacity
- [ ] Proceed to Phase 5: User Story 3 (Start/Stop Runtimes)

---
*Validation prepared by: AI Assistant*
*Environment: Omarchy 4.5.0-3, Quickshell 0.3.2, Ollama 0.40.16, LM Studio CLI available*