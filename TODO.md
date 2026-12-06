# VLLM removal — progress

## In scope (this repo, reversible via git)
- [ ] Delete `adapters/VllmAdapter.qml`
- [ ] `shell.qml`: remove VllmAdapter instantiation, poller registration, dashboard adapters entry
- [ ] `ui/RuntimeSection.qml`: drop `case "vllm"` VRAM estimate; simplify load-action gating
- [ ] `Config.qml`: remove `vllm` from defaults + parsed config merge
- [ ] `config.json`: remove `vllm` section
- [ ] `config.example.json`: remove `vllm` section
- [ ] `i18n/en.json`: remove `runtime-vllm` label
- [ ] `README.md`: remove vLLM mentions
- [ ] Spec docs under `specs/001-ai-models-control-card/`: remove vLLM runtime references

## Out of scope for this repo (system-level, NOT in git)
- CUDA / PyTorch system packages — hard-to-reverse machine-wide removal; flagged separately, not executed unilaterally

## Verification
- [ ] `grep -rin vllm` returns no hits outside `.git`
- [ ] QML files parse (no broken references)
