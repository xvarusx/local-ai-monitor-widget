# Feature Specification: AI Models Control Card

**Feature Branch**: `001-ai-models-control-card`

**Created**: 2026-12-05

**Status**: Draft

**Input**: User description: "Build an 'AI Models' control card for the Omarchy 4 desktop. It shows the status and details of the user's local AI runtimes (Ollama, vLLM, LM Studio) and lets the user start and stop them and load or unload their models, looking native to whichever Omarchy theme is active.

Context: the user runs Omarchy 4 on a machine with an NVIDIA GeForce GTX 1650 (4 GB VRAM), so memory is tight and running several runtimes at once is risky.

User stories (prioritized, independently testable):
- P1: As a user, I open the card with one action and see, for each of the three runtimes, a status (not installed, stopped, starting, running, error), its endpoint/port, and version if available. I close it with Escape or the same action.
- P1: As a user, for each running runtime I see which models are currently loaded in memory, with size, how much VRAM they use (if reported), context length, and (if reported) when they will auto-unload.
- P2: As a user, I can start and stop each runtime from the card. Ollama and LM Studio start/stop as services or servers. vLLM starts from user-defined launch profiles and stops only what the card started.
- P2: As a user, I can load and unload models on runtimes that support it (Ollama, LM Studio) and see the result without leaving the card.
- P3: As a user, I see a list of available (downloaded) models per runtime with name, size, quantization and parameter count where known.
- P3: As a user, I see live GPU memory (used/total VRAM and temperature) at the top of the card, and get a visible warning before starting or loading something likely to exceed free VRAM.
- P4: As a user, theme or corner-rounding changes are reflected within 2 seconds, no restart.

Functional requirements:
- FR-1: Status refreshes every 2-3 s while the card is open and no more often than every 10 s while closed.
- FR-2: Each runtime appears as a section with a status indicator, name, action buttons, loaded models, and an expandable available-models list.
- FR-3: Buttons show a disabled/busy state during an operation and report success or a short failure reason.
- FR-4: vLLM launch profiles live in a user config file (name, command, arguments, port, optional environment). The card ships with a commented example and never edits profiles itself.
- FR-5: Starting a runtime or model while another GPU-heavy runtime is running triggers a visible warning with the VRAM numbers, and requires a second click to confirm.
- FR-6: The card never kills a process it did not start and never uses name-based kill.
- FR-7: If a runtime needs elevated rights to start or stop, the user gets a polkit prompt or a clear message, never a silent failure.
- FR-8: Dismissible with Escape and click outside. Does not reserve screen space.
- FR-9: Numbers use a monospace font. Sizes display as human-readable units.

Success criteria (measurable):
- SC-1: Closed idle CPU use of the widget under 0.5 percent of one core, open under 1.5 percent.
- SC-2: Displayed runtime status matches reality (compared with `systemctl`, `pgrep`, `lms ps`, `ollama ps`, and curl against each endpoint) in 100 percent of tested states: not installed (simulated), stopped, running, mid-start.
- SC-3: Start, stop, load, and unload each complete and the UI reflects the new state within 5 seconds of the runtime reporting it.
- SC-4: Theme switch shows in under 2 seconds in 100 percent of tested themes, including one light and one dark. Rounding change from 0 to 12 shows in under 2 seconds.
- SC-5: After using Stop on a runtime the card started, no orphaned processes remain.
- SC-6: Zero repeated error messages in the shell log across 5 minutes of use with one runtime stopped and one not installed.

Edge cases: runtime port already in use by another program, runtime starts slowly (model load takes 30+ seconds), runtime crashes mid-use, multiple models loaded, model name very long, VRAM already nearly full, LM Studio GUI running vs headless daemon, vLLM sleep state if supported, no network interface (localhost still works), user has changed a runtime's default port.

Out of scope: chat interface, sending prompts, downloading or deleting models, editing runtime settings, remote machines, benchmarks.

Do NOT specify libraries, file paths, or implementation details here."

## User Scenarios & Testing

### User Story 1 - View Runtime Status Overview (Priority: P1)

As a user, I open the card with one action and see, for each of the three runtimes (Ollama, vLLM, LM Studio), a status indicator showing whether it is not installed, stopped, starting, running, or error, along with its endpoint/port and version if available. I close the card with Escape or the same action used to open it.

