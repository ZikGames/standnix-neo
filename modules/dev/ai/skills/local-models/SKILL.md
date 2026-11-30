---
name: local-models
description: Which local ollama models suit the user's PC (GTX 1060 3 GB, 16 GB RAM, FX-6300 without AVX2), how to choose size, context, and quantization.
whenToUse: When asked about local models, ollama, speed, insufficient VRAM, or choosing a model for code, chat, or dsh/opencode.
---

# Hardware limitations
- 3 GB of VRAM: only models that fit entirely in VRAM run fast, i.e. up to 3-4B parameters at Q4.
- The FX-6300 is old and lacks AVX2, so layers offloaded to the CPU are slow.
- Context (KV cache) also uses VRAM. Rough estimate: qwen2.5-coder:3b about 0.04 MB per token, qwen3:4b about 0.15 MB per token. For qwen3:4b, a 4K context is ~0.6 GB, 16K is already ~2.4 GB, and some layers will be offloaded to the CPU.
- The NVIDIA driver for Pascal (compute 6.1) is pinned to legacy_580: newer branches drop support for old cards.

# Models
For code:
- qwen2.5-coder:1.5b: very fast, for autocomplete.
- deepseek-coder:1.3b: similar, good for FIM (fill-in-the-middle).
- starcoder2:3b: tuned for code completion.
- qwen2.5-coder:7b (Q4, ~4.7 GB): doesn't fit entirely, some layers on CPU, ~2-5 tok/s, but quality is noticeably better than 3B.

Chat and general tasks:
- qwen3:4b (Q4, ~2.5 GB): the best choice in this size, can reason, knows Russian well. If answers are too long, add `/no_think` to the prompt.
- llama3.2:3b: fast and accurate.
- gemma3:4b: decent Russian, may not fit with a large context.
- gemma4:e2b-it-qat (4.3 GB): the smallest gemma with tool calling, so the only one usable by an agent. Needs ollama 0.40 or newer; the PC has 0.21.1 pinned to nixpkgs-2511 for Pascal CUDA, so it can only run on the Pi.
- phi4-mini (3.8B): strong in logic and code.
- qwen3:1.7b and gemma3:1b: if you need maximum speed.

# Tips
- Keep the context small (num_ctx 2048-4096 for 4B models). Q4_K_M is usually the best balance.
- Agents (dsh, opencode) need extra context: system text and tools take several thousand tokens. That's why dsh has its own lightweight `local` preset.
- Choice: qwen3:4b as the general model, qwen2.5-coder:7b as the "heavy" option for complex tasks, qwen2.5-coder:3b fast and the default.

# How this is configured in the system
- Ollama: `modules/dev/ollama.nix`, context is shared by all models (OLLAMA_CONTEXT_LENGTH variable, currently 16384). qwen2.5-coder:3b and qwen3:4b are pulled automatically; download 7B manually: `ollama pull qwen2.5-coder:7b`.
- Check: `ollama ps` shows how much of each model is on the GPU vs CPU. If it's not 100% GPU, reduce the context or the model.
