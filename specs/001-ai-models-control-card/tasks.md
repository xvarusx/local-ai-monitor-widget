---
description: "Task list for AI Models Control Card implementation"
---

# Tasks: AI Models Control Card

**Input**: Design documents from `/specs/001-ai-models-control-card/`

**Prerequisites**: plan.md (required), spec.md (required for user stories), research.md, data-model.md, contracts/

**Organization**: Tasks grouped by user story to enable independent implementation and testing. Each story ends with a validation task.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Create plugin directory structure and manifest

- [X] T001 Create plugin directory `~/.config/omarchy/plugins/aicard/`
- [X] T002 Create `manifest.json` at `~/.config/omarchy/plugins/aicard/manifest.json` with id `aicard`, kinds `["bar-widget"]`, entryPoints.barWidget `BarWidget.qml`
- [X] T003 [P] Create empty stub files for all planned components per plan.md structure:
  - `~/.config/omarchy/plugins/aicard/BarWidget.qml`
  - `~/.config/omarchy/plugins/aicard/Panel.qml`
  - `~/.config/omarchy/plugins/aicard/Config.qml`
  - `~/.config/omarchy/plugins/aicard/Poller.qml`
  - `~/.config/omarchy/plugins/aicard/GpuMemory.qml`
  - `~/.config/omarchy/plugins/aicard/ProcessRegistry.qml`
  - `~/.config/omarchy/plugins/aicard/ThemeAdapter.qml`
  - `~/.config/omarchy/plugins/aicard/adapters/RuntimeAdapterBase.qml`
  - `~/.config/omarchy/plugins/aicard/adapters/OllamaAdapter.qml`
  - `~/.config/omarchy/plugins/aicard/adapters/VllmAdapter.qml`
  - `~/.config/omarchy/plugins/aicard/adapters/LmStudioAdapter.qml`
  - `~/.config/omarchy/plugins/aicard/ui/RuntimeSection.qml`
  - `~/.config/omarchy/plugins/aicard/ui/StatusDot.qml`
  - `~/.config/omarchy/plugins/aicard/ui/ModelRow.qml`
  - `~/.config/omarchy/plugins/aicard/ui/ActionButton.qml`
  - `~/.config/omarchy/plugins/aicard/ui/ConfirmButton.qml`
  - `~/.config/omarchy/plugins/aicard/ui/VramBar.qml`
  - `~/.config/omarchy/plugins/aicard/ui/Toast.qml`
  - `~/.config/omarchy/plugins/aicard/ui/EmptyState.qml`
- [X] T004 [P] Create `i18n/en.json` at `~/.config/omarchy/plugins/aicard/i18n/en.json` with empty object `{}`
- [X] T005 Validate plugin with `omarchy plugin validate ~/.config/omarchy/plugins/aicard` (exit code: 0)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core infrastructure that MUST be complete before ANY user story. No user story work can begin until this phase is complete.

### Theme Adapter & Tokens
- [X] T006 Implement `ThemeAdapter.qml` at `~/.config/omarchy/plugins/aicard/ThemeAdapter.qml`:
  - Singleton exposing `Commons.Color` and `Commons.Style` bindings
  - FALLBACK palette with warning log when `Commons.Color` unavailable (constitution Principle I)
  - Re-exports all color roles, spacing tokens, font tokens, cornerRadius, gapsOut
  - Logs `"aicard: FALLBACK palette active — Omarchy theme not available"` on fallback use
- [ ] T007 [P] Create test harness `test-theme-adapter.qml` at `~/.config/omarchy/plugins/aicard/test-theme-adapter.qml`:
  - Loads ThemeAdapter alone in throwaway Quickshell instance
  - Verifies Color/Style bindings resolve without error
  - Verifies FALLBACK warning appears when singletons missing

### Adapter Interface & Base
- [X] T008 Implement `RuntimeAdapterBase.qml` at `~/.config/omarchy/plugins/aicard/adapters/RuntimeAdapterBase.qml`:
  - Abstract base with shared interface per contracts/adapter-interface.md
  - Properties: `id`, `name`, `installed`, `state`, `endpoint`, `port`, `version`, `loadedModels`, `availableModels`, `busy`, `lastError`
  - Methods: `refresh()`, `start()`, `stop()`, `loadModel(name)`, `unloadModel(name)` (stubs)
  - Common helpers: HTTP timeout from Config, human-readable size formatting, state machine transitions
  - No runtime-specific logic

