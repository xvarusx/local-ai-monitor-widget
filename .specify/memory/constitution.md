<!--
Sync Impact Report
Version change: 0.0.0 → 1.0.0 (initial constitution)
Modified principles: N/A (initial creation)
Added sections: Core Principles (11 principles), Governance
Removed sections: N/A
Follow-up TODOs: None
-->

# aicard Constitution

## Core Principles

### I. Theme Fidelity
**MUST** source all colors and corner radii from the Omarchy host environment — its Color/Style singletons if available, otherwise the active theme's `colors.toml` at `~/.local/state/omarchy/current/theme/` and Hyprland's rounding setting. The only exception is one clearly marked `FALLBACK` palette that **MUST** log a warning when used. Theme or rounding changes **MUST** reflect in the UI within 2 seconds without requiring a restart.

*Rationale:* aicard is a shell plugin; it must integrate seamlessly with the user's desktop theme. Hardcoding visual tokens breaks the Omarchy customization model and creates maintenance burden when themes change.

### II. Host Respect
**MUST NEVER** edit files owned by Omarchy (`~/.local/share/omarchy`, system packages, existing user configs). **MUST ONLY** create files within this project directory and the plugin/config directory named in the implementation plan. **MUST** back up any existing user file before modifying it.

*Rationale:* Omarchy manages its own configuration. aicard is a guest in the user's environment and must not corrupt or override host-owned state.

### III. Verify, Don't Assume
**MUST** confirm every Quickshell, Omarchy, Ollama, vLLM, or LM Studio API, command flag, endpoint, or output format on the target machine before use (run `--help`, curl the endpoint, grep installed QML). **MUST** record all findings in `research.md`. **MUST NEVER** invent endpoints, flags, or output formats.

*Rationale:* Local AI runtimes and shell APIs vary across versions and configurations. Assumptions lead to broken integrations; verification prevents runtime failures.

### IV. Safe Process Control
The card **MAY ONLY** stop: (a) processes it started and tracked itself, (b) services explicitly configured by the user, or (c) models unloaded through the runtime's own API/CLI. **MUST NEVER** kill processes by name pattern or kill anything it did not start. Every destructive action (stop server, unload model, kill process) **MUST** provide clear UI state feedback. Stopping a server with in-flight requests **MUST** show a confirmation dialog.

*Rationale:* Indiscriminate process killing destroys user work and breaks system stability. Explicit tracking and user consent protect against accidental data loss.

### V. No Surprise Privileges
**MUST NEVER** run `sudo` silently. If an action requires elevated rights, **MUST** use the desktop's polkit prompt (`pkexec`) or show a clear message with the exact command to run. **MUST NEVER** store passwords.

*Rationale:* Silent privilege escalation violates user trust and security best practices. Explicit consent via polkit is the standard desktop pattern.

### VI. Local and Private
**MUST** communicate with runtimes on `localhost` only. **MUST NEVER** send prompts off-machine, log request/response bodies, transmit data externally, or print API keys/tokens.

*Rationale:* Local AI is chosen for privacy. Any network egress or logging of sensitive data defeats the purpose and violates user expectations.

### VII. Performance Budget
Closed (idle) card cost **MUST** be near zero: status poll no more often than every 10 seconds using a cheap check. Open card polling **MUST** be every 2–3 seconds. Every HTTP call **MUST** have a 1.5 second timeout. **MUST NEVER** overlap runs of the same process or request. **SHOULD** prefer one long-lived streaming `nvidia-smi` process over repeated spawns.

*Rationale:* A shell plugin must not degrade desktop responsiveness. Bounded polling, timeouts, and deduplication keep resource usage predictable.

### VIII. Graceful Degradation
A runtime that is not installed, not running, or unreachable **MUST** show a clear "not installed" / "stopped" / "unreachable" state — never an error loop or crash. Each runtime **MUST** be an independent adapter; one failing **MUST NEVER** break the others.

*Rationale:* Users may have any subset of runtimes installed. The card must remain functional and informative regardless of which backends are available.

### IX. Small Units
QML/JS files **MUST** stay under 200 lines with one responsibility each. A common adapter interface **MUST** exist so adding a runtime later touches only one new file.

*Rationale:* Small, focused files are easier to verify, test, and maintain. A shared adapter interface enforces consistency and isolates runtime-specific code.

### X. Honest Verification
**MUST NOT** report any feature as working unless it was executed and observed on the target machine. Deviations from expected behavior **MUST** be recorded.

*Rationale:* Assumed correctness is the primary source of bugs in integration-heavy projects. Observed verification catches environment-specific issues early.

### XI. Blocked Rule
After 3 failed attempts at solving one problem, **MUST** document what was tried, pick the simplest fallback, and continue. The fallback **MUST** be recorded in `research.md`.

*Rationale:* Persistent debugging without progress wastes time. A structured fallback rule ensures forward momentum while preserving knowledge of what failed.

### XII. Desktop-Layer Standalone Widget
The card runs as a standalone Quickshell desktop widget (layer-shell
surface at WlrLayer.Bottom), not as an Omarchy plugin or bar panel.
Launched via `qs -c ai-card` with systemd user service autostart.
No dependency on Omarchy host singletons (Commons.Color/Style).

*Rationale:* ensures independence from host shell, enables autostart at
login, and allows clicks to pass through to desktop.

## Governance

This constitution supersedes all other development practices for the aicard project. Amendments require:

1. **Documentation** — The proposed change, rationale, and migration impact must be written down.
2. **Approval** — Explicit agreement from the project maintainer(s).
3. **Migration Plan** — If the change affects existing code, a step-by-step migration must be included.

All pull requests and code reviews **MUST** verify compliance with these principles. Complexity **MUST** be justified against the principles; "because it's easier" is not sufficient justification.

Versioning follows Semantic Versioning:
- **MAJOR**: Backward-incompatible principle removals or redefinitions.
- **MINOR**: New principle added or materially expanded guidance.
- **PATCH**: Clarifications, wording fixes, non-semantic refinements.

**Version**: 1.1.0 | **Ratified**: 2026-12-05 | **Last Amended**: 2026-12-06