# Runtime Adapter Interface Contract

## Overview
Every runtime (Ollama, vLLM, LM Studio) implements this interface. The UI binds to adapter properties and calls methods; it never contains runtime-specific logic.

## TypeScript Definition (Reference)

```typescript
// Runtime lifecycle states
type RuntimeState =
  | "not-installed"
  | "stopped"
  | "starting"
  | "running"
  | "stopping"
  | "error";

// Model record
interface Model {
  id: string;                    // Runtime-specific unique key
  name: string;                  // Display name
  sizeBytes: number;             // Size on disk (bytes)
  sizeHuman: string;             // Human-readable (e.g., "3.2 GB")
  quantization?: string;         // e.g., "Q4_K_M"
  parameterCount?: string;       // e.g., "3B", "4.3B"
  contextLength?: number;        // Tokens
  vramUsageBytes?: number;       // When loaded (bytes)
  vramUsageHuman?: string;       // Human-readable VRAM
  autoUnloadAt?: string;         // ISO 8601 timestamp
  sourceRuntime: "ollama" | "vllm" | "lmstudio";
  isLoaded: boolean;             // Currently in VRAM
}

// Adapter interface
interface RuntimeAdapter {
  // Immutable identity
  readonly id: "ollama" | "vllm" | "lmstudio";
  readonly name: string;         // "Ollama", "vLLM", "LM Studio"

  // Reactive state (UI binds to these)
  readonly installed: boolean;
  readonly state: RuntimeState;
  readonly endpoint: string | null;   // e.g., "http://localhost:11434"
  readonly port: number | null;
  readonly version: string | null;
  readonly loadedModels: Model[];
  readonly availableModels: Model[];
  readonly busy: boolean;             // True during start/stop/load/unload
  readonly lastError: string | null;  // User-visible error message

  // Actions
  refresh(): Promise<void>;
  start(): Promise<void>;
  stop(): Promise<void>;
  loadModel(name: string): Promise<void>;
  unloadModel(name: string): Promise<void>;
}
```

## QML Implementation Pattern

Each adapter is a `QtObject` (singleton or instantiated) in its own file:

```qml
// adapters/OllamaAdapter.qml
pragma Singleton
import QtQuick
import Quickshell.Io

QtObject {
  id: root
  readonly property string id: "ollama"
  readonly property string name: "Ollama"

  property bool installed: false
  property string state: "not-installed"
  property string endpoint: null
  property int port: 0
  property string version: null
  property var loadedModels: []
  property var availableModels: []
  property bool busy: false
  property string lastError: null

  // Internal: HTTP timeout from config
  property int httpTimeoutMs: 1500

  // ---- Public methods ----

  function refresh() {
    if (root.busy) return
    root._pollStatus()
    root._pollModels()
    root._pollVersion()
  }

  function start() {
    if (root.busy || root.state === "running" || root.state === "starting") return
    root.busy = true
    root.state = "starting"
    root.lastError = null
    root._doStart().then(() => {
      root.busy = false
      root.refresh()
    }).catch(err => {
      root.busy = false
      root.state = "error"
      root.lastError = err.message || "Start failed"
    })
  }

  function stop() {
    if (root.busy || root.state === "stopped" || root.state === "stopping" || root.state === "not-installed") return
    root.busy = true
    root.state = "stopping"
    root._doStop().then(() => {
      root.busy = false
      root.state = "stopped"
      root.endpoint = null
      root.version = null
      root.loadedModels = []
    }).catch(err => {
      root.busy = false
      root.state = "error"
      root.lastError = err.message || "Stop failed"
    })
  }

  function loadModel(name) {
    if (root.busy || root.state !== "running") return
    root.busy = true
    root._doLoadModel(name).then(() => {
      root.busy = false
      root.refresh()
    }).catch(err => {
      root.busy = false
      root.lastError = err.message || "Load failed"
    })
  }

  function unloadModel(name) {
    if (root.busy || root.state !== "running") return
    root.busy = true
    root._doUnloadModel(name).then(() => {
      root.busy = false
      root.refresh()
    }).catch(err => {
      root.busy = false
      root.lastError = err.message || "Unload failed"
    })
  }

  // ---- Private implementation ----

  function _pollStatus() { /* ... */ }
  function _pollModels() { /* ... */ }
  function _pollVersion() { /* ... */ }
  function _doStart() { /* ... */ }
  function _doStop() { /* ... */ }
  function _doLoadModel(name) { /* ... */ }
  function _doUnloadModel(name) { /* ... */ }
}
```