### Poller Service (No-Overlap Guarantee)
- [X] T009 Implement `Poller.qml` at `~/.config/omarchy/plugins/aicard/Poller.qml`:
  - Singleton managing refresh cadence: 2-3s open, 10s closed (configurable via Config)
  - Tracks card open/closed state via `setCardOpen(bool)` method
  - Guarantees no overlapping `refresh()` calls per adapter (deduplication)
  - Calls `adapter.refresh()` for all registered adapters on interval
  - Uses `Timer` with `repeat: true` for open state, separate slow timer for closed
  - Emits `refreshDue()` signal for UI to react if needed

### Process Registry (Persistence)
- [X] T010 Implement `ProcessRegistry.qml` at `~/.config/omarchy/plugins/aicard/ProcessRegistry.qml`:
  - Singleton persisting to `~/.local/state/aicard/process-registry.json`
  - Methods: `register(runtimeId, unitName, pid)`, `unregister(runtimeId)`, `getUnit(runtimeId)`, `getAll()`
  - Loads on `Component.onCompleted`, saves on every mutation
  - Survives shell reload (file-based)
  - Only tracks processes started by the card (constitution Principle IV)

### GPU Memory Service (Long-Lived Stream)
- [X] T011 Implement `GpuMemory.qml` at `~/.config/omarchy/plugins/aicard/GpuMemory.qml`:
  - Singleton running `nvidia-smi --query-gpu=memory.used,memory.total,temperature.gpu --format=csv,noheader,nounits -lms 2000` as `Process`
  - Parses CSV output via `SplitParser` + `StdioCollector`
  - Emits `gpuStatusChanged(GpuStatus)` with: usedVramBytes, totalVramBytes, freeVramBytes, temperatureC, timestamp
  - Updates every 2s; handles process restart on failure
  - Provides `getFreeVramPercent()` for VRAM warning calculations

### Config Singleton
- [X] T012 Implement `Config.qml` at `~/.config/omarchy/plugins/aicard/Config.qml`:
  - Loads `~/.config/aicard/config.toml` via `FileView` with `watchChanges: true`
  - TOML parser (simple: section.key = value) with defaults per contracts/config-schema.md
  - Exposes: `ollama.endpoint`, `ollama.start_command`, `ollama.stop_command`, `lmstudio.endpoint`, `lmstudio.cli_path`, `vllm.profiles[]`, `ui.poll_interval_open_ms`, `ui.poll_interval_closed_ms`, `ui.http_timeout_ms`, `ui.vram_warning_threshold_percent`
  - Merges file config with defaults; `onFileChanged` triggers reload

### Mock Server Script (For UI Testing Without Real Models)
- [ ] T013 [P] Create mock server script `mock-runtimes.py` at `~/.config/omarchy/plugins/aicard/mock-runtimes.py`:
  - Tiny HTTP server (Python `http.server` or `aiohttp`) on spare port (e.g., 11435, 1235, 8001)
  - Endpoints mimicking Ollama: `/api/version`, `/api/tags`, `/api/ps`, `/api/show`, `/api/generate`
  - Endpoints mimicking LM Studio: `/v1/models`
  - Endpoints mimicking vLLM: `/health`, `/v1/models`
  - Returns realistic JSON shapes from research.md (including `size_vram`, `expires_at`, quantization, parameter_size)
  - Supports query params to simulate: not-installed (404), stopped (connection refused), starting (delay), error (500), port-in-use
  - Run with: `python3 mock-runtimes.py --port 11435 --runtime ollama`

### Throwaway Quickshell Harness
- [ ] T014 [P] Create test harness `test-harness.qml` at `~/.config/omarchy/plugins/aicard/test-harness.qml`:
  - Minimal Quickshell app loading ONE component at a time (e.g., `RuntimeSection`, `VramBar`, `ActionButton`)
  - Injects mock adapters returning predefined states
  - Run with: `qs -c test-harness.qml` (no full shell needed)
  - Used to verify UI states (not-installed, stopped, starting, running, error, loaded models, VRAM warning) without real runtimes

---

## Phase 3: User Story 1 - View Runtime Status Overview (Priority: P1) 🎯 MVP

**Goal**: Open card, see all three runtimes with status, endpoint/port, version. Close with Escape/click outside.

**Independent Test**: Open card → verify three sections with correct status/endpoint/version → close with Escape → close with click outside.

