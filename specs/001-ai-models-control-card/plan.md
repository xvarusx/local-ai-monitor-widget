# Implementation Plan: AI Models Control Card

**Branch**: `001-ai-models-control-card` | **Date**: 2026-12-05 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/001-ai-models-control-card/spec.md`

## Summary

Build a native Omarchy 4 bar widget + panel ("AI Models" control card) that displays status and controls for local AI runtimes (Ollama, vLLM, LM Studio). The card integrates with Omarchy's theming system via Color/Style singletons, uses `systemd-run --user` for safe process tracking, and provides real-time GPU memory monitoring with VRAM exhaustion warnings. Architecture follows the constitution: one adapter per runtime with shared interface, small QML files (<200 lines), graceful degradation, and honest verification.

## Technical Context

**Language/Version**: QML (Qt 6) + JavaScript, running in Quickshell 0.3.2

**Primary Dependencies**:
- Quickshell (Omarchy-distributed): `Process`, `FileView`, `StdioCollector`, `SplitParser`, `IpcHandler`, `PanelWindow`, `qs.Ui` components (`Panel`, `KeyboardPanel`, `BarIconButton`, `WidgetButton`)
- Omarchy shell singletons: `Commons.Color`, `Commons.Style` (auto-theme, auto-rounding)
- System tools: `nvidia-smi` (GPU stream), `systemd-run --user`, `pkexec`, `hyprctl`, `curl`
- Runtime CLIs/APIs: `ollama` (REST), `lms` (LM Studio CLI), `vllm` (launch profiles)

**Storage**: 
- Config: `~/.config/aicard/config.toml` (TOML preferred)
- Process registry: `~/.local/state/aicard/process-registry.json` (survives shell reload)
- Theme data: `~/.local/state/omarchy/current/theme/` (read-only)

**Testing**: Manual validation per quickstart.md; no automated test framework (Quickshell plugins tested in-shell)

**Target Platform**: Linux desktop (Omarchy 4 / Arch / Hyprland / Quickshell)

**Project Type**: Desktop shell plugin (Quickshell widget + panel)

**Performance Goals**:
- Closed idle: < 0.5% of one CPU core
- Open: < 1.5% of one CPU core
- Status refresh: 2–3 s open, 10 s closed
- HTTP timeout: 1.5 s
- Theme/rounding reaction: < 2 s
- GPU stream: continuous 2 s updates via `nvidia-smi -lms 2000`

**Constraints**:
- 4 GB VRAM (GTX 1650) — VRAM warnings critical
- No XMLHttpRequest — HTTP via `Process` + `curl`
- Plugin cannot install keybindings (user must add manually if fallback used)
- Must not edit Omarchy-owned files
- Must use `pkexec` for elevation, never silent `sudo`

**Scale/Scope**: 3 runtimes, ~10–20 models each, single-user desktop

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Status | Evidence |
|-----------|--------|----------|
| I. Theme Fidelity | ✅ PASS | Uses `Commons.Color`/`Commons.Style` singletons; FALLBACK palette with warning |
| II. Host Respect | ✅ PASS | Files only in `~/.config/omarchy/plugins/aicard/` and `~/.config/aicard/` |
| III. Verify, Don't Assume | ✅ PASS | All endpoints/commands tested in research.md |
| IV. Safe Process Control | ✅ PASS | `systemd-run --user` tracking; only stops registered units |
| V. No Surprise Privileges | ✅ PASS | `pkexec` for system units; no silent sudo |
| VI. Local and Private | ✅ PASS | localhost only; no request/response logging |
| VII. Performance Budget | ✅ PASS | Poll intervals configged; long-lived `nvidia-smi` stream; deduped requests |
| VIII. Graceful Degradation | ✅ PASS | Independent adapters; explicit not-installed/stopped/error states |
| IX. Small Units | ✅ PASS | One adapter file per runtime (<200 lines); shared interface |
| X. Honest Verification | ✅ PASS | All findings observed; success criteria testable |
| XI. Blocked Rule | ✅ PASS | Fallback to layer-shell card documented if bar widget fails |

**All gates pass. No violations requiring justification.**

## Project Structure

### Documentation (this feature)
```
specs/001-ai-models-control-card/
├── plan.md              # This file
├── research.md          # Discovery findings
├── data-model.md        # Entities, state machine, adapter interface
├── quickstart.md        # Install, run, validate guide
├── contracts/
│   ├── adapter-interface.md    # RuntimeAdapter contract
│   ├── config-schema.md        # Config file schema (TOML/JSON)
│   └── theme-tokens.md         # Color/Style token reference
└── tasks.md             # Phase 2 output (not created by /speckit.plan)
```

### Source Code (Plugin Directory)
```
~/.config/omarchy/plugins/aicard/
├── manifest.json
├── BarWidget.qml           # Bar icon + click → opens Panel
├── Panel.qml               # Main panel content (KeyboardPanel)
├── Config.qml              # Singleton: loads ~/.config/aicard/config.toml
├── Poller.qml              # Singleton: orchestrates refresh cadence (open/closed)
├── GpuMemory.qml           # Singleton: nvidia-smi stream parser
├── ProcessRegistry.qml     # Singleton: tracks card-started units/PIDs
├── ThemeAdapter.qml        # Singleton: exposes Color/Style with FALLBACK
├── adapters/
│   ├── RuntimeAdapterBase.qml    # Abstract base (shared interface)
│   ├── OllamaAdapter.qml
│   ├── VllmAdapter.qml
│   └── LmStudioAdapter.qml
├── ui/
│   ├── RuntimeSection.qml        # One section per runtime
│   ├── StatusDot.qml             # Colored dot + label
│   ├── ModelRow.qml              # Loaded/available model row
│   ├── ActionButton.qml          # Start/Stop/Load/Unload with busy state
│   ├── ConfirmButton.qml         # Two-click confirmation for VRAM warning
│   ├── VramBar.qml               # GPU memory bar at top
│   ├── Toast.qml                 # Transient messages
│   └── EmptyState.qml            # "Not installed", "No models", etc.
└── i18n/
    ├── en.json
    # ... (50 locales per Omarchy)
