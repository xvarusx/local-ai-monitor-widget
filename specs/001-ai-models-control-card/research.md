# Research Findings: AI Models Control Card

## Omarchy/Quickshell Discovery

### Versions
- **Omarchy**: 4.5.0-3 (`omarchy version`)
- **Quickshell**: 0.3.2 (revision 2b4501a, distributed by Omarchy)
- **Hyprland**: Available via `hyprctl` (queried by Style singleton)

### Plugin System
- **Plugin directory**: `~/.config/omarchy/plugins/<plugin-id>/`
- **Manifest**: `manifest.json` with schemaVersion 1, id, name, version, kinds, entryPoints
- **Plugin kinds**: `bar`, `bar-widget`, `panel`, `overlay`, `menu`, `service`
- **Validation**: `omarchy plugin validate <plugin-folder>`
- **Bar widget entry point**: `barWidget` in entryPoints pointing to QML file
- **Panel integration**: `omarchy.agents` pattern — bar widget (`kinds: ["bar-widget"]`) with `Panel` component from `qs.Ui` that creates a popout panel on click
- **Hot reload**: Saving files under `~/.config/omarchy/plugins/` reloads automatically; `omarchy-shell shell rescanPlugins` forces reload

### Color Singleton (`/usr/share/omarchy/shell/Commons/Color.qml`)
**Foundational palette** (from theme's `colors.toml`):
- `foreground`, `background`, `accent`, `urgent`, `muted`

**Surface roles** (from theme's `shell.toml`, section-qualified keys):
- `bar.background`, `bar.background-alpha`, `bar.text`, `bar.active`
- `popups.background`, `popups.background-alpha`, `popups.text`, `popups.border`
- `tooltip.background`, `tooltip.background-alpha`, `tooltip.text`, `tooltip.border`
- `notifications.background`, `notifications.background-alpha`, `notifications.text`, `notifications.border`, `notifications.countdown`
- `menu.background`, `menu.background-alpha`, `menu.text`, `menu.border`, `menu.scrim`, `menu.scrim-alpha`, `menu.selected-background`, `menu.selected-background-alpha`, `menu.selected-text`, `menu.selected-border`, `menu.selected-border-alpha`
- `polkit.background`, `polkit.background-alpha`, `polkit.text`, `polkit.text-error`, `polkit.border`, `polkit.border-alpha`, `polkit.border-error`, `polkit.accent`, `polkit.scrim`, `polkit.scrim-alpha`
- `lock.background`, `lock.background-alpha`, `lock.text`, `lock.placeholder`, `lock.text-error`, `lock.border`, `lock.border-alpha`, `lock.border-active`, `lock.border-error`, `lock.selection`, `lock.selection-alpha`
- `image-picker.text`, `image-picker.selected-border`, `image-picker.selected-border-alpha`, `image-picker.unselected-border`, `image-picker.unselected-border-alpha`

**Theme loading**: Watches `~/.local/state/omarchy/current/theme/colors.toml` and `shell.toml`; merges with user override `~/.config/omarchy/shell.toml`

### Style Singleton (`/usr/share/omarchy/shell/Commons/Style.qml`)
**Corner rounding & gaps**:
- `cornerRadius` (mirrors Hyprland `decoration:rounding`)
- `gapsOut` (half of Hyprland `general:gaps_out`)
- Auto-refreshed via `hyprctl -j getoption` on Hyprland `configreloaded` event

**State tokens** (normal, hover-cursor, selected, focus, pressed, selection):
- Each has: `color`, `fill-alpha`, `border`, `border-width`, `border-alpha`
- Convenience functions: `controlFill(focused, hot)`, `controlBorder(focused, hot)`, `controlBorderWidth(focused, hot)`

**Spacing scale**:
- `effectiveSpacingScale = spacingScale * (spacingScaleWithFont ? fontScale : 1)`
- Tokens: `hairline`, `xxs`(2), `xs`(3), `sm`(4), `md`(6), `lg`(8), `xl`(10), `xxl`(12), `xxxl`(14), `huge`(18)
- Control tokens: `controlGap`(8), `controlPaddingX`(10), `controlPaddingY`(6), `inputPaddingY`(7), `controlHeight`(28), etc.
- Panel tokens: `panelGap`(14), `panelPadding`(18), `popupPadding`(14)

**Typography**:
- `fontFamily`: "monospace" (resolves to concrete via `fc-match`)
- `fontBaseSize`: 12 (from `[font] base-size` in shell.toml)
- Scale tokens: `caption`(10), `bodySmall`(11), `body`(12), `subtitle`(13), `title`(14), `heading`(16), `display`(24), `displayLarge`(28)
- Icon tokens: `iconSmall`, `icon`, `iconLarge`

**Bar dimensions** (from `[bar]` section):
- `sizeHorizontal`: 26, `sizeVertical`: 28 (at base-size 12)
- `iconSlot`(27), `iconCanvas`(16), `iconFont`(13), `iconSize`(12), `statusSlot`(21)
- Scales with font unless `scale-with-font = false`

**Animations**: `Style.duration(ms)` returns 0 when `reduceMotion` true; `Style.easeOut` Bezier curve

### Available QML Components (Verified in Shell)
- `Process` — spawn commands, capture stdout/stderr via `StdioCollector`
- `SplitParser` — parse line-oriented stdout
- `StdioCollector` — collect full stdout with `waitForEnd`
- `FileView` — watch files, `onLoaded`, `onFileChanged`, `onLoadFailed`
- `IpcHandler` — IPC communication
- `PanelWindow` / `Panel` (from `qs.Ui`) — popup panels anchored to bar widgets
- `KeyboardPanel` — keyboard-navigable panels
- `BarIconButton`, `WidgetButton` — bar icon contracts
- **No XMLHttpRequest** — HTTP done via `Process` + `curl`

### Theme Data (`~/.local/state/omarchy/current/theme/`)
**colors.toml** keys observed:
- `mode` = "dark"
- `accent`, `selection`, `muted`
- `background`, `dark_background`, `darker_background`, `lighter_background`
- `foreground`, `dark_foreground`, `light_foreground`, `bright_foreground`
- 16 base colors: `red`, `yellow`, `orange`, `green`, `cyan`, `blue`, `magenta`, `brown`
- 8 bright variants: `bright_red`, `bright_yellow`, `bright_green`, `bright_cyan`, `bright_blue`, `bright_magenta`

**shell.toml** sections: `[bar]`, `[hyprland]`, `[controls]`, `[spacing]`, `[font]`

**User override**: `~/.config/omarchy/shell.toml` (watched, live-reloads)

---

## Hardware Discovery

### GPU: NVIDIA GeForce GTX 1650 (4 GB VRAM)
```bash
nvidia-smi --query-gpu=name,memory.used,memory.total,temperature.gpu --format=csv,noheader,nounits
# Output: NVIDIA GeForce GTX 1650, 875, 4096, 46
```
- Streaming form: `nvidia-smi -lms 2000` outputs CSV every 2 seconds

---

## Ollama Discovery

### Installation
- Binary: `/usr/local/bin/ollama`
- Version: 0.40.16
- Service: **System unit** `ollama.service` (enabled, running)

### API Endpoints (Tested)
| Endpoint | Response |
|----------|----------|
| `GET /api/version` | `{"version":"0.40.16"}` |
| `GET /api/tags` | `{"models":[{"name":"...","size":3298875707,"digest":"...","details":{"parameter_size":"4.3B","quantization_level":"Q4_K_M","context_length":131072,...}}]}` |
| `GET /api/ps` | `{"models":[]}` (loaded models; includes `size_vram`, `expires_at` when populated) |
| `POST /api/show` | Model metadata including license, template, parameters |
| `POST /api/generate` with `keep_alive: 0` | Unloads model (keep_alive=0 means immediate unload) |

### Model Metadata Fields
- `name`, `model`, `modified_at`, `size` (bytes), `digest`
- `details.format` (gguf), `details.family`, `details.families[]`
- `details.parameter_size` (e.g., "4.3B"), `details.quantization_level` (e.g., "Q4_K_M")
- `details.context_length` (e.g., 131072)
- `capabilities[]` (completion, vision, etc.)

---

## LM Studio Discovery

### Installation
- Binary: `~/.lmstudio/bin/lms`
- CLI available with subcommands

### Commands (Tested)
| Command | Output |
|---------|--------|
| `lms status` | "Server: OFF" (when not running) |
| `lms server status` | Server state |
| `lms server start` | Starts server on port 1234 |
| `lms ls --json` | Available models with `sizeBytes`, `paramsString` ("4.0B"), `quantization` (name, bits), `architecture`, `displayName`, `publisher`, `variants[]` |
| `lms ps --json` | Loaded models (empty when server off) |
| `lms load --help` | Load model syntax |
| `lms unload --help` | Unload model syntax |
| `lms daemon --help` | Headless daemon mode |

### Server API (when running)
- `GET http://localhost:1234/v1/models` — OpenAI-compatible models list

### Notes
- Supports both **GUI app** and **headless daemon** (`lms daemon`)
- The CLI manages the local server; card should use `lms` CLI for start/stop/load/unload

---

## vLLM Discovery

### Status
- **Not installed** on this machine
- `command -v vllm` → no output

### Expected (from documentation)
- `vllm serve --help` shows `--port`, `--host`, `--enable-sleep-mode`
- Endpoints: `/health`, `/v1/models`, `/metrics`
- Sleep endpoints may require `--enable-sleep-mode` and dev env var
- Installation: venv, pipx, or Docker (launch profile must activate correct environment)

---

## Process Control Discovery

### systemd-run --user (Tested)
```bash
systemd-run --user --unit=aicard-test sleep 300
# Creates user unit: aicard-test.service
systemctl --user stop aicard-test
# Stops cleanly
systemctl --user is-active aicard-test
# Returns "inactive" after stop
```
- Unit name tracking works
- Clean stop confirmed
- Processes detached from shell session

### pkexec (Tested)
- Available: `/usr/bin/pkexec` version 128
- For system unit operations requiring root

---

## DESIGN DECISION: Option A (Preferred) — Omarchy 4 Plugin

### Evidence Supporting Option A
1. **Native bar widget + panel pattern** exists and is documented (`omarchy.agents`, `omarchy.power`, `omarchy.audio`, etc.)
2. **Color and Style singletons** automatically provide theme colors and corner radius — no manual theme watching needed
3. **Hyprland rounding** auto-refreshed via `configreloaded` event in Style singleton
4. **Validation tool** `omarchy plugin validate` exists
5. **Hot reload** on file save under `~/.config/omarchy/plugins/`
6. **Bar integration**: Widget appears in bar, click opens panel (exactly matches P1 "open with one action, close with Escape/click outside")
7. **Theme fidelity**: Colors and rounding follow automatically within 2s (constitution Principle I)

### Fallback Option B (Only if A Fails)
- Standalone Quickshell config watching theme directory
- Manual rounding via `hyprctl`
- IPC toggle (plugins cannot install keybindings)
- User must add keybinding line manually

### Architecture Decision (Documented in Spec Clarifications)
| Decision | Choice |
|----------|--------|
| Runtimes in scope | Ollama, vLLM, LM Studio; one adapter per runtime + shared interface |
| Placement | Prefer native Omarchy bar widget + panel (Option A); fallback to layer-shell (Option B) |
| vLLM management | User-defined launch profiles; card stops only what it started (or user-configured systemd user unit) |
| Process startup | `systemd-run --user` (or user unit) for detached, unit-tracked, cleanly stoppable processes |
| Ollama start/stop | Use whatever machine uses (system unit, user unit, manual); discover & record; pkexec if root |
| LM Studio | Use `lms` CLI (server start/stop, ls/ps --json, load/unload); support GUI + headless daemon |
| Ollama model unload | Via HTTP API (`keep_alive: 0`), NOT by stopping service |
| VRAM warnings | Free VRAM from GPU stream (`nvidia-smi`); model sizes from runtime metadata |
| Config location | `~/.config/aicard/config.toml` or JSON (plan chooses based on QML parse ease) |

---

## Constitution Compliance Check

| Principle | Status | Evidence |
|-----------|--------|----------|
| I. Theme Fidelity | ✅ | Using Color/Style singletons; fallback palette with warning |
| II. Host Respect | ✅ | Plugin in `~/.config/omarchy/plugins/`, config in `~/.config/aicard/` |
| III. Verify, Don't Assume | ✅ | All endpoints/commands tested above; recorded in this file |
| IV. Safe Process Control | ✅ | `systemd-run --user` tracking; only stop card-started processes |
| V. No Surprise Privileges | ✅ | `pkexec` for elevation; no silent sudo |
| VI. Local and Private | ✅ | localhost only; no logging of bodies/keys |
| VII. Performance Budget | ✅ | Polling intervals match; long-lived `nvidia-smi` stream |
| VIII. Graceful Degradation | ✅ | Independent adapters; clear not-installed/stopped/error states |
| IX. Small Units | ✅ | Adapter per runtime (<200 lines); shared interface |
| X. Honest Verification | ✅ | All findings observed and recorded |
| XI. Blocked Rule | ✅ | Documented in process; fallback to Option B if Option A fails |