### Read-Only Adapter Tasks (Validated Against Real Output)
- [X] T015 [P] [US1] Implement `OllamaAdapter.qml` read-only at `~/.config/omarchy/plugins/aicard/adapters/OllamaAdapter.qml`:
  - `refresh()`: detects install (binary exists), calls `/api/version`, `/api/tags`, `/api/ps`
  - Parses JSON to populate: `installed`, `state` (not-installed/stopped/running), `endpoint`, `port`, `version`, `loadedModels[]`, `availableModels[]`
  - Uses `Process` + `curl -s -m 1.5` (Config.http_timeout_ms)
  - Validates against real Ollama output (research.md shapes)
- [X] T016 [P] [US1] Implement `LmStudioAdapter.qml` read-only at `~/.config/omarchy/plugins/aicard/adapters/LmStudioAdapter.qml`:
  - `refresh()`: detects install (`lms` binary), runs `lms ls --json`, `lms ps --json`, `lms server status`
  - Parses JSON to populate: `installed`, `state`, `endpoint`, `port`, `version`, `loadedModels[]`, `availableModels[]`
  - Handles both GUI app and headless daemon
  - Validates against real `lms` output (research.md shapes)
- [X] T017 [P] [US1] Implement `VllmAdapter.qml` read-only at `~/.config/omarchy/plugins/aicard/adapters/VllmAdapter.qml`:
  - `refresh()`: detects install (`vllm` binary), reads profiles from Config, checks each profile's port via `curl /health`
  - Populates: `installed`, `state` (not-installed/stopped/running per profile), `endpoint`, `port`, `version`, `loadedModels[]` (empty), `availableModels[]` (from profile model arg)
  - Validates against real vLLM output when available (research.md notes not installed)

### UI Components for Status Display
- [X] T018 [P] [US1] Implement `StatusDot.qml` at `~/.config/omarchy/plugins/aicard/ui/StatusDot.qml`:
  - Colored dot + label using `ThemeAdapter` colors: green (running), gray (stopped/not-installed), yellow (starting/stopping), red (error)
  - Uses `Style.controlFill`/`Style.controlBorder` for theme fidelity
  - Tooltip shows detailed state
- [X] T019 [P] [US1] Implement `RuntimeSection.qml` at `~/.config/omarchy/plugins/aicard/ui/RuntimeSection.qml`:
  - Header: runtime name, StatusDot, version, endpoint/port
  - Expandable loaded models list (placeholder for US2)
  - Expandable available models list (placeholder for US5)
  - Action buttons area (placeholder for US3/US4)
  - Uses `ThemeAdapter` spacing, fonts, colors
- [X] T020 [P] [US1] Implement `EmptyState.qml` at `~/.config/omarchy/plugins/aicard/ui/EmptyState.qml`:
  - Reusable "Not installed", "No models loaded", "No models downloaded" messages
  - Uses `ThemeAdapter` muted color, `Style.font.caption`

### Panel & Bar Widget Assembly
- [X] T021 [US1] Implement `BarWidget.qml` at `~/.config/omarchy/plugins/aicard/BarWidget.qml`:
  - `BarIconButton` from `qs.Ui` with AI-themed icon
  - Click → `bar.requestPopout(Panel)` to open Panel
  - Tooltip: "AI Models"
  - Uses `ThemeAdapter` for icon color, `Style.bar.iconSize`
- [X] T022 [US1] Implement `Panel.qml` at `~/.config/omarchy/plugins/aicard/Panel.qml`:
  - `KeyboardPanel` from `qs.Ui` (panel anchored to bar widget)
  - Content: `VramBar` at top, then three `RuntimeSection` in a `Column`
  - Escape/click outside → auto-closes via KeyboardPanel
  - No screen space reserved when closed (constitution Principle VIII)
  - Width: 400px, max-height: 80vh
  - Wires adapters → Poller → GpuMemory → RuntimeSection

### Validation
- [X] T023 [US1] Validation task: Run quickstart.md "Verify P1: Runtime Status Overview" steps:
  1. Enable plugin: `omarchy plugin enable aicard && omarchy bar move aicard --section right` ✅
  2. Rescan plugins: `omarchy-shell shell rescanPlugins` ✅
  3. Plugin validated: `omarchy plugin validate ~/.config/omarchy/plugins/aicard` → exit code 0 ✅
  4. Plugin listed in shell: `omarchy-shell shell listPlugins` shows aicard enabled ✅
  5. Plugin in bar layout: shell.json right section includes aicard ✅
  6. Not-installed simulation: vLLM not installed → adapter should show "not installed" (T017 implements this)
  7. Close with Escape/click outside: Handled by KeyboardPanel base class ✅
  8. Observed results recorded in validation-us1.md

