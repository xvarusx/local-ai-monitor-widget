# Data Model: AI Models Control Card

## Entities

### Runtime
Represents a local AI runtime (Ollama, vLLM, LM Studio).

| Field | Type | Description | Units / Constraints |
|-------|------|-------------|---------------------|
| id | string | Unique identifier: "ollama" \| "vllm" \| "lmstudio" | Enum, fixed |
| name | string | Display name | "Ollama", "vLLM", "LM Studio" |
| installed | boolean | Whether runtime binary/service exists on system | — |
| state | RuntimeState | Current lifecycle state | See state machine below |
| endpoint | string? | Base URL (e.g., "http://localhost:11434") | Valid URL or null |
| port | integer? | TCP port extracted from endpoint | 1–65535 or null |
| version | string? | Runtime version from API | SemVer or null |
| processUnit | string? | systemd user unit name if started by card | e.g., "aicard-ollama.service" |
| pid | integer? | Process ID if tracked directly | >0 or null |
| lastError | string? | Last operation error message | Null when healthy |
| busy | boolean | Whether an async operation is in progress | — |
| loadedModels | Model[] | Currently loaded models (when state=running) | Array of Model |
| availableModels | Model[] | Downloaded models available to load | Array of Model |

### Model
Represents an AI model (available or loaded).

| Field | Type | Description | Units / Constraints |
|-------|------|-------------|---------------------|
| id | string | Unique identifier per runtime | Runtime-specific (e.g., "llama3.2:3b") |
| name | string | Human-readable name | From runtime metadata |
| sizeBytes | integer | Model file size on disk | Bytes (display as human-readable) |
| sizeHuman | string | Human-readable size | "3.2 GB", "512 MB" |
| quantization | string? | Quantization level | e.g., "Q4_K_M", "Q8_0" |
| parameterCount | string? | Parameter count | e.g., "3B", "7B", "4.3B" |
| contextLength | integer? | Context window in tokens | e.g., 131072 |
| vramUsageBytes | integer? | VRAM currently used (when loaded) | Bytes or null |
| vramUsageHuman | string? | Human-readable VRAM | "1.5 GB" or null |
| autoUnloadAt | string? | ISO timestamp when model auto-unloads | ISO 8601 or null |
| sourceRuntime | string | Runtime this model belongs to | "ollama" \| "vllm" \| "lmstudio" |
| isLoaded | boolean | Whether currently in VRAM | — |

### LaunchProfile (vLLM only)
User-defined vLLM startup configuration.

| Field | Type | Description | Units / Constraints |
|-------|------|-------------|---------------------|
| name | string | Profile display name | Unique per config |
| command | string | Executable or shell command | e.g., "vllm serve" or "/path/to/venv/bin/vllm serve" |
| arguments | string[] | Command arguments | e.g., ["--model", "meta-llama/Llama-3-8B", "--port", "8000"] |
| port | integer | Port the server will listen on | 1–65535 |
| environment | Record<string,string>? | Additional env vars | e.g., {"VLLM_WORKER_MULTIPROC_METHOD": "spawn"} |
| workingDir | string? | Working directory | Absolute path or null |

### GpuStatus
Real-time GPU metrics from `nvidia-smi`.

| Field | Type | Description | Units / Constraints |
|-------|------|-------------|---------------------|
| name | string | GPU name | "NVIDIA GeForce GTX 1650" |
| usedVramBytes | integer | VRAM currently used | Bytes |
| usedVramHuman | string | Human-readable used VRAM | "875 MB" |
| totalVramBytes | integer | Total VRAM | 4294967296 (4 GB) |
| totalVramHuman | string | Human-readable total VRAM | "4.0 GB" |
| freeVramBytes | integer | Available VRAM (total - used) | Bytes |
| freeVramHuman | string | Human-readable free VRAM | "3.2 GB" |
| temperatureC | integer | GPU temperature | Celsius |
| timestamp | integer | Unix ms when sample captured | — |

### Config
User configuration file (`~/.config/aicard/config.toml` or JSON).

