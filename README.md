# Hy-MT1.5-1.8B-2bit on iPhone

Run Tencent's [Hy-MT1.5-1.8B-2bit](https://huggingface.co/tencent/Hy-MT1.5-1.8B-2bit) translation model on an iPhone using [llama.cpp](https://github.com/ggml-org/llama.cpp).

## What is this?

Hy-MT1.5-1.8B is a 1.8B-parameter translation model supporting 33 languages and 1,056 translation directions. The 2-bit quantized version (574MB) is small enough to run on-device with llama.cpp's Metal GPU acceleration.

## Quick Start

Requires macOS with Xcode 15+ and an iPhone connected via USB.

```bash
./setup.sh
```

This clones llama.cpp, builds the iOS XCFramework, downloads the GGUF model (~600MB), and runs a desktop sanity check. After it completes, follow the Xcode instructions printed at the end.

## Docs

- [Design spec](docs/superpowers/specs/2026-04-29-hy-mt-iphone-design.md)
- [Implementation plan](docs/superpowers/plans/2026-04-29-hy-mt-iphone.md)