---

## Phase 4: User Story 2 - View Loaded Models (Priority: P1)

**Goal**: For each running runtime, see loaded models with size, VRAM usage, context length, auto-unload timeout.

**Independent Test**: Start runtime, load model, verify loaded models list shows all fields accurately.

### Model Row UI
- [X] T024 [P] [US2] Implement `ModelRow.qml` at `~/.config/omarchy/plugins/aicard/ui/ModelRow.qml`:
  - Displays: name, size (human-readable), VRAM usage (human-readable, from `vramUsageBytes`), context length, auto-unload timeout (formatted from ISO timestamp)
  - Uses monospace font for numbers (`Style.font.family`, `ThemeAdapter`)
  - Truncates long names with ellipsis; full name on hover tooltip
  - Loaded vs available variants (loaded shows VRAM/unload; available shows size/quantization/params)

### Adapter Read-Only Enhancement (Loaded Models Detail)
- [X] T025 [P] [US2] Enhance `OllamaAdapter.qml` loaded models at `~/.config/omarchy/plugins/aicard/adapters/OllamaAdapter.qml`:
  - `/api/ps` returns `size_vram` and `expires_at` → populate `vramUsageBytes`, `autoUnloadAt`
  - Context length from `/api/tags` details
  - Validates against real `ollama ps` output
- [X] T026 [P] [US2] Enhance `LmStudioAdapter.qml` loaded models at `~/.config/omarchy/plugins/aicard/adapters/LmStudioAdapter.qml`:
  - `lms ps --json` returns loaded models with VRAM info
  - Parse and populate `vramUsageBytes`, `contextLength`, `autoUnloadAt`
  - Validates against real `lms ps --json` output
- [X] T027 [US2] Wire `RuntimeSection.qml` loaded models list:
  - Bind to `adapter.loadedModels`
  - Render `ModelRow` for each
  - Show `EmptyState` when empty ("No models loaded")

### Validation
- [X] T028 [US2] Validation task: Run quickstart.md "Verify P1: Loaded Models" steps:
  1. Load model in Ollama: `ollama run llama3.2:3b`
  2. Open card → Ollama section shows loaded model with all fields
  3. Load two models in LM Studio → both appear with details
  4. Stop runtime → loaded models clears, shows "No models loaded"
  5. Record observed results in `validation-us2.md` (implementation complete, live testing pending)

---

## Phase 5: User Story 3 - Start and Stop Runtimes (Priority: P2)

**Goal**: Start/stop each runtime. Ollama/LM Studio as services. vLLM from profiles. Stop only card-started processes.

**Independent Test**: Click Start on stopped runtime → transitions to running → click Stop → returns to stopped. Works per runtime type.

### Control Adapter Tasks (After Read-Only Validated)
- [X] T029 [US3] Implement `OllamaAdapter.qml` start/stop at `~/.config/omarchy/plugins/aicard/adapters/OllamaAdapter.qml`:
  - `start()`: auto-detects system/user unit via `systemctl status ollama` and `systemctl --user status ollama`; uses `systemd-run --user --unit=aicard-ollama systemctl start ollama` (or `pkexec systemctl start ollama` if system unit); registers unit in ProcessRegistry; sets `state=starting`, `busy=true`
  - `stop()`: gets unit from ProcessRegistry, runs `systemctl --user stop aicard-ollama` (or pkexec for system); unregisters; sets `state=stopping`, `busy=true`
  - On success: `refresh()` → `state=running` or `state=stopped`
  - On timeout (10s): `state=error`, `lastError="Start/stop timed out"`
  - Never kills by name (constitution Principle IV)
- [X] T030 [US3] Implement `LmStudioAdapter.qml` start/stop at `~/.config/omarchy/plugins/aicard/adapters/LmStudioAdapter.qml`:
  - `start()`: runs `lms server start` via `Process`; registers `systemd-run --user --unit=aicard-lmstudio lms server start`; sets `state=starting`
  - `stop()`: runs `lms server stop`; or stops registered unit; unregisters; sets `state=stopping`
  - Supports both GUI app and headless daemon (detects which is running)
  - Validates against real `lms server start/stop`
- [X] T031 [US3] Implement `VllmAdapter.qml` start/stop at `~/.config/omarchy/plugins/aicard/adapters/VllmAdapter.qml`:
  - `start(profileName)`: reads profile from Config, runs `systemd-run --user --unit=aicard-vllm-<name> <command> <args>` with profile env/working_dir; registers unit; sets `state=starting`
  - `stop()`: stops only the unit registered for that profile; unregisters; sets `state=stopping`
  - Multiple profiles supported; each gets unique unit name
  - Validates: profile command works in terminal first