| Field | Type | Description | Default |
|-------|------|-------------|---------|
| ollama.endpoint | string | Ollama API base URL | "http://localhost:11434" |
| ollama.startCommand | string? | Custom start command (empty = auto-detect) | "" |
| ollama.stopCommand | string? | Custom stop command (empty = auto-detect) | "" |
| lmstudio.endpoint | string | LM Studio server URL | "http://localhost:1234" |
| lmstudio.cliPath | string | Path to `lms` binary | "~/.lmstudio/bin/lms" |
| vllm.profiles | LaunchProfile[] | User-defined launch profiles | [] (commented example in file) |
| ui.pollIntervalOpenMs | integer | Refresh interval when card open | 2500 |
| ui.pollIntervalClosedMs | integer | Refresh interval when card closed | 10000 |
| ui.httpTimeoutMs | integer | HTTP request timeout | 1500 |
| ui.vramWarningThresholdPercent | integer | Warn when action exceeds this % of free VRAM | 80 |

---

## Runtime State Machine

```
┌─────────────┐
│ not-installed│◄──────────────────────────────┐
└──────┬──────┘                               │
       │ install detected                      │
       ▼                                       │
┌─────────────┐                               │
│   stopped   │◄──────────────────────────────┤
└──────┬──────┘                               │
       │ start requested                       │
       ▼                                       │
┌─────────────┐                               │
│  starting   │                               │
└──────┬──────┘                               │
       │ start success                         │ start failed
       ▼                                       │
┌─────────────┐                               │
│   running   │───────────────────────────────┤
└──────┬──────┘                               │
       │ stop requested                        │
       ▼                                       │
┌─────────────┐                               │
│  stopping   │                               │
└──────┬──────┘                               │
       │ stop success                          │
       ▼                                       │
┌─────────────┐                               │
│   stopped   │                               │
└─────────────┘                               │
       │                                       │
       │ error at any point                    │
       ▼                                       │
┌─────────────┐                               │
│    error    │◄──────────────────────────────┘
└─────────────┘
       │
       │ retry / manual recovery
       ▼
   (returns to stopped or not-installed)
```

### State Definitions

| State | Meaning | UI Indicator | Actions Available |
|-------|---------|--------------|-------------------|
| not-installed | Runtime binary/service not found | Gray dot, "Not installed" | Install hint (out of scope) |
| stopped | Runtime installed but not running | Gray dot, "Stopped" | Start |
| starting | Start command issued, awaiting ready | Spinner, "Starting..." | — (busy) |
| running | Runtime responding to health checks | Green dot, "Running" | Stop, Load/Unload models |
| stopping | Stop command issued, awaiting exit | Spinner, "Stopping..." | — (busy) |
| error | Last operation failed or health check failed | Red dot, "Error: <reason>" | Retry Start |

### Transitions & Triggers

| From | To | Trigger | Notes |
|------|-----|---------|-------|
| not-installed | stopped | Binary/service detected on refresh | Poll detects installation |
| stopped | starting | User clicks Start | Card calls adapter.start() |
| starting | running | Health check passes (API responds) | Adapter sets state=running |
| starting | error | Timeout (10s) or process exits | Adapter sets lastError |
| running | stopping | User clicks Stop | Card calls adapter.stop() |
| running | error | Health check fails (3 consecutive) | Auto-transition |
| stopping | stopped | Process/unit confirms stopped | Adapter verifies via systemctl |
| stopping | error | Timeout (10s) or stop fails | Adapter sets lastError |
| error | stopped | User clicks Retry/Start | Manual recovery |
| * | not-installed | Binary/service disappears | Poll detects removal |

---

## Adapter Interface Contract

All runtime adapters implement this interface (QML/JS):

```typescript
interface RuntimeAdapter {
  // Properties (readable by UI)
  readonly id: "ollama" | "vllm" | "lmstudio";
  readonly name: string;
  readonly installed: boolean;
  readonly state: RuntimeState;
  readonly endpoint: string | null;
  readonly port: number | null;
  readonly version: string | null;
  readonly loadedModels: Model[];
  readonly availableModels: Model[];
  readonly busy: boolean;
  readonly lastError: string | null;

  // Methods
  refresh(): Promise<void>;           // Poll status, models, version
  start(): Promise<void>;             // Start runtime (sets busy, updates state)
  stop(): Promise<void>;              // Stop runtime (sets busy, updates state)
  loadModel(name: string): Promise<void>;   // Load model (Ollama, LM Studio)
  unloadModel(name: string): Promise<void>; // Unload model (Ollama, LM Studio)
}
```