## Method Contracts

### `refresh()`
- **Purpose**: Update all observable state from runtime
- **Must**: Not overlap with another in-flight `refresh()` for same adapter
- **Must**: Update `installed`, `state`, `endpoint`, `port`, `version`, `loadedModels`, `availableModels`
- **Must**: Set `lastError = null` on success; set descriptive message on failure
- **Must**: Complete within `httpTimeoutMs` per HTTP call
- **Side effects**: None (read-only)

### `start()`
- **Purpose**: Launch the runtime
- **Precondition**: `installed === true`, `state !== "running"`, `state !== "starting"`
- **Sets**: `busy = true`, `state = "starting"`, `lastError = null`
- **On success**: `state` transitions to `running` (via subsequent `refresh()` or internal detection)
- **On failure**: `state = "error"`, `lastError` set, `busy = false`
- **Must**: Use `systemd-run --user` (or user unit) for process tracking
- **Must**: Record unit/PID in `~/.local/state/aicard/process-registry.json`
- **Must not**: Use name-based process killing

### `stop()`
- **Purpose**: Stop the runtime
- **Precondition**: `state === "running"` (or `starting`)
- **Sets**: `busy = true`, `state = "stopping"`
- **On success**: `state = "stopped"`, `endpoint = null`, `version = null`, `loadedModels = []`, `busy = false`
- **On failure**: `state = "error"`, `lastError` set, `busy = false`
- **Must**: Only stop process/unit recorded in process registry
- **Must**: Remove entry from process registry on success

### `loadModel(name)`
- **Purpose**: Load a model into VRAM
- **Precondition**: `state === "running"`, model exists in `availableModels`
- **Sets**: `busy = true`
- **On success**: Model appears in `loadedModels` with `vramUsageBytes`, `vramUsageHuman`, `autoUnloadAt`
- **On failure**: `lastError` set, `busy = false`
- **Ollama**: `POST /api/generate` with `keep_alive: 0` to unload current, then load via generate with empty prompt
- **LM Studio**: `lms load <model>`

### `unloadModel(name)`
- **Purpose**: Unload a model from VRAM
- **Precondition**: `state === "running"`, model exists in `loadedModels`
- **Sets**: `busy = true`
- **On success**: Model removed from `loadedModels`, VRAM freed
- **On failure**: `lastError` set, `busy = false`
- **Ollama**: `POST /api/generate` with `keep_alive: 0`
- **LM Studio**: `lms unload <model>`

## Error Handling

| Scenario | `state` | `lastError` example |
|----------|---------|---------------------|
| Binary not found | `not-installed` | `null` |
| Start timeout (10s) | `error` | "Start timed out after 10s" |
| Port in use | `error` | "Port 11434 already in use" |
| API unreachable | `error` | "Cannot reach Ollama at localhost:11434" |
| Model load OOM | `error` | "Out of memory loading model" |
| Unload failed | `error` | "Failed to unload model" |

## Constitution Compliance

| Principle | How Satisfied |
|-----------|---------------|
| III. Verify, Don't Assume | All endpoints tested in research.md; shapes documented |
| IV. Safe Process Control | `systemd-run --user` tracking; only stops registered units |
| V. No Surprise Privileges | `pkexec` for system units; no silent sudo |
| VI. Local and Private | localhost only; no request/response logging |
| VII. Performance Budget | `httpTimeoutMs = 1500`; deduplicated polling |
| VIII. Graceful Degradation | Independent adapters; `not-installed`/`error` states explicit |
| IX. Small Units | One file per adapter (<200 lines); shared interface |
| X. Honest Verification | All behaviors observed and documented |