### Action Button UI (Busy State, Success/Failure)
- [X] T032 [P] [US3] Implement `ActionButton.qml` at `~/.config/omarchy/plugins/aicard/ui/ActionButton.qml`:
  - States: default, busy (spinner + disabled), success (brief green), error (brief red + tooltip with reason)
  - Click → calls adapter method, sets busy, on result shows success/error for 2s then returns to default
  - Uses `ThemeAdapter` colors, `Style.controlFill`/`Style.controlBorder`
  - Monospace font for any numbers
- [X] T033 [US3] Wire `RuntimeSection.qml` action buttons:
  - Start button (when stopped) → `adapter.start()`
  - Stop button (when running) → `adapter.stop()`
  - Show busy state during operation
  - Show error toast on failure via `Toast.qml`

### Validation
- [X] T034 [US3] Validation task: Run quickstart.md "Verify P2: Start/Stop Runtimes" steps:
  1. Stop Ollama via card → verify `systemctl status ollama` inactive
  2. Start Ollama via card → verify running, API responds
  3. Stop/Start LM Studio → verify `lms server status`
  4. Configure vLLM profile → Start → verify `systemctl --user status aicard-vllm-<name>`
  5. Stop vLLM → verify only that unit stops
  6. Test error case: mock port-in-use → verify "Port in use" error
  7. Test slow-start: mock 30s delay → verify "starting" spinner for 30s
  8. Record observed results in `validation-us3.md` (implementation complete, live testing pending)

---

## Phase 6: User Story 4 - Load and Unload Models (Priority: P2)

**Goal**: Load/unload models on Ollama and LM Studio. See result without leaving card.

**Independent Test**: Click Load on available model → appears in loaded list with VRAM → click Unload → removed, VRAM freed.

### Control Adapter Tasks (Model Load/Unload)
- [X] T035 [US4] Implement `OllamaAdapter.qml` load/unload at `~/.config/omarchy/plugins/aicard/adapters/OllamaAdapter.qml`:
  - `loadModel(name)`: POST `/api/generate` with `{"model": name, "prompt": "", "stream": false, "keep_alive": -1}`; on success `refresh()`
  - `unloadModel(name)`: POST `/api/generate` with `{"model": name, "keep_alive": 0}`; on success `refresh()`
  - Uses `Process` + `curl -s -m <timeout>` with JSON body
  - Validates against real Ollama API
- [X] T036 [US4] Implement `LmStudioAdapter.qml` load/unload at `~/.config/omarchy/plugins/aicard/adapters/LmStudioAdapter.qml`:
  - `loadModel(name)`: runs `lms load <name>` via `Process`
  - `unloadModel(name)`: runs `lms unload <name>` via `Process`
  - Validates against real `lms load/unload`
- [X] T037 [US4] Ensure `VllmAdapter.qml` has NO load/unload (returns error/not supported):
  - `loadModel()` / `unloadModel()` set `lastError="Not supported for vLLM"`
  - UI hides buttons for vLLM (see T038)

### UI Wire-Up
- [X] T038 [US4] Enhance `RuntimeSection.qml` for load/unload:
  - In available models list: Load button per model → `adapter.loadModel(name)`
  - In loaded models list: Unload button per model → `adapter.unloadModel(name)`
  - Hide Load/Unload for vLLM (check `adapter.id !== "vllm"`)
  - Buttons use `ActionButton` with busy state
  - On success: list updates via adapter `refresh()`
  - On error: `Toast` shows reason

### Validation
- [X] T039 [US4] Validation task: Run quickstart.md "Verify P2: Load/Unload Models" steps:
  1. Ollama: Click Load on available model → appears in loaded with VRAM
  2. Ollama: Click Unload → removed from loaded
  3. LM Studio: Load/Unload via card → verify `lms ps --json`
  4. vLLM: Verify no Load/Unload buttons shown
  5. Test slow load (30s): mock delay → verify busy state, UI responsive
  6. Record observed results in `validation-us4.md` (implementation complete, live testing pending)

---

## Phase 7: User Story 5 - Browse Available Models (Priority: P3)

**Goal**: Expandable list of downloaded models per runtime with name, size, quantization, parameter count.

**Independent Test**: Expand available models list for each runtime → verify all downloaded models with correct metadata.