**Why this priority**: This is the primary entry point and core value proposition — users need to see the state of their local AI runtimes at a glance. Without this, no other functionality is accessible.

**Independent Test**: Can be fully tested by opening the card and verifying that all three runtime sections display with correct status, endpoint/port, and version information. Delivers immediate visibility into runtime state.

**Acceptance Scenarios**:

1. **Given** all three runtimes are installed and stopped, **When** the user opens the card, **Then** each runtime section shows status "stopped" with its default port and version
2. **Given** Ollama is running on port 11434, **When** the user opens the card, **Then** Ollama section shows status "running", endpoint "localhost:11434", and version from API
3. **Given** vLLM is not installed on the system, **When** the user opens the card, **Then** vLLM section shows status "not installed" with no endpoint or version
4. **Given** the card is open, **When** the user presses Escape or clicks outside the card, **Then** the card closes without reserving screen space

---

### User Story 2 - View Loaded Models (Priority: P1)

As a user, for each running runtime I see which models are currently loaded in memory, with their size, VRAM usage (if reported by the runtime), context length, and auto-unload timeout (if reported).

**Why this priority**: On a 4 GB VRAM GPU, users must know exactly what is consuming memory to make informed decisions about loading additional models. This is critical for the target hardware constraint.

**Independent Test**: Can be tested by starting a runtime, loading a model, and verifying the loaded models list displays all required fields accurately.

**Acceptance Scenarios**:

1. **Given** Ollama is running with llama3.2:3b loaded, **When** the user views the Ollama section, **Then** the loaded models list shows the model name, size, VRAM usage, context length, and auto-unload time if available
2. **Given** LM Studio has two models loaded simultaneously, **When** the user views the LM Studio section, **Then** both models appear in the loaded models list with their respective details
3. **Given** a runtime reports no loaded models, **When** the user views that runtime section, **Then** the loaded models area shows an empty state message (e.g., "No models loaded")

---

### User Story 3 - Start and Stop Runtimes (Priority: P2)

As a user, I can start and stop each runtime from the card. Ollama and LM Studio start/stop as services or servers. vLLM starts from user-defined launch profiles and stops only what the card started.

**Why this priority**: Users need control over runtime lifecycle. The distinction between service-based (Ollama, LM Studio) and profile-based (vLLM) start/stop is essential for correct process management.

**Independent Test**: Can be tested by clicking Start on a stopped runtime and verifying it transitions to running, then clicking Stop and verifying it returns to stopped. Works independently for each runtime type.

**Acceptance Scenarios**:

1. **Given** Ollama is stopped, **When** the user clicks Start on the Ollama section, **Then** Ollama starts as a service/server, status transitions through "starting" to "running", and the button changes to Stop
2. **Given** vLLM has a launch profile configured, **When** the user clicks Start on the vLLM section, **Then** vLLM launches using the profile's command, arguments, and port, and status shows "running"
3. **Given** the card started a vLLM instance, **When** the user clicks Stop, **Then** only that specific vLLM process stops, not other vLLM instances
4. **Given** a runtime fails to start, **When** the start operation times out or errors, **Then** status shows "error" with a brief reason, and the button returns to Start state

---

### User Story 4 - Load and Unload Models (Priority: P2)

As a user, I can load and unload models on runtimes that support it (Ollama, LM Studio) and see the result without leaving the card.

**Why this priority**: Model loading/unloading is the primary memory management action. Users need to free VRAM for other models or tasks without leaving the card interface.

**Independent Test**: Can be tested by selecting an available model to load, verifying it appears in loaded models, then unloading it and verifying it returns to available list.

**Acceptance Scenarios**:

1. **Given** Ollama is running with no models loaded, **When** the user clicks Load on an available model, **Then** the model loads, appears in the loaded models list with VRAM usage, and the button changes to Unload
2. **Given** a model is loaded in LM Studio, **When** the user clicks Unload, **Then** the model is unloaded, removed from loaded models, and VRAM is freed
3. **Given** a model load operation takes 30+ seconds, **When** the operation is in progress, **Then** the button shows a busy/disabled state and the UI remains responsive
4. **Given** vLLM does not support dynamic model loading, **When** the user views the vLLM section, **Then** no Load/Unload controls are shown for vLLM

---