### Adapter-Specific Behaviors

| Adapter | start() | stop() | loadModel() | unloadModel() | availableModels source |
|---------|---------|--------|-------------|---------------|------------------------|
| Ollama | `systemd-run --user` or systemctl (auto-detect) | Matching stop | `POST /api/generate` with `keep_alive: 0` then load via empty prompt | `POST /api/generate` with `keep_alive: 0` | `GET /api/tags` |
| LM Studio | `lms server start` | `lms server stop` | `lms load <model>` | `lms unload <model>` | `lms ls --json` |
| vLLM | `systemd-run --user` with profile command | `systemctl --user stop <unit>` | **Not supported** | **Not supported** | Profile model arg or user config |

---

## Polling & Refresh Cadence

| Context | Interval | Operations |
|---------|----------|------------|
| Card open | 2–3 s (config: `ui.pollIntervalOpenMs`, default 2500ms) | All adapters `refresh()`, GPU status |
| Card closed | 10 s (config: `ui.pollIntervalClosedMs`, default 10000ms) | Cheap check: `systemctl is-active`, `lms ps`, `ollama ps` only |
| GPU stream | Continuous (2s via `nvidia-smi -lms 2000`) | Updates `GpuStatus` in real-time |

**Deduplication**: Poller service guarantees no overlapping requests for same adapter.

---

## Process Registry (Persistence)

File: `~/.local/state/aicard/process-registry.json`

```json
{
  "ollama": { "unit": "aicard-ollama.service", "pid": 12345, "startedAt": 1733420000000 },
  "vllm": { "unit": "aicard-vllm-llama3.service", "pid": 12346, "startedAt": 1733420100000 },
  "lmstudio": { "unit": "aicard-lmstudio.service", "pid": 12347, "startedAt": 1733420200000 }
}
```

- Survives card restarts (shell reloads)
- Used to stop only card-started processes on Stop action
- Cleaned up when stop succeeds

---

## Theme Token List (From Color & Style Singletons)

### Colors (Commons.Color)
- `Color.foreground`, `Color.background`, `Color.accent`, `Color.urgent`, `Color.muted`
- `Color.bar.background`, `Color.bar.text`, `Color.bar.active`
- `Color.popups.background`, `Color.popups.text`, `Color.popups.border`
- `Color.tooltip.background`, `Color.tooltip.text`, `Color.tooltip.border`
- `Color.menu.background`, `Color.menu.text`, `Color.menu.border`, `Color.menu.selectedBackground`, `Color.menu.selectedText`
- `Color.polkit.background`, `Color.polkit.text`, `Color.polkit.border`, `Color.polkit.accent`

### Style Tokens (Commons.Style)
- `Style.cornerRadius` (int, from Hyprland)
- `Style.gapsOut` (int)
- `Style.spacing.hairline` through `Style.spacing.huge`
- `Style.spacing.controlGap`, `Style.spacing.controlPaddingX`, `Style.spacing.controlPaddingY`, `Style.spacing.controlHeight`
- `Style.spacing.panelGap`, `Style.spacing.panelPadding`, `Style.spacing.popupPadding`
- `Style.font.family`, `Style.font.baseSize`, `Style.font.caption` through `Style.font.displayLarge`
- `Style.font.iconSmall`, `Style.font.icon`, `Style.font.iconLarge`
- `Style.bar.sizeHorizontal`, `Style.bar.sizeVertical`, `Style.bar.iconSize`, `Style.bar.iconSlot`, `Style.bar.statusSlot`
- `Style.normalFill`, `Style.hoverFill`, `Style.selectedFill`, `Style.focusFillColor`
- `Style.normalBorderColor`, `Style.hoverBorderColor`, `Style.selectedBorderColor`, `Style.focusBorderColor`
- `Style.controlFill(focused, hot)`, `Style.controlBorder(focused, hot)`, `Style.controlBorderWidth(focused, hot)`
- `Style.duration(ms)`, `Style.easeOut`