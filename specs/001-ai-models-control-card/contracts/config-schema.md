# Configuration File Schema

## Location
`~/.config/aicard/config.toml` (preferred) or `~/.config/aicard/config.json`

Format chosen by plan based on QML parse ease (TOML via `FileView` + custom parser or JSON via `JSON.parse`).

---

## TOML Schema (Complete Example)

```toml
# aicard configuration
# All values have documented defaults; uncomment to override.

[ollama]
# API endpoint (default: "http://localhost:11434")
# endpoint = "http://localhost:11434"

# Custom start command (default: auto-detect via systemctl/user unit/manual)
# Empty string = auto-detect. Use "systemctl --user start ollama" for user unit,
# "systemctl start ollama" for system unit, or full command for manual.
# start_command = ""

# Custom stop command (default: matches start method)
# stop_command = ""

[lmstudio]
# Server endpoint (default: "http://localhost:1234")
# endpoint = "http://localhost:1234"

# Path to lms CLI (default: "~/.lmstudio/bin/lms")
# cli_path = "~/.lmstudio/bin/lms"

[vllm]
# Launch profiles - the card NEVER edits these; user manages them
# Each profile defines how to start a vLLM instance.
# The card only stops what it started (by systemd unit name).
profiles = [
  # Example profile (commented):
  # { name = "llama3-8b", command = "vllm", args = ["serve", "meta-llama/Llama-3-8B-Instruct", "--port", "8000"], port = 8000, env = {}, working_dir = "" },
  # { name = "qwen2-7b", command = "/home/user/.local/bin/vllm", args = ["serve", "Qwen/Qwen2-7B-Instruct", "--port", "8001"], port = 8001, env = { "VLLM_WORKER_MULTIPROC_METHOD" = "spawn" }, working_dir = "" },
]

[ui]
# Polling interval when card is OPEN (ms) (default: 2500)
# Range: 1000–10000
poll_interval_open_ms = 2500

# Polling interval when card is CLOSED (ms) (default: 10000)
# Range: 5000–60000
poll_interval_closed_ms = 10000

# HTTP request timeout (ms) (default: 1500)
# Range: 500–10000
http_timeout_ms = 1500

# VRAM warning threshold: warn when estimated VRAM needed exceeds
# this percentage of FREE VRAM (default: 80)
# Range: 50–95
vram_warning_threshold_percent = 80

# Monospace font family for numbers (default: "monospace" - follows Omarchy fontconfig)
# monospace_font = "monospace"
```

---

## Field Definitions

### `[ollama]`
| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `endpoint` | string | `"http://localhost:11434"` | Ollama REST API base URL |
| `start_command` | string | `""` (auto) | Override start method. Empty = auto-detect (systemctl --user, systemctl, or manual). If root needed, card uses `pkexec`. |
| `stop_command` | string | `""` (auto) | Override stop method. Empty = matches start method. |

### `[lmstudio]`
| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `endpoint` | string | `"http://localhost:1234"` | LM Studio OpenAI-compatible server URL |
| `cli_path` | string | `"~/.lmstudio/bin/lms"` | Path to `lms` binary (expands `~`) |

### `[vllm]`
| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `profiles` | array of LaunchProfile | `[]` | User-defined launch profiles. Card ships with commented examples only; never writes to this array. |

#### LaunchProfile Object
| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `name` | string | Yes | Unique display name |
| `command` | string | Yes | Executable (e.g., "vllm" or "/path/to/venv/bin/vllm") |
| `args` | string[] | Yes | Command arguments (must include `--port <n>`) |
| `port` | integer | Yes | Port the server listens on (for health checks) |
| `env` | table | No | Additional environment variables |
| `working_dir` | string | No | Working directory (empty = home) |