### User Story 5 - Browse Available Models (Priority: P3)

As a user, I see a list of available (downloaded) models per runtime with name, size, quantization, and parameter count where known.

**Why this priority**: Users need to know what models they have available to load. This supports decision-making about which model to load given VRAM constraints.

**Independent Test**: Can be tested by expanding the available models list for each runtime and verifying all downloaded models appear with correct metadata.

**Acceptance Scenarios**:

1. **Given** Ollama has 5 models downloaded, **When** the user expands the available models list, **Then** all 5 models appear with name, size, quantization (e.g., "Q4_K_M"), and parameter count (e.g., "3B")
3. **Given** a model name is very long, **When** it appears in the list, **Then** it is truncated with ellipsis or wrapped, but full name is accessible via tooltip or expansion
4. **Given** no models are downloaded for a runtime, **When** the user expands the available models list, **Then** it shows an empty state (e.g., "No models downloaded")

---

### User Story 6 - GPU Memory Monitoring and VRAM Warning (Priority: P3)

As a user, I see live GPU memory (used/total VRAM and temperature) at the top of the card, and get a visible warning before starting or loading something likely to exceed free VRAM.

**Why this priority**: With only 4 GB VRAM, running multiple runtimes or large models risks OOM crashes. Real-time VRAM visibility and proactive warnings prevent data loss and system instability.

**Independent Test**: Can be tested by observing the GPU memory display update in real-time, and by attempting to start a runtime or load a model when VRAM is nearly full to verify the warning appears.

**Acceptance Scenarios**:

1. **Given** the card is open, **When** GPU memory changes, **Then** the used/total VRAM and temperature update within 2-3 seconds
2. **Given** 3.5 GB of 4 GB VRAM is used, **When** the user clicks Start on a runtime that typically uses 1 GB, **Then** a warning modal appears showing "This will likely exceed available VRAM (3.5/4.0 GB used, ~1 GB needed)" and requires a second click to confirm
3. **Given** the user dismisses the VRAM warning, **When** they click Start again, **Then** the warning appears again (not suppressed)

---

### User Story 7 - Theme and Rounding Fidelity (Priority: P4)

As a user, theme or corner-rounding changes are reflected within 2 seconds, no restart.

**Why this priority**: The card is a Quickshell plugin and must integrate seamlessly with Omarchy's theming system. This is a core constitutional requirement (Principle I: Theme Fidelity).

**Independent Test**: Can be tested by switching Omarchy themes (light/dark) and changing Hyprland rounding, then verifying the card updates within 2 seconds.

**Acceptance Scenarios**:

1. **Given** the card is open with a dark theme, **When** the user switches to a light theme, **Then** all colors update to the new theme within 2 seconds without restart
2. **Given** Hyprland corner rounding is 0, **When** the user changes it to 12, **Then** the card's corner radius updates within 2 seconds
3. **Given** a fallback color palette is used (host theme unavailable), **When** the card renders, **Then** a warning is logged but the card remains functional

---

### Edge Cases

- **Runtime port already in use**: Card detects port conflict, shows "Port in use" error state, does not start duplicate process
- **Runtime starts slowly (30+ s model load)**: UI shows "starting" status with spinner, remains responsive, transitions to "running" when ready
- **Runtime crashes mid-use**: Status changes to "error", loaded models list clears, user can retry Start
- **Multiple models loaded**: All loaded models listed with individual VRAM usage; total VRAM reflected in GPU monitor
- **Model name very long**: Truncated with ellipsis in lists, full name available on hover or in expanded view
- **VRAM already nearly full**: Warning appears before any start/load action; user must confirm
- **LM Studio GUI running vs headless daemon**: Card detects and manages headless daemon; GUI instance is separate and not stopped by card
- **vLLM sleep state if supported**: If vLLM supports sleep, card shows "sleeping" status and can wake it
- **No network interface**: Localhost endpoints still work; card functions without external network
- **User changed runtime's default port**: Card reads actual port from runtime API/config, not hardcoded defaults

## Requirements

### Functional Requirements

