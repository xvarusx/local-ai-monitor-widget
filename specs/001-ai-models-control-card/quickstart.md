# Quickstart & Validation Guide

## Prerequisites
- Omarchy 4.x with Quickshell
- NVIDIA GPU with `nvidia-smi` (for VRAM/temperature)
- At least one runtime installed: Ollama, LM Studio, or vLLM

---

## Install

### 1. Clone / Create Plugin Directory
```bash
mkdir -p ~/.config/omarchy/plugins/aicard
cd ~/.config/omarchy/plugins/aicard
```

### 2. Create `manifest.json`
```json
{
  "schemaVersion": 1,
  "id": "aicard",
  "name": "AI Models",
  "version": "1.0.0",
  "author": "Your Name",
  "license": "MIT",
  "description": "Control card for local AI runtimes (Ollama, vLLM, LM Studio)",
  "kinds": ["bar-widget"],
  "activation": "on-demand",
  "entryPoints": {
    "barWidget": "BarWidget.qml"
  },
  "barWidget": {
    "displayName": "AI Models",
    "description": "Status and control for local AI runtimes",
    "category": "AI",
    "allowMultiple": false
  }
}
```

### 3. Create Config File
```bash
mkdir -p ~/.config/aicard
cat > ~/.config/aicard/config.toml << 'EOF'
# aicard configuration - all values are optional

[ollama]
# endpoint = "http://localhost:11434"
# start_command = ""
# stop_command = ""

[lmstudio]
# endpoint = "http://localhost:1234"
# cli_path = "~/.lmstudio/bin/lms"

[vllm]
profiles = [
  # { name = "llama3-8b", command = "vllm", args = ["serve", "meta-llama/Llama-3-8B-Instruct", "--port", "8000"], port = 8000, env = {}, working_dir = "" },
]

[ui]
# poll_interval_open_ms = 2500
# poll_interval_closed_ms = 10000
# http_timeout_ms = 1500
# vram_warning_threshold_percent = 80
# monospace_font = "monospace"
EOF
```

### 4. Validate Plugin
```bash
omarchy plugin validate ~/.config/omarchy/plugins/aicard
# Should output: "Plugin aicard is valid"
```

### 5. Enable & Place in Bar
```bash
omarchy plugin enable aicard
omarchy bar move aicard --section right
```

### 6. Reload Shell (if needed)
```bash
omarchy restart shell
# or
omarchy-shell shell rescanPlugins
```

---

## Run & Test

### Open the Card
- Click the AI Models icon in the bar
- OR press your configured keybinding (if set up)

### Verify P1: Runtime Status Overview
| Test | Expected |
|------|----------|
| Card opens with one click | ✅ Panel appears |
| Ollama section shows | Status: "running" (if service active), port 11434, version 0.40.16 |
| LM Studio section shows | Status: "stopped" (if server off), port 1234 |
| vLLM section shows | Status: "not installed" |
| Close with Escape | ✅ Panel closes |
| Close with click outside | ✅ Panel closes |

### Verify P1: Loaded Models
1. Load a model in Ollama: `ollama run llama3.2:3b` (in terminal)
2. Open card → Ollama section should show:
   - Model name: "llama3.2:3b"
   - Size: ~3.3 GB
   - VRAM usage: >0 MB
   - Context length: 131072
   - Auto-unload: timestamp (if reported)

### Verify P2: Start/Stop Runtimes
| Action | Test | Expected |
|--------|------|----------|
| Stop Ollama | Click Stop on Ollama section | Status → "stopping" → "stopped"; `systemctl status ollama` shows inactive |
| Start Ollama | Click Start on Ollama section | Status → "starting" → "running"; API responds |
| Stop LM Studio | Click Stop (when running) | `lms server status` shows OFF |
| Start LM Studio | Click Start | `lms server status` shows ON; port 1234 responds |
| vLLM start | Configure profile, click Start | `systemctl --user status aicard-vllm-<name>` active |
| vLLM stop | Click Stop | Only card-started unit stops |

### Verify P2: Load/Unload Models
| Runtime | Test | Expected |
|---------|------|----------|
| Ollama | Click Load on available model | Model appears in loaded list with VRAM |
| Ollama | Click Unload on loaded model | Model removed from loaded list |
| LM Studio | Click Load on available model | `lms ps --json` shows model loaded |
| LM Studio | Click Unload | Model unloaded |
| vLLM | No Load/Unload buttons | ✅ Not shown |

### Verify P3: Available Models List
- Expand "Available Models" for each runtime
- Ollama: shows `ollama ls` models with size, quantization, params
- LM Studio: shows `lms ls --json` models
- vLLM: shows profile model or empty

