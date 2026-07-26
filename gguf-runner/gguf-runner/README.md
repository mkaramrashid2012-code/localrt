# gguf-runner

A cross-platform (Windows + Android) local GGUF inference tool, built on top of
**llama.cpp** (MIT licensed, https://github.com/ggml-org/llama.cpp).

## What this actually is — read this first

This is **not** a from-scratch reimplementation of llama.cpp. That would take
months of systems-engineering work (custom quantized matmul kernels, CPU
SIMD paths, GPU backends, a GGUF parser, a KV cache, per-model tokenizers).
Instead, this project *is* llama.cpp, wired up with build scripts so you can
compile it for Windows and Android from one place.

The "run one layer at a time so it doesn't need to fit in RAM" behavior you
asked for is **already built into llama.cpp** via `mmap()`. When mmap mode is
on, model weights aren't loaded into RAM up front — the OS pages each
tensor/layer in from disk lazily as it's needed for the forward pass, and
evicts pages under memory pressure. That's the real mechanism; there's no
extra code to write for it, only flags to set correctly.

### The honest performance tradeoff

Layer streaming from disk lets you *run* models bigger than your RAM. It does
not make that fast:

| Storage | Rough sequential BW | ~140MB layer (7B Q4 model) | 32 layers/token |
|---|---|---|---|
| NVMe SSD (Windows) | ~3000 MB/s | ~45ms | ~1.4s → <1 tok/s |
| Android internal (UFS) | ~800–1500 MB/s | ~90–170ms | ~3–5s → well under 1 tok/s |

If the model **fits in RAM**, don't use mmap-streaming for speed — RAM
bandwidth (30–50 GB/s) beats storage by 1–2 orders of magnitude. Use
streaming only as a "make it runnable at all" fallback for models too big
for the device, and expect it to be closer to "leave it running and check
back" than a chat experience.

## Structure

```
gguf-runner/
  windows/   CMake + PowerShell build script for Windows (MSVC)
  android/   NDK CMake toolchain build script for Android (arm64-v8a)
  docs/      Notes on load-mode flags and what they mean
```

## Quick start

### Windows
```powershell
cd windows
./build.ps1
# binary lands in windows/build/bin/Release/llama-cli.exe
```

### Android
Requires Android NDK installed and `ANDROID_NDK_HOME` set.
```bash
cd android
./build.sh
# binaries land in android/build/bin/
# push to device: adb push build/bin/llama-cli /data/local/tmp/
```

### Running a model with layer streaming (mmap, low RAM)
```bash
./llama-cli -m model.Q4_K_M.gguf -p "hello" --mmap
```

To disable mmap (load fully into RAM, faster if it fits):
```bash
./llama-cli -m model.Q4_K_M.gguf -p "hello" --no-mmap
```