```

**Structure Decision**: Omarchy bar-widget plugin (Option A) with `kinds: ["bar-widget"]` and `entryPoints.barWidget: "BarWidget.qml"`. The bar widget is a `BarIconButton` that requests a popout `Panel` on click. All UI components are small (<200 lines) and use `Commons.Color`/`Commons.Style` for theme fidelity. The `Poller` service coordinates refresh cadence. The `GpuMemory` service runs one long-lived `nvidia-smi` process. The `ProcessRegistry` persists started units to survive shell reloads.

## Complexity Tracking

> No Constitution Check violations — all gates pass. This section left empty per template.

---

## Phase 0: Research Complete

Generated: `research.md` with all discovery findings including:
- Omarchy/Quickshell plugin system, Color/Style singletons, theme data paths
- Hardware: GTX 1650, `nvidia-smi` streaming
- Ollama: systemd service, REST API shapes, model metadata
- LM Studio: `lms` CLI, server API, GUI + daemon modes
- vLLM: not installed; launch profile design documented
- Process control: `systemd-run --user` validated, `pkexec` available
- Design decision: Option A (bar widget + panel) preferred, Option B fallback documented

---

## Phase 1: Design Artifacts Complete

Generated:
- `data-model.md` — Runtime, Model, LaunchProfile, GpuStatus, Config entities; Runtime state machine; Adapter interface
- `contracts/adapter-interface.md` — TypeScript + QML pattern for RuntimeAdapter
- `contracts/config-schema.md` — TOML/JSON schema with defaults and example
- `contracts/theme-tokens.md` — Complete Color/Style token reference + FALLBACK
- `quickstart.md` — Install, configure, run, and validate all success criteria

---

## Phase 2: Implementation Tasks (Next)

Run `/speckit.tasks` to generate `tasks.md` with ordered implementation steps:

1. **Scaffold plugin**: `manifest.json`, `BarWidget.qml`, `Panel.qml`, singleton stubs
2. **ThemeAdapter**: FALLBACK palette with warning log
3. **Config**: TOML parser + defaults + FileView watcher
4. **ProcessRegistry**: JSON persistence + systemd unit tracking
5. **GpuMemory**: `nvidia-smi -lms 2000` stream → `GpuStatus` updates
6. **Poller**: Cadence manager (2-3s open, 10s closed) + deduplication
7. **RuntimeAdapterBase**: Shared interface + common helpers
8. **OllamaAdapter**: systemd detection, REST calls, model load/unload via API
9. **LmStudioAdapter**: `lms` CLI wrapper, server start/stop, load/unload
10. **VllmAdapter**: Launch profile executor, systemd unit management
11. **UI Components**: RuntimeSection, StatusDot, ModelRow, ActionButton, ConfirmButton, VramBar, Toast
12. **Panel Assembly**: KeyboardPanel with sections, VRAM bar at top
13. **Integration**: Wire adapters → Poller → Panel → BarWidget
14. **Validation**: Run quickstart.md success criteria tests