# Validation Results: User Story 5 - Browse Available Models

**Date**: 2026-12-05
**Phase**: Phase 7 - User Story 5 (P3)
**Status**: ✅ IMPLEMENTATION COMPLETE — Live testing pending

## Implementation Summary

### OllamaAdapter (T040) ✅
- `refresh()` calls `/api/tags` and parses:
  - `size` → `sizeBytes` / `sizeHuman`
  - `details.quantization_level` → `quantization`
  - `details.parameter_size` → `parameterCount`
  - `details.context_length` → `contextLength`
- Available models include all metadata for ModelRow display

### LM Studio Adapter (T041) ✅
- `refresh()` runs `lms ls --json` and parses:
  - `sizeBytes` → `sizeBytes` / `sizeHuman`
  - `quantization.name` → `quantization`
  - `paramsString` → `parameterCount`
  - `displayName` → `name` (fallback to `modelKey`)
- Note: `contextLength` not available from `lms ls` (set to null)

### vLLM Adapter (T042) ✅
- `refresh()` populates `availableModels` from Config profiles:
  - Each profile → available model entry
  - Fields: `id` (profile name), `name` (profile name), `sizeHuman: "profile"`
  - Other metadata null (user-provided in profile if needed)

### RuntimeSection UI (T043) ✅
- **Expandable "Available Models" section** per runtime:
  - Arrow toggle (rotates 180° on expand)
  - Collapsed by default
- **When expanded**:
  - Repeater renders `ModelRow` for each available model
  - `isLoaded: false` → shows Load button (hidden for vLLM)
  - Shows: name, size, quantization, parameter count
  - Long names truncated with ellipsis (ModelRow `elide: Text.ElideRight`)
- **Empty state**:
  - "No models downloaded" when `availableModels` empty
  - Hidden for vLLM if profiles exist but none configured

## Validation Steps (from quickstart.md)

| Step | Description | Expected | Status |
|------|-------------|----------|--------|
| 1 | Ollama: Expand → verify all models with size/quantization/params | All models listed with metadata | ⏳ Pending |
| 2 | LM Studio: Expand → verify all models | All models from `lms ls --json` | ⏳ Pending |
| 3 | vLLM: Expand → verify profile models | One entry per configured profile | ⏳ Pending |
| 4 | Long name test: add model with 100+ char name → verify truncation + tooltip | Name truncated, tooltip shows full | ⏳ Pending |
| 5 | Empty test: remove all models → verify "No models downloaded" | EmptyState shown | ⏳ Pending |

## Current Environment State

```bash
# Ollama available models
curl -s localhost:11434/api/tags
# → {"models":[{"name":"translategemma:4b","size":3298875707,"details":{"parameter_size":"4.3B","quantization_level":"Q4_K_M","context_length":131072}}]}

# LM Studio (server OFF, but lms ls works)
lms ls --json
# → [{"modelKey":"nvidia/nemotron-3-nano-4b","displayName":"Nemotron 3 Nano 4B","sizeBytes":2837173509,"paramsString":"4.0B","quantization":{"name":"Q4_K_M","bits":4},"variants":[...]}]

# vLLM profiles (from config.toml - currently empty)
cat ~/.config/aicard/config.toml
# → profiles = [] (commented example only)
```

## Test Plan for Live Validation

### 1. Ollama Available Models
- Open AI Models card
- Ollama section: click arrow on "Available Models" → expands
- See "translategemma:4b" with:
  - Size: ~3.3 GB
  - Quantization: Q4_K_M
  - Params: 4.3B
  - Context: 131k
- Click Load button → loads model (tested in US4)

### 2. LM Studio Available Models
```bash
lms server start  # if needed
```
- LM Studio section: click arrow on "Available Models" → expands
- See models from `lms ls --json` (e.g., "Nemotron 3 Nano 4B")
- Fields: size (~2.8 GB), quantization (Q4_K_M), params (4.0B)
- Click Load button → loads model

### 3. vLLM Available Models
- Configure a profile in `~/.config/aicard/config.toml`:
```toml
[vllm]
profiles = [
  { name = "llama3-8b", command = "vllm", args = ["serve", "meta-llama/Llama-3-8B-Instruct", "--port", "8000"], port = 8000, env = {}, working_dir = "" },
]
```
- vLLM section: click arrow on "Available Models" → expands
- See "llama3-8b" with size "profile"
- NO Load button (hidden for vLLM)

### 4. Long Name Test
- Add a model with very long name (or test with existing long model names)
- Verify: name truncated with ellipsis in list
- Hover → tooltip shows full name (ModelRow has `elide: Text.ElideRight` but no tooltip yet - may need enhancement)

### 5. Empty State Test
- Remove all Ollama models: `ollama rm translategemma:4b`
- Expand "Available Models" → see "No models downloaded"
- LM Studio: `lms ls` empty → "No models downloaded"
- vLLM: no profiles configured → "No models downloaded" (or hidden)

## Known Limitations

1. **LM Studio context length** - Not available from `lms ls --json` (only from `/v1/models` or loaded models)
2. **vLLM profile metadata** - Only profile name available; user could add size/quantization to profile config if needed
3. **Tooltip for long names** - ModelRow uses `elide: Text.ElideRight` but no hover tooltip implemented yet
4. **Profile selector UI** - Not yet implemented (needed for vLLM start)

## Next Steps

- [ ] Run live validation in graphical Omarchy session
- [ ] Record observed results with screenshots
- [ ] Proceed to Phase 8: User Story 6 (GPU Memory Monitoring and VRAM Warning)

---
*Validation prepared by: AI Assistant*
*Environment: Omarchy 4.5.0-3, Quickshell 0.3.2, Ollama 0.40.16, LM Studio CLI available*