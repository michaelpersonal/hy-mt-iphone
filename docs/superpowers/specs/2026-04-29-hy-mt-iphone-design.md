# Running Hy-MT1.5-1.8B-2bit on iPhone 14 via llama.cpp

## Goal

Get Tencent's Hy-MT1.5-1.8B-2bit translation model running on an iPhone 14 (A15 Bionic) for testing inference quality and speed. Not building a production app -- just a functional test.

## Model Summary

- **Model**: [tencent/Hy-MT1.5-1.8B-2bit](https://huggingface.co/tencent/Hy-MT1.5-1.8B-2bit)
- **Type**: Translation (33 languages, 1,056 directions)
- **Architecture**: `HunYuanDenseV1ForCausalLM` ("hunyuan-dense")
- **Parameters**: 1.8B
- **Quantization**: 2-bit SEQ (Stretched Elastic Quantization), weights = {-1.5, -0.5, 0.5, 1.5}
- **Size**: 574MB (safetensors), ~600MB (GGUF)
- **GGUF**: [AngelSlim/Hy-MT1.5-1.8B-2bit-GGUF](https://huggingface.co/AngelSlim/Hy-MT1.5-1.8B-2bit-GGUF)
- **Context length**: 262,144 tokens

## Target Device

- **iPhone 14** (A15 Bionic)
- 6GB RAM -- model fits comfortably at 574MB + runtime overhead
- 5-core GPU with Metal support
- No ARM SME2 -- uses NEON kernels (still performant for this model size)

## Approach: llama.cpp SwiftUI Example App

llama.cpp already supports the `hunyuan-dense` architecture natively. The project includes a SwiftUI iOS example app with Metal GPU acceleration. We build the XCFramework, load the pre-built GGUF, and run on-device.

### Why This Approach

- llama.cpp has first-class `hunyuan-dense` support
- Official GGUF already published by AngelSlim
- Scripted iOS build process (`build-xcframework.sh`)
- Metal GPU acceleration out of the box
- 600MB model is trivially small for iPhone 14

### Alternatives Considered

1. **Pre-built App Store GGUF apps** -- Rejected because most ship older llama.cpp versions unlikely to support `hunyuan-dense`.
2. **Core ML conversion** -- Rejected because the custom 2-bit SEQ quantization is non-standard and unlikely to convert cleanly. High effort, high risk of failure.

## Prerequisites

- Mac with Xcode 15+ and CMake installed (`brew install cmake` if needed)
- iPhone 14 connected via USB
- Apple Developer account (free tier sufficient for sideloading)
- `huggingface-cli` installed (`pip install huggingface-hub`)
- ~1GB free storage on iPhone

## Implementation Steps

### Step 1: Clone and build llama.cpp XCFramework

```bash
git clone https://github.com/ggml-org/llama.cpp
cd llama.cpp
./build-xcframework.sh
```

Produces `build-apple/llama.xcframework` with Metal support for iOS/macOS.

### Step 2: Download the GGUF model

```bash
huggingface-cli download AngelSlim/Hy-MT1.5-1.8B-2bit-GGUF \
  Hy-MT1.5-1.8B-2bit.gguf --local-dir ./models
```

### Step 3: Open and configure the Xcode project

1. Open `examples/llama.swiftui/llama.swiftui.xcodeproj` in Xcode
2. Set signing team (your Apple ID)
3. Set bundle identifier to something unique
4. Select iPhone 14 as build target

### Step 4: Add the model to the app

Option A (simplest): Add the GGUF file to the Xcode project's resources so it gets bundled with the app. This increases build/deploy time but is straightforward.

Option B: Install the app first, then transfer the GGUF via Xcode > Devices and Simulators > [device] > app container, or via the Files app.

### Step 5: Run and test translation

Launch the app on iPhone. Select the model. Test with prompts like:

```
Translate to Chinese: Hello, how are you today?
Translate to French: The weather is beautiful this morning.
Translate to Japanese: I would like to order coffee, please.
```

The model uses the Hunyuan chat template with special tokens, which the GGUF metadata includes.

## Potential Issues and Mitigations

| Issue | Mitigation |
|-------|------------|
| 2-bit SEQ quant type not recognized by llama.cpp | Use latest llama.cpp main branch; if still fails, re-quantize from FP16 safetensors using llama.cpp's built-in quantizer |
| Chat template not applied correctly | Manually format prompts with Hunyuan tokens, or modify the SwiftUI app's prompt formatting |
| Slow inference on A15 without SME2 | Expected -- NEON is slower but functional; the Android demo runs on Snapdragon 865 (older chip) |
| Build script fails on Apple Silicon Mac | Ensure CMake and Xcode CLI tools are installed; check llama.cpp issues for known build fixes |

## Success Criteria

- Model loads without errors on iPhone 14
- Can submit a translation prompt and receive output
- Inference completes in a reasonable time (< 30s for a short translation)