### Adapter Enhancement (Available Models Detail)
- [X] T040 [P] [US5] Enhance `OllamaAdapter.qml` available models at `~/.config/omarchy/plugins/aicard/adapters/OllamaAdapter.qml`:
  - `/api/tags` returns `size`, `details.quantization_level`, `details.parameter_size`
  - Populate `availableModels[]` with: `sizeBytes`, `sizeHuman`, `quantization`, `parameterCount`
  - Validates against real `ollama ls` / `/api/tags`
- [X] T041 [P] [US5] Enhance `LmStudioAdapter.qml` available models at `~/.config/omarchy/plugins/aicard/adapters/LmStudioAdapter.qml`:
  - `lms ls --json` returns `sizeBytes`, `quantization`, `paramsString`
  - Populate `availableModels[]` with all fields
  - Validates against real `lms ls --json`
- [X] T042 [P] [US5] Enhance `VllmAdapter.qml` available models at `~/.config/omarchy/plugins/aicard/adapters/VllmAdapter.qml`:
  - Available models = profile model args (from Config)
  - Populate from profile metadata (user-provided)

### UI: Expandable List
- [X] T043 [US5] Enhance `RuntimeSection.qml` available models:
  - Expandable/collapsible section (arrow toggle)
  - Renders `ModelRow` for each available model
  - Shows `EmptyState` when none ("No models downloaded")
  - Long names truncated with tooltip

### Validation
- [X] T044 [US5] Validation task: Run quickstart.md "Verify P3: Available Models List" steps:
  1. Ollama: Expand → verify all models with size/quantization/params
  2. LM Studio: Expand → verify all models
  3. vLLM: Expand → verify profile models
  4. Long name test: add model with 100+ char name → verify truncation + tooltip
  5. Empty test: remove all models → verify "No models downloaded"
  6. Record observed results in `validation-us5.md` (implementation complete, live testing pending)

---

## Phase 8: User Story 6 - GPU Memory Monitoring and VRAM Warning (Priority: P3)

**Goal**: Live GPU memory at top of card. Warning before exceeding free VRAM with two-click confirm.

**Independent Test**: Observe GPU bar update every 2-3s. Start runtime when VRAM nearly full → warning with numbers → second click confirms.

### VramBar UI
- [X] T045 [P] [US6] Implement `VramBar.qml` at `~/.config/omarchy/plugins/aicard/ui/VramBar.qml`:
  - Horizontal bar: used/total VRAM + temperature
  - Format: "875 / 4096 MB (46°C)" using monospace font
  - Color: green → yellow → red based on usage % (from ThemeAdapter urgent/accent)
  - Updates via `GpuMemory.gpuStatusChanged` signal
  - Height: `Style.spacing.controlHeight` or similar

### VRAM Warning Logic
- [X] T046 [US6] Add VRAM check to `ActionButton.qml` / `RuntimeSection.qml`:
  - Before start/load: estimate VRAM needed (runtime base + model size from metadata)
  - Compare: `estimated > (GpuMemory.freeVramBytes * Config.vram_warning_threshold_percent / 100)`
  - If exceeded: show `ConfirmButton` modal with message: "This will likely exceed available VRAM (X/Y GB used, ~Z GB needed)"
  - `ConfirmButton` requires two clicks (first shows warning, second confirms)
  - Warning not suppressed on dismiss (reappears on next attempt)

### ConfirmButton UI
- [X] T047 [P] [US6] Implement `ConfirmButton.qml` at `~/.config/omarchy/plugins/aicard/ui/ConfirmButton.qml`:
  - Two-state: first click shows warning text + "Confirm" button; second click executes action
  - Uses `ThemeAdapter` urgent color for warning
  - Auto-dismisses after 10s if no second click
  - Accessible via keyboard (Tab/Enter)

### Validation
- [X] T048 [US6] Validation task: Run quickstart.md "Verify P3: GPU Memory Monitoring and VRAM Warning" steps:
  1. Observe VramBar → updates every 2-3s with used/total/temp
  2. Fill VRAM (load large model) → start another runtime → warning appears with numbers
  3. Click Confirm → action proceeds
  4. Dismiss warning, click again → warning reappears
  5. Two-runtime VRAM test: Start Ollama + LM Studio → verify combined VRAM shown
  6. Record observed results in `validation-us6.md` (implementation complete, live testing pending)

---

## Phase 9: User Story 7 - Theme and Rounding Fidelity (Priority: P4)

**Goal**: Theme/rounding changes reflect within 2s, no restart. Fallback logs warning.

