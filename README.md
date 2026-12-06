# ai-card — AI Models Control Desktop Widget

A standalone Quickshell desktop widget for managing local AI runtimes (Ollama, vLLM, LM Studio) with real-time GPU memory monitoring, VRAM exhaustion warnings, and seamless theme integration. Runs as a layer-shell surface at level 1 (Bottom) — above wallpaper, below windows.

## Features

- **Runtime Status**: View Ollama, vLLM, LM Studio status (not installed / stopped / starting / running / stopping / error) with endpoint, port, version
- **Unified Model Dashboard**: One card groups all detected local runtimes and lists each local model with ID, size, modification date, and model actions
- **Model Management**: Run/stop local models and delete Ollama models; loaded Ollama models show the GPU/RAM split when telemetry is available
- **Available Models**: Browse downloaded models per runtime with size, quantization, parameter count
- **GPU Monitoring**: Live VRAM usage (used/total/temperature) at top, updates every 2s
- **VRAM Warnings**: Two-click confirmation before starting/loading when free VRAM is low (configurable threshold)
- **Theme Fidelity**: Colors and corner radius follow Omarchy theme automatically (<2s reaction, no restart)
- **Safe Process Control**: Uses `systemd-run --user` for tracked, clean process management; never kills by name
- **Privacy**: Localhost only; no request/response logging; no data leaves machine

## Installation

```bash
# Already installed at ~/.config/quickshell/ai-card/

# Enable autostart (already done):
~/.config/quickshell/ai-card/scripts/install-autostart.sh

# Manual run:
qs -c ai-card

# View logs:
journalctl --user -u ai-card -f
```

## Configuration

### UI Settings
Edit `~/.config/quickshell/ai-card/settings.json`:

```json
{
  "screenName": "",
  "corner": "bottom-left",
  "offsetX": 30,
  "offsetY": 30,
  "width": 400,
  "height": 500
}
```

### Runtime Config
Edit `~/.config/quickshell/ai-card/config.json`:

```json
{
  "ollama": {
    "endpoint": "http://localhost:11434",
    "start_command": "",
    "stop_command": ""
  },
  "lmstudio": {
    "endpoint": "http://localhost:1234",
    "cli_path": "~/.lmstudio/bin/lms"
  },
  "vllm": {
    "profiles": [
      // { "name": "llama3-8b", "command": "vllm", "args": ["serve", "meta-llama/Llama-3-8B-Instruct", "--port", "8000"], "port": 8000, "env": {}, "working_dir": "" }
    ]
  },
  "ui": {
    "poll_interval_open_ms": 2500,
    "poll_interval_closed_ms": 10000,
    "http_timeout_ms": 1500,
    "vram_warning_threshold_percent": 80,
    "monospace_font": "monospace"
  }
}
```

- `config.example.json` has documented defaults
- vLLM profiles managed manually in config.json (card never edits)

## Usage

1. **Open**: Widget always visible (Bottom layer)
2. **View status**: Each runtime shows status, endpoint, version
3. **Start/Stop**: Click Start/Stop per runtime
4. **Load/Unload**: Expand "Available Models", click Load; click Unload on loaded models
5. **VRAM warning**: Two-click confirmation if starting/loading exceeds free VRAM
6. **vLLM profiles**: Select profile in vLLM section, then click Start

## Requirements

- Omarchy 4.x with Quickshell
- NVIDIA GPU with `nvidia-smi` (for VRAM/temp monitoring)
- At least one runtime:
  - **Ollama**: systemd service or user unit
  - **LM Studio**: `lms` CLI in `~/.lmstudio/bin/lms`
  - **vLLM**: Installed via pipx/venv/Docker with launch profiles configured

## Autostart

```bash
# Enable (already done):
systemctl --user enable --now ai-card

# Disable:
systemctl --user disable --now ai-card
~/.config/quickshell/ai-card/scripts/uninstall-autostart.sh

# Status:
systemctl --user status ai-card
```

## IPC Control

```bash
# Show/hide/toggle/refresh via IPC:
qs -c 'import Quickshell; Quickshell.ipc("ai-card", "toggle")'
```

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Widget not visible | Check `journalctl --user -u ai-card -f`; verify `theme.ready` |
| Theme not updating | Ensure `colors.toml` readable; check Theme.qml logs |
| Rounding not updating | Run `hyprctl getoption decoration:rounding` manually |
| Ollama not detected | Check `systemctl status ollama` and `curl localhost:11434/api/version` |
| LM Studio server not starting | Run `lms server start` manually; check `~/.lmstudio/bin/lms` exists |
| vLLM profile not working | Verify command works in terminal; check `systemd-run --user` unit logs |
| VRAM warning never shows | Check `nvidia-smi` output; verify `config.ui.vram_warning_threshold_percent` |
| Theme not updating | Ensure Theme.qml imports; singletons handle auto-update |

## Architecture