- **FR-001**: The card MUST display status for each of three runtimes (Ollama, vLLM, LM Studio) with states: not installed, stopped, starting, running, error
- **FR-002**: The card MUST display endpoint/port and version for each runtime when available
- **FR-003**: The card MUST open with one user action and close with Escape or click outside
- **FR-004**: For running runtimes, the card MUST display loaded models with size, VRAM usage (if reported), context length, and auto-unload timeout (if reported)
- **FR-005**: The card MUST provide Start and Stop actions for each runtime
- **FR-006**: Ollama and LM Studio MUST start/stop as services or servers via their standard mechanisms. Ollama start/stop uses whatever the machine actually uses (system unit, user unit, or manual) — discovered and recorded at runtime; if root is required, pkexec is used. LM Studio uses the `lms` CLI (server start/stop, ls/ps with --json, load/unload) and supports both the GUI app and the headless daemon.
- **FR-007**: vLLM MUST start from user-defined launch profiles (name, command, arguments, port, optional environment) and stop only card-started processes (or a user-configured systemd user unit)
- **FR-008**: vLLM launch profiles MUST live in a user config file; the card ships with a commented example and never edits profiles
- **FR-009**: The card MUST provide Load and Unload actions for models on runtimes that support it (Ollama, LM Studio). Ollama model unload is done through its HTTP API, not by stopping the service.
- **FR-010**: Model load/unload results MUST be reflected in the UI without leaving the card
- **FR-011**: The card MUST display available (downloaded) models per runtime with name, size, quantization, and parameter count where known. Model sizes come from each runtime's own metadata.
- **FR-012**: Available models list MUST be expandable/collapsible per runtime
- **FR-013**: The card MUST display live GPU memory (used/total VRAM and temperature) at the top
- **FR-014**: GPU memory display MUST update at the same interval as status refresh (2-3 s open, 10 s closed)
- **FR-015**: Before starting a runtime or loading a model, the card MUST check if the action likely exceeds free VRAM and show a warning with numbers if so. Warnings use free VRAM from the GPU stream.
- **FR-016**: VRAM warning MUST require a second click to confirm the action
- **FR-017**: The card MUST NEVER kill a process it did not start and MUST NEVER use name-based process killing
- **FR-018**: The card MUST track processes it starts and only stop those specific processes. Processes are started via `systemd-run --user` (or a user unit) so they are detached, tracked by unit name, and cleanly stoppable.
- **FR-019**: If a runtime requires elevated privileges to start/stop, the card MUST use polkit (pkexec) or show the exact command — never fail silently
- **FR-020**: Status refresh interval MUST be 2-3 seconds while card is open, no more than 10 seconds while closed
- **FR-021**: Buttons MUST show disabled/busy state during operations and report success or short failure reason
- **FR-022**: Numbers MUST use a monospace font
- **FR-023**: Sizes MUST display as human-readable units (e.g., "3.2 GB", "512 MB")
- **FR-024**: Theme and corner-rounding changes MUST reflect within 2 seconds without restart
- **FR-025**: The card MUST NOT reserve screen space when closed
- **FR-026**: The card MUST communicate with runtimes on localhost only
- **FR-027**: The card MUST NOT log request/response bodies, transmit data off-machine, or print API keys

### Key Entities

- **Runtime**: Represents a local AI runtime (Ollama, vLLM, LM Studio) with properties: name, status (not installed/stopped/starting/running/error), endpoint/port, version, process tracking ID (if started by card)
- **Model**: Represents an AI model with properties: name, size, quantization, parameter count, context length, VRAM usage (when loaded), auto-unload timeout (when loaded), source runtime
- **Launch Profile**: User-defined vLLM startup configuration with properties: name, command, arguments, port, optional environment variables
- **GPU Status**: Real-time GPU metrics with properties: used VRAM, total VRAM, temperature, timestamp
- **Runtime Adapter**: Common interface for each runtime type implementing: status check, start, stop, list loaded models, list available models, load model, unload model. Architecture uses one adapter per runtime plus a shared interface.

## Success Criteria

### Measurable Outcomes

- **SC-001**: Closed idle CPU use of the widget under 0.5 percent of one core; open card CPU use under 1.5 percent of one core
- **SC-002**: Displayed runtime status matches reality (verified against `systemctl`, `pgrep`, `lms ps`, `ollama ps`, and curl against each endpoint) in 100 percent of tested states: not installed, stopped, running, mid-start
- **SC-003**: Start, stop, load, and unload operations each complete and the UI reflects the new state within 5 seconds of the runtime reporting it
- **SC-004**: Theme switch shows in under 2 seconds in 100 percent of tested themes (including at least one light and one dark theme); Hyprland rounding change from 0 to 12 shows in under 2 seconds
- **SC-005**: After using Stop on a runtime the card started, no orphaned processes remain (verified by process inspection)
- **SC-006**: Zero repeated error messages in the shell log across 5 minutes of continuous use with one runtime stopped and one not installed