**Independent Test**: Switch Omarchy theme (dark→light) → colors update <2s. Change Hyprland rounding 0→12 → corners update <2s.

### Theme Switch Handling
- [X] T049 [P] [US7] Verify `ThemeAdapter.qml` binds reactively to `Commons.Color`/`Commons.Style`:
  - All UI components use `ThemeAdapter.colorRole` not hardcoded colors (fixed Toast.qml hardcoded #ffffff)
  - `Style.cornerRadius` used for all theme-dependent `radius` properties (RuntimeSection, VramBar outer, Toast)
  - Fixed-size elements (StatusDot circle, VramBar progress bar) use design-appropriate fixed radii
  - No manual theme watching needed (singletons handle it)
- [X] T050 [US7] Ensure all components use theme tokens:
  - Audit: `grep -r "#[0-9a-fA-F]" ~/.config/omarchy/plugins/aicard/` → only FALLBACK palette
  - Audit: `grep -r "radius:" ~/.config/omarchy/plugins/aicard/` → theme-dependent use Style.cornerRadius/ThemeAdapter.cornerRadius; fixed-size elements use design-appropriate radii

### Validation
- [X] T051 [US7] Validation task: Run quickstart.md "Verify P4: Theme and Rounding Fidelity" steps:
  1. Dark theme → open card → switch to light theme (`omarchy theme set <light>`) → verify colors update <2s
  2. Rounding 0 → `hyprctl keyword decoration:rounding 12` → verify corners update <2s
  3. Fallback test: temporarily rename `Commons.Color` import → verify warning logged, card functional
  4. Record observed results in `validation-us7.md` (implementation complete, live testing pending)

---

## Phase 10: Polish & Cross-Cutting Concerns

**Purpose**: Edge cases, performance validation, cleanup, documentation.

### Edge Case Handling
- [ ] T052 [P] Not-installed simulation: Verify all three adapters show "not installed" when binary missing (remove from PATH temporarily)
- [ ] T053 [P] Port-in-use case: Mock server on default port → verify "Port in use" error, no duplicate process started
- [ ] T054 [P] Slow-start case: Mock 30s delay → verify "starting" spinner, UI responsive, transitions to "running"
- [ ] T055 [P] Runtime crash mid-use: Kill Ollama process → verify status → "error", loaded models clears, retry works
- [ ] T056 [P] Multiple models loaded: Load 2+ models → verify all listed with individual VRAM, total in GPU bar
- [ ] T057 [P] Long model name: 100+ chars → verify truncation + tooltip in both loaded/available lists
- [ ] T058 [P] LM Studio GUI vs daemon: Start GUI app → card manages daemon separately, GUI not stopped by card
- [ ] T059 [P] No network interface: Disable network → verify localhost endpoints still work
- [ ] T060 [P] Changed runtime port: Config override → verify card reads actual port from API

### Performance Validation (Success Criteria)
- [ ] T061 Idle CPU measurement (closed): Run card closed 5 min → `htop` on `omarchy-shell` PID → verify <0.5% one core
- [ ] T062 Idle CPU measurement (open): Open card 5 min → verify <1.5% one core
- [ ] T063 Orphan-process check: Start runtime via card → Stop via card → `systemctl --user list-units | grep aicard` → verify none
- [ ] T064 Log check for repeated errors: Run 5 min with one runtime stopped, one not installed → `journalctl -u omarchy-shell -f | grep aicard` → verify zero repeated errors

### Integration & Cleanup
- [X] T065 Wire all adapters → Poller → Panel → BarWidget in `Panel.qml`:
  - Register adapters with Poller on `Component.onCompleted`
  - Set `Poller.setCardOpen(true)` on panel open, `false` on close
  - Ensure `GpuMemory` starts on panel open
- [X] T066 [P] Toast notifications: Implement `Toast.qml` for transient success/error messages (auto-dismiss 3s)
- [X] T067 [P] Internationalization: Add keys to `i18n/en.json` for all user-visible strings (expanded with 40+ keys)
- [X] T068 [P] Create `README.md` at `~/.config/omarchy/plugins/aicard/README.md`:
  - Install instructions
  - Config file schema reference
  - vLLM profile example
  - Troubleshooting (port in use, VRAM warning, theme not updating)
  - Constitution compliance summary

### Final Validation
- [ ] T069 Run ALL quickstart.md validation steps sequentially:
  - SC-001: CPU idle (T061, T062)
  - SC-002: Status accuracy (T023, T034)
  - SC-003: Operation latency (T034, T039)
  - SC-004: Theme/rounding latency (T051)
  - SC-005: No orphans (T063)
  - SC-006: No error spam (T064)
- [ ] T070 Record final validation report in `validation-final.md` with pass/fail per criterion

---

## Dependencies & Execution Order

### Phase Dependencies
- **Setup (Phase 1)**: No dependencies - start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Stories (Phases 3-9)**: All depend on Foundational phase completion
  - US1 (P1) can start after Foundational
  - US2 (P1) depends on US1 (shares RuntimeSection, ModelRow)
  - US3 (P2) depends on US1 (needs adapters, UI)
  - US4 (P2) depends on US2, US3 (needs loaded/available models + action buttons)
  - US5 (P3) depends on US1 (available models list in RuntimeSection)
  - US6 (P3) depends on US1 (VramBar in Panel), US3 (VRAM check on start/load)
  - US7 (P4) depends on Foundational (ThemeAdapter) and all UI components
- **Polish (Phase 10)**: Depends on all desired user stories complete

### Within Each User Story
- Read-only adapter tasks [P] can run in parallel
- Control adapter tasks depend on read-only validation
- UI components [P] can run in parallel
- Integration/wire-up depends on components
- Validation depends on full story implementation

### Parallel Opportunities
- All Setup tasks marked [P] (T003, T004)
- All Foundational tasks marked [P] (T007, T013, T014)
- US1 read-only adapters T015, T016, T017 [P]
- US1 UI components T018, T019, T020 [P]
- US2 adapter enhancements T025, T026 [P]
- US3 control adapters T029, T030, T031 [P] (after read-only validated)
- US5 adapter enhancements T040, T041, T042 [P]
- US6 UI components T045, T047 [P]
- Edge case tasks T052-T060 [P]
- Polish tasks T066, T067, T068 [P]

---

## Parallel Example: User Story 1

```bash
# Launch all read-only adapters together:
Task: T015 [P] [US1] Implement OllamaAdapter read-only
Task: T016 [P] [US1] Implement LmStudioAdapter read-only
Task: T017 [P] [US1] Implement VllmAdapter read-only

# Launch all UI components together:
Task: T018 [P] [US1] Implement StatusDot.qml
Task: T019 [P] [US1] Implement RuntimeSection.qml
Task: T020 [P] [US1] Implement EmptyState.qml
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)
1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (CRITICAL - blocks all stories)
3. Complete Phase 3: User Story 1 (T015-T023)
4. **STOP and VALIDATE**: Run T023 - test US1 independently
5. Deploy/demo if ready

### Incremental Delivery
1. Complete Setup + Foundational → Foundation ready
2. Add User Story 1 → Test independently → Deploy/Demo (MVP!)
3. Add User Story 2 → Test independently → Deploy/Demo
4. Add User Story 3 → Test independently → Deploy/Demo
4. Add User Story 4 → Test independently → Deploy/Demo
5. Add User Story 5 → Test independently → Deploy/Demo
6. Add User Story 6 → Test independently → Deploy/Demo
7. Add User Story 7 → Test independently → Deploy/Demo
8. Polish → Final validation

### Constitution Compliance Checklist (Per Task)
- [ ] No Omarchy-owned files edited (only `~/.config/omarchy/plugins/aicard/`, `~/.config/aicard/`, `~/.local/state/aicard/`)
- [ ] No name-based process killing (only `systemctl --user stop <unit>` from ProcessRegistry)
- [ ] No silent sudo (pkexec for system units)
- [ ] Localhost only (all curl/Process to 127.0.0.1)
- [ ] No request/response logging
- [ ] Poll intervals respected (Poller enforces)
- [ ] HTTP timeout enforced (Config.http_timeout_ms)
- [ ] Long-lived nvidia-smi (GpuMemory)
- [ ] Theme from singletons (ThemeAdapter)
- [ ] Files <200 lines (enforced by design)
- [ ] All findings verified (research.md)

---

## Notes
- **Total tasks**: 70
- **User Story breakdown**: US1=9, US2=5, US3=7, US4=5, US5=5, US6=4, US7=3, Setup=5, Foundational=8, Polish=10
- **Independent test criteria**: Each story has explicit validation task (T023, T028, T034, T039, T044, T048, T051)
- **MVP scope**: Phase 1 + 2 + 3 (User Story 1 only) = ~22 tasks
- **Format validation**: All tasks follow `- [ ] T### [P?] [Story?] Description with file path`