- **Layer**: Wayland layer-shell level 1 (Bottom) — above wallpaper, below windows
- **Exclusive zone**: 0 (no reserved screen space)
- **Focus**: None (clicks pass through)
- **Adapters**: OllamaAdapter, LmStudioAdapter, VllmAdapter (shared RuntimeAdapterBase)
- **Services**: Poller (2.5s open / 10s closed), GpuMemory (long-lived nvidia-smi), ProcessRegistry, Config
- **Theme**: Standalone Theme.qml (no Omarchy Commons dependency)
- **Config**: Local settings.json + config.json + examples

## Runtime Detection and Telemetry

The widget distinguishes **not installed**, **installed but stopped**, and **running**:

- Ollama is considered running only when its `/api/version`, `/api/ps`, and `/api/tags` endpoints respond. If the API is unavailable, the local `ollama` executable is checked before reporting stopped vs. not installed.
- LM Studio is considered running only when its OpenAI-compatible `/v1/models` endpoint responds. If it does not, the configured `lms` CLI path (or `lms` on PATH) is checked.
- vLLM profiles are probed through `/health`; the widget then reads `/v1/models` for actual served model IDs. A configured profile alone is not treated as a running server.
- When a runtime is missing or stopped, live model data is cleared rather than retaining stale values.
- GPU memory is read from `nvidia-smi`. Byte counters use 64-bit QML `real` values to avoid signed 32-bit overflow.
- Ollama VRAM usage is taken from the API's `size_vram` field. LM Studio and vLLM model VRAM are shown as unavailable when their queried endpoints do not provide a trustworthy value; the widget does not substitute model disk size or a guessed number.

Each HTTP request has its own process and completion callbacks, so simultaneous runtime probes cannot overwrite one another. The polling service explicitly registers all three adapters and prevents overlapping refreshes.

### Manual validation

1. Run the widget with all three runtimes stopped; installed runtimes should show **Offline**, missing runtimes **Missing**, and neither should show stale model metrics.
2. Start Ollama with no model loaded; it should show **Online** and **No models currently loaded**.
3. Load an Ollama model; confirm the loaded model's VRAM uses `size_vram`, not total model size.
4. Start LM Studio's local server; confirm `/v1/models` controls its Online state. Stop the server and confirm the model list clears.
5. Start a configured vLLM profile; confirm `/health` marks it Online even if `/health` returns an empty body, and served model names come from `/v1/models`.
6. Check a GPU with more than 2 GiB of VRAM; used/total byte values must remain positive and must not wrap around. Without `nvidia-smi`, show **Unavailable**, not 0 GB.

## VRAM Warning Logic

- Checks free VRAM before Start/Load actions
- Threshold: `config.ui.vram_warning_threshold_percent` (default 80%) of free VRAM
- Estimates: Ollama ~1.5GB, LM Studio ~1GB, vLLM ~2GB base + model size
- Two-click confirmation required (warning → confirm)
- Never suppressed — reappears on every attempt

## Safe Process Control

- Only stops processes started by the card (tracked via `systemd-run --user` units)
- Never kills by name pattern
- Ollama/LM Studio: starts/stops via systemd user units
- vLLM: starts via user-defined profiles with `systemd-run --user`
- No silent sudo — uses polkit if elevation needed

## Migration History

**2026-12-05**: Migrated from Omarchy plugin (`~/.config/omarchy/plugins/aicard/`) to standalone Quickshell widget (`~/.config/quickshell/ai-card/`). Removed dependency on Omarchy host singletons (`Commons.Color`, `Commons.Style`), BarIconButton/KeyboardPanel, and manifest.json. Added standalone Theme.qml, Settings.qml, Config.qml, PanelWindow with WlrLayer.Bottom, systemd autostart. Moved config from TOML to JSON. Each adapter now instantiated in shell.qml with injected dependencies.

## License

MIT

## Unified Runtime Dashboard

All installed runtimes are displayed as tabs inside one shared card. Each tab has a green status dot when its API is reachable and a red dot when the installed runtime is offline. Select a tab to view that runner's models. Runtime start/stop controls are intentionally not exposed in the panel; users manage runner processes themselves.

Each model row contains its name, short model identifier, disk size, modification date (when the runtime reports it), and actions. For Ollama, the loaded-model row derives the GPU share from `size_vram / size`; the remaining share is shown as system RAM. This is the split of the model's reported loaded size, not a percentage of total system RAM or total GPU memory. If a runtime does not expose trustworthy per-model allocation values, the dashboard reports the split as unavailable.

LM Studio's `lms` CLI can launch the desktop app automatically when invoked while it is closed. The dashboard therefore never invokes `lms ls` while the API is offline; it only queries the local model inventory after confirming that the server is already active. When offline, the tab remains visible with a manual-open message. LM Studio's documented CLI does not provide a model-delete command, so delete remains disabled. See the [LM Studio CLI documentation](https://lmstudio.ai/docs/cli) and [LM Studio headless/app behavior](https://lmstudio.ai/docs/app/basics/lmstudio-vs-llmster-vs-lms).