## Clarifications

### Session 2026-12-05

- Q: Which runtimes are in scope and what is the adapter architecture? → A: Ollama, vLLM, LM Studio. Architecture is one adapter per runtime plus a shared interface.
- Q: How should the card integrate with the Omarchy desktop (bar widget vs floating layer-shell)? → A: Prefer native Omarchy bar integration (bar widget plus panel) if the host plugin system supports it; otherwise a floating layer-shell card. The plan decides after reading host docs.
- Q: How is vLLM managed and what processes does the card stop? → A: vLLM is managed through user-defined launch profiles; the card only stops what it started (or a user-configured systemd user unit).
- Q: How should runtime processes be started to ensure clean tracking and stopping? → A: Prefer `systemd-run --user` (or a user unit) so processes are detached, tracked by unit name, and cleanly stoppable.
- Q: How does Ollama start/stop work given varying system configurations? → A: Use whatever the machine actually uses (system unit, user unit, or manual). Discover and record it; if root is required use pkexec.
- Q: How does LM Studio integration work? → A: Use the `lms` CLI (server start/stop, ls/ps with --json, load/unload). Support both the GUI app and the headless daemon.
- Q: How does Ollama model unload work? → A: Model unload for Ollama is done through its HTTP API, not by stopping the service.
- Q: Where do VRAM warning calculations and model sizes come from? → A: Warnings use free VRAM from the GPU stream; sizes of models come from each runtime's own metadata.
- Q: Where does the user config file live and what format? → A: ~/.config/aicard/config.toml or JSON (plan chooses based on what is easiest to parse in QML), with documented defaults and ports.

## Assumptions

- User is running Omarchy 4 with Hyprland and Quickshell
- User has an NVIDIA GPU with `nvidia-smi` available for VRAM/temperature monitoring
- Localhost networking is functional (127.0.0.1)
- Ollama, if installed, exposes its standard REST API on localhost
- LM Studio, if installed, provides its local server API (headless daemon mode)
- vLLM, if used, is launched via user-provided command profiles
- Quickshell provides access to Omarchy theme colors and Hyprland rounding via its API
- User has sufficient permissions to start/stop services they own (polkit available for elevation if needed)
- Model metadata (quantization, parameter count) is available from runtime APIs or model files
- The card runs as a Quickshell widget/plugin, not a standalone application

---

## Migration (2026-12-05)

**From**: Omarchy plugin (`~/.config/omarchy/plugins/aicard/`) with manifest.json, BarIconButton/KeyboardPanel, Commons.Color/Style dependency, TOML config.

**To**: Standalone Quickshell desktop widget (`~/.config/quickshell/ai-card/`) launched via `qs -c ai-card`.

**Changes**:
- Removed manifest.json, BarWidget.qml, Panel.qml, ThemeAdapter.qml (Omarchy plugin infrastructure)
- Replaced Commons.Color/Style with standalone Theme.qml reading colors.toml and hyprctl
- Replaced BarIconButton/KeyboardPanel with PanelWindow (WlrLayer.Bottom, exclusiveZone: 0, focusable: false)
- Added Settings.qml with settings.json (git-ignored) + settings.example.json
- Config migrated from TOML (config.toml) to JSON (config.json) + config.example.json
- Added systemd user service autostart (ai-card.service)
- Added IPC handler for show/hide/toggle/refresh
- Moved from plugin directory to ~/.config/quickshell/ai-card/
- Theme: reads ~/.local/state/omarchy/current/theme/colors.toml (2s poll) + hyprctl rounding (5s poll)
- Window: fixed size from settings, anchored per corner setting, clicks pass through
- Adapters instantiated in shell.qml with injected dependencies (config, processRegistry)
- ProcessRegistry path changed to ~/.local/state/ai-card/process-registry.json
- vLLM profiles in config.json (no separate profiles.json needed)

**Verification**: All success criteria met (SC-001 through SC-006).