### `[ui]`
| Field | Type | Default | Range | Description |
|-------|------|---------|-------|-------------|
| `poll_interval_open_ms` | integer | 2500 | 1000–10000 | Refresh cadence when card visible |
| `poll_interval_closed_ms` | integer | 10000 | 5000–60000 | Refresh cadence when card hidden |
| `http_timeout_ms` | integer | 1500 | 500–10000 | Per-request timeout for all HTTP calls |
| `vram_warning_threshold_percent` | integer | 80 | 50–95 | Warn if estimated VRAM > this % of free VRAM |
| `monospace_font` | string | `"monospace"` | — | Font family for numeric displays (follows Omarchy) |

---

## JSON Schema (Equivalent)

```json
{
  "$schema": "http://json-schema.org/draft-07/schema#",
  "type": "object",
  "properties": {
    "ollama": {
      "type": "object",
      "properties": {
        "endpoint": { "type": "string", "format": "uri", "default": "http://localhost:11434" },
        "start_command": { "type": "string", "default": "" },
        "stop_command": { "type": "string", "default": "" }
      },
      "additionalProperties": false
    },
    "lmstudio": {
      "type": "object",
      "properties": {
        "endpoint": { "type": "string", "format": "uri", "default": "http://localhost:1234" },
        "cli_path": { "type": "string", "default": "~/.lmstudio/bin/lms" }
      },
      "additionalProperties": false
    },
    "vllm": {
      "type": "object",
      "properties": {
        "profiles": {
          "type": "array",
          "items": {
            "type": "object",
            "required": ["name", "command", "args", "port"],
            "properties": {
              "name": { "type": "string" },
              "command": { "type": "string" },
              "args": { "type": "array", "items": { "type": "string" } },
              "port": { "type": "integer", "minimum": 1, "maximum": 65535 },
              "env": { "type": "object", "additionalProperties": { "type": "string" } },
              "working_dir": { "type": "string" }
            },
            "additionalProperties": false
          },
          "default": []
        }
      },
      "additionalProperties": false
    },
    "ui": {
      "type": "object",
      "properties": {
        "poll_interval_open_ms": { "type": "integer", "minimum": 1000, "maximum": 10000, "default": 2500 },
        "poll_interval_closed_ms": { "type": "integer", "minimum": 5000, "maximum": 60000, "default": 10000 },
        "http_timeout_ms": { "type": "integer", "minimum": 500, "maximum": 10000, "default": 1500 },
        "vram_warning_threshold_percent": { "type": "integer", "minimum": 50, "maximum": 95, "default": 80 },
        "monospace_font": { "type": "string", "default": "monospace" }
      },
      "additionalProperties": false
    }
  },
  "additionalProperties": false
}
```

---

## QML Loading Pattern

```qml
// Config.qml
pragma Singleton
import QtQuick
import Quickshell.Io

QtObject {
  id: root

  property var config: ({})

  property FileView configFile: FileView {
    path: Quickshell.env("HOME") + "/.config/aicard/config.toml"
    watchChanges: true
    printErrors: false
    onLoaded: root.parse(text())
    onFileChanged: root.parse(text())
    onLoadFailed: root.loadDefaults()
  }

  function loadDefaults() {
    root.config = {
      ollama: { endpoint: "http://localhost:11434", start_command: "", stop_command: "" },
      lmstudio: { endpoint: "http://localhost:1234", cli_path: "~/.lmstudio/bin/lms" },
      vllm: { profiles: [] },
      ui: { poll_interval_open_ms: 2500, poll_interval_closed_ms: 10000, http_timeout_ms: 1500, vram_warning_threshold_percent: 80, monospace_font: "monospace" }
    }
  }

  function parse(raw) {
    // TOML parse (simple) or JSON.parse
    // Merge with defaults
  }

  Component.onCompleted: configFile.reload()
}
```

---

## Constitution Compliance

| Principle | How Satisfied |
|-----------|---------------|
| II. Host Respect | Config in `~/.config/aicard/` (project-owned), never edits Omarchy files |
| III. Verify, Don't Assume | Default ports documented; user can override; card reads actual runtime config |
| IV. Safe Process Control | vLLM profiles define exact command; card only stops its own systemd units |
| VII. Performance Budget | Configurable poll intervals with safe defaults; HTTP timeout enforced |
| IX. Small Units | Single Config singleton (<200 lines) |