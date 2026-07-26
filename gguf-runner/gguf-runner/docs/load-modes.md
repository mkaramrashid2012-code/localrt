# Load modes: what "one layer at a time" actually means here

llama.cpp has three relevant loading behaviors. Pick based on your RAM vs.
model size, not by default habit.

## `--mmap` (default in llama.cpp on most builds)
The GGUF file is memory-mapped. Tensors for a layer are pulled into RAM by
the OS page cache the first time that layer is touched during the forward
pass, and can be evicted under memory pressure. This is your "load one
layer at a time" behavior — it's OS-driven, not something you write
yourself. Good when the model is bigger than available RAM. Slow when it
has to keep re-reading from a slow disk because RAM can't hold the whole
model plus KV cache.

## `--no-mmap`
The whole model is read into a regular heap allocation up front. Slower to
start (has to read the entire file before the first token), but once
loaded, every layer access is RAM-speed. Best choice whenever the model +
KV cache actually fits in available RAM — which is most of the time on a
modern Windows PC, and true for small (1B–3B, sometimes 7B at low quant) 
models on phones with 8GB+ RAM.

## `--mlock`
Locks the mmap'd pages in RAM so the OS can't swap them out under memory
pressure. Prevents mid-generation stalls from page eviction, at the cost of
guaranteeing that much RAM is unavailable to anything else. Only makes
sense if the model fits in RAM and you want consistent latency.

## Practical rule of thumb

1. Check model file size (e.g. 7B Q4_K_M ≈ 4.4GB) vs. free RAM.
2. If it fits with room for KV cache (a few hundred MB to a few GB
   depending on context length): use `--no-mmap` or default mmap with
   `--mlock`.
3. If it doesn't fit: use `--mmap` without mlock, accept low tokens/sec,
   and prefer NVMe over spinning disk / slow eMMC. On Android this mode
   is a last resort, not a normal operating mode — consider a smaller
   quant (Q4→Q3, or a smaller parameter model) instead of streaming a
   model that doesn't fit.