### Verify P3: GPU Memory & VRAM Warning
| Test | Expected |
|------|----------|
| GPU bar at top | Shows "875 / 4096 MB (46°C)" updating every 2-3s |
| Start runtime when VRAM > 3.5 GB used | Warning modal: "This will likely exceed available VRAM (3.5/4.0 GB used, ~1 GB needed)" |
| Click "Confirm" on warning | Action proceeds |
| Dismiss warning, click again | Warning appears again |

### Verify P4: Theme & Rounding Fidelity
| Test | Expected |
|------|----------|
| Switch Omarchy theme (dark→light) | All colors update within 2s, no restart |
| Change Hyprland rounding (0→12) | Corner radius updates within 2s |
| Fallback (if theme unavailable) | Warning logged, card functional |

---

## Validate Success Criteria

### SC-001: CPU Usage
```bash
# Measure widget CPU (approximate)
pid=$(pgrep -f "omarchy-shell")
# Use htop/btop to observe CPU% for omarchy-shell process
# Closed: < 0.5% of one core
# Open: < 1.5% of one core
```

### SC-002: Status Accuracy
```bash
# Compare card display with ground truth
systemctl status ollama           # vs card Ollama status
systemctl --user status ollama    # vs card if user unit
lms ps                            # vs card LM Studio loaded
ollama ps                         # vs card Ollama loaded
curl -s localhost:11434/api/version  # vs card version
curl -s localhost:1234/v1/models     # vs card LM Studio
```
All 4 states tested: not-installed, stopped, running, mid-start → 100% match

### SC-003: Operation Latency
| Operation | Max Time to UI Update |
|-----------|----------------------|
| Start runtime | 5s after runtime reports ready |
| Stop runtime | 5s after process exits |
| Load model | 5s after API confirms |
| Unload model | 5s after API confirms |

### SC-004: Theme Switch Latency
```bash
omarchy theme set <light-theme>
# Card updates within 2s
hyprctl keyword decoration:rounding 12
# Card corners update within 2s
```

### SC-005: No Orphaned Processes
```bash
# After stopping a card-started runtime
systemctl --user list-units --state=active | grep aicard
# Should return nothing
pgrep -f "vllm.*aicard"
# Should return nothing
```

### SC-006: No Error Spam
```bash
# Run with one runtime stopped, one not installed for 5 minutes
journalctl -u omarchy-shell -f | grep -i aicard
# Zero repeated error lines
```

---

## Troubleshooting

| Issue | Fix |
|-------|-----|
| Plugin not in `omarchy plugin list` | Check `manifest.json` syntax; run `omarchy-shell shell rescanPlugins` |
| Colors not updating | Ensure `import qs.Commons as Commons`; use `Commons.Color.background` not hardcoded |
| Rounding not updating | Ensure `import qs.Commons as Commons`; use `Commons.Style.cornerRadius` |
| Ollama not detected | Check `systemctl status ollama` and `curl localhost:11434/api/version` |
| LM Studio server not starting | Run `lms server start` manually; check `~/.lmstudio/bin/lms` exists |
| vLLM profile not working | Verify command works in terminal; check `systemd-run --user` unit logs |
| VRAM warning never shows | Check `nvidia-smi` output; verify `Config.ui.vram_warning_threshold_percent` |

---

## Development Commands

```bash
# Validate plugin after changes
omarchy plugin validate ~/.config/omarchy/plugins/aicard

# Force shell to reload plugins
omarchy-shell shell rescanPlugins

# View shell logs
journalctl -u omarchy-shell -f

# Test config parsing
qs -c 'import qs.Commons; console.log(Commons.Color.background)'

# Test adapter manually
qs -c 'import "adapters/OllamaAdapter.qml"; console.log(ollama.state)'
```

---

## Constitution Validation Checklist

- [ ] Theme fidelity: Colors/radius from Color/Style singletons only
- [ ] Host respect: Files only in `~/.config/omarchy/plugins/aicard/` and `~/.config/aicard/`
- [ ] Verify don't assume: All endpoints tested in research.md
- [ ] Safe process control: `systemd-run --user` tracking; no name-based kill
- [ ] No surprise privileges: `pkexec` for system units
- [ ] Local and private: localhost only; no logging of bodies/keys
- [ ] Performance budget: Poll intervals configged; long-lived `nvidia-smi`
- [ ] Graceful degradation: Independent adapters; clear error states
- [ ] Small units: Each QML < 200 lines; one adapter per file
- [ ] Honest verification: All success criteria tested above
- [ ] Blocked rule: Fallback to layer-shell if bar widget fails