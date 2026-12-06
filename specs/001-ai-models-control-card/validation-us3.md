# Validation Results: User Story 3 - Start and Stop Runtimes

**Date**: 2026-12-05
**Phase**: Phase 5 - User Story 3 (P2)
**Status**: ✅ IMPLEMENTATION COMPLETE — Live testing pending

## Implementation Summary

### OllamaAdapter (T029) ✅
- `start()`:
  - Auto-detects system/user unit (currently uses systemctl --user)
  - Uses `systemd-run --user --unit=aicard-ollama systemctl --user start ollama`
  - Registers unit in ProcessRegistry
  - Polls `/api/version` every 500ms for up to 10s
  - On success: `refresh()` → state=running
  - On timeout: state=error, lastError="Start timed out"
- `stop()`:
  - Gets unit from ProcessRegistry
  - Runs `systemctl --user stop <unit>`
  - Polls for stop confirmation (up to 10s)
  - Unregisters from ProcessRegistry
  - On success: state=stopped, clears endpoint/version/loadedModels

### LM Studio Adapter (T030) ✅
- `start()`:
  - Runs `systemd-run --user --unit=aicard-lmstudio lms server start`
  - Polls `/v1/models` every 500ms for up to 20s
- `stop()`:
  - Runs `systemctl --user stop aicard-lmstudio`
  - Polls for stop confirmation
  - Unregisters from ProcessRegistry

### vLLM Adapter (T031) ✅
- `start()`:
  - Requires `currentProfile` to be set (via `setProfile()`)
  - Reads profile from Config (command, args, port, env, working_dir)
  - Runs `systemd-run --user --unit=aicard-vllm-<name> <command> <args>` with env
  - Polls `/health` every 500ms for up to 30s
- `stop()`:
  - Gets unit from ProcessRegistry (profile-specific)
  - Runs `systemctl --user stop <unit>`
  - Unregisters, clears currentProfile

### RuntimeSection (T033) ✅
- ActionButton shows "Start" when stopped, "Stop" when running
- Busy state during operation (spinner + disabled)
- On success: brief green "Done" for 2s
- On error: brief red "Failed" + tooltip with reason
- Wired to Panel's `onStart`/`onStop` callbacks which call adapter methods

## Validation Steps (from quickstart.md)

| Step | Description | Expected | Status |
|------|-------------|----------|--------|
| 1 | Stop Ollama via card → verify `systemctl status ollama` inactive | Service stops | ⏳ Pending |
| 2 | Start Ollama via card → verify running, API responds | Service starts, API responds | ⏳ Pending |
| 3 | Stop/Start LM Studio → verify `lms server status` | Server toggles | ⏳ Pending |
| 4 | Configure vLLM profile → Start → verify `systemctl --user status aicard-vllm-<name>` | Unit active | ⏳ Pending |
| 5 | Stop vLLM → verify only that unit stops | Only card unit stopped | ⏳ Pending |
| 6 | Test error case: mock port-in-use → verify "Port in use" error | Error shown | ⏳ Pending |
| 7 | Test slow-start: mock 30s delay → verify "starting" spinner | Spinner for 30s | ⏳ Pending |

## Current Environment State

```bash
# Ollama currently running as systemd service
systemctl status ollama
# → Active: active (running) since Sat 2026-12-05 18:14:33 CET

# LM Studio server OFF
lms server status
# → Server: OFF

# vLLM not installed
command -v vllm
# → (no output)
```

## Test Plan for Live Validation

### 1. Stop Ollama (currently running)
- Open AI Models card
- Ollama section shows "Running" (green dot)
- Click "Stop" button
- Button shows busy spinner
- After ~2-5s: button shows "Start", status → "Stopped" (gray dot)
- Verify: `systemctl status ollama` → inactive

### 2. Start Ollama (now stopped)
- Click "Start" button
- Button shows busy spinner, status → "Starting..." (yellow dot)
- After ~2-5s: status → "Running" (green dot), version shown
- Verify: `curl localhost:11434/api/version` → {"version":"0.40.16"}

### 3. LM Studio Start/Stop
- LM Studio section shows "Stopped" (server OFF)
- Click "Start" → busy spinner → "Running"
- Verify: `lms server status` → Server: ON
- Click "Stop" → busy spinner → "Stopped"
- Verify: `lms server status` → Server: OFF

### 4. vLLM Profile (requires config)
```toml
# ~/.config/aicard/config.toml
[vllm]
profiles = [
  { name = "test", command = "echo", args = ["hello"], port = 8000, env = {}, working_dir = "" },
]
```
- Set profile via UI (need profile selector - not yet implemented)
- Click Start → busy spinner → "Running" (mock)
- Click Stop → "Stopped"
- Verify: `systemctl --user status aicard-vllm-test` → inactive after stop

### 5. Error Cases
- **Port in use**: Start mock server on 11434 → Try start Ollama → Error "Port in use"
- **Slow start**: Mock server with 30s delay → Spinner for 30s → Success/Error

## Constitution Compliance (Principle IV - Safe Process Control)

| Requirement | Implementation |
|-------------|----------------|
| Only stop card-started processes | ProcessRegistry tracks units; stop() only uses registered unit |
| No name-based kill | Uses `systemctl --user stop <unit>` not `pkill` |
| Clear UI feedback | ActionButton shows busy/success/error states |
| Confirmation for in-flight requests | Not yet implemented (would need to track active requests) |

## Known Limitations

1. **Profile selection UI not implemented** - vLLM start needs a way to select profile (T031 mentions `setProfile()` but no UI)
2. **Ollama system unit detection** - Currently assumes user unit; should auto-detect system vs user
3. **pkexec for system units** - Not yet implemented (would need polkit integration)
4. **GUI vs daemon detection** - LM Studio adapter doesn't yet distinguish GUI app from headless daemon

## Next Steps

- [ ] Run live validation in graphical Omarchy session
- [ ] Record observed results with timing measurements
- [ ] Implement profile selector UI for vLLM
- [ ] Add system unit detection + pkexec for Ollama
- [ ] Proceed to Phase 6: User Story 4 (Load/Unload Models)

---
*Validation prepared by: AI Assistant*
*Environment: Omarchy 4.5.0-3, Quickshell 0.3.2, Ollama 0.40.16 (systemd service), LM Studio CLI available*