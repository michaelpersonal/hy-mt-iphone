# Hy-MT1.5-1.8B-2bit on iPhone 14 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Run Tencent's Hy-MT1.5-1.8B-2bit translation model on an iPhone 14 via llama.cpp's SwiftUI example app.

**Architecture:** Build llama.cpp as an iOS XCFramework with Metal GPU support, download the pre-built GGUF (600MB), configure and deploy the bundled SwiftUI example app to iPhone 14 via Xcode.

**Tech Stack:** llama.cpp (C/C++), Swift/SwiftUI, Xcode, Metal, CMake, huggingface-cli

---

**Note:** This is a build/deploy workflow, not a typical coding project. There is no application code to write -- we are assembling and configuring existing components. "Tests" are verification steps (does it build, does it load, does it produce output).

---

### Task 1: Install prerequisites

**Context:** The build requires CMake and huggingface-cli. Xcode must already be installed with iOS SDK.

- [ ] **Step 1: Verify Xcode and CLI tools**

```bash
xcode-select -p
# Expected: /Applications/Xcode.app/Contents/Developer

xcodebuild -version
# Expected: Xcode 15.x or 16.x
```

If Xcode CLI tools are missing:
```bash
xcode-select --install
```

- [ ] **Step 2: Install CMake if missing**

```bash
cmake --version
# If not found:
brew install cmake
```

- [ ] **Step 3: Install huggingface-cli if missing**

```bash
huggingface-cli --help
# If not found:
pip install huggingface-hub
```

---

### Task 2: Clone llama.cpp and build XCFramework

**Context:** llama.cpp supports the `hunyuan-dense` architecture required by this model. The `build-xcframework.sh` script produces a universal XCFramework with Metal GPU support for iOS and macOS.

- [ ] **Step 1: Clone llama.cpp**

```bash
cd ~/code
git clone https://github.com/ggml-org/llama.cpp
cd llama.cpp
```

- [ ] **Step 2: Verify hunyuan-dense support exists in this build**

```bash
grep -r "hunyuan.dense" src/llama-arch.cpp
# Expected output should include:
# { LLM_ARCH_HUNYUAN_DENSE,    "hunyuan-dense"    },
```

If this line is missing, you're on an old branch. Pull latest `main`.

- [ ] **Step 3: Build the XCFramework**

```bash
./build-xcframework.sh
```

This takes several minutes. It cross-compiles for multiple Apple targets (iOS device, iOS simulator, macOS).

Expected output: `build-apple/llama.xcframework` directory created.

- [ ] **Step 4: Verify the framework was built**

```bash
ls -la build-apple/llama.xcframework/
# Expected: directories for ios-arm64, ios-arm64_x86_64-simulator, macos-arm64_x86_64
```

---

### Task 3: Download the GGUF model

**Context:** The pre-quantized 2-bit GGUF is ~600MB, published by the AngelSlim team. This is the file the app will load on-device.

- [ ] **Step 1: Download the GGUF**

```bash
cd ~/code/llama.cpp
mkdir -p models
huggingface-cli download AngelSlim/Hy-MT1.5-1.8B-2bit-GGUF \
  Hy-MT1.5-1.8B-2bit.gguf --local-dir ./models
```

- [ ] **Step 2: Verify the download**

```bash
ls -lh models/Hy-MT1.5-1.8B-2bit.gguf
# Expected: ~573MB file
```

- [ ] **Step 3: Quick sanity check on desktop (optional but recommended)**

If you built llama.cpp for macOS as part of the XCFramework build, test locally first:

```bash
# Build CLI if not already built
cmake -B build && cmake --build build --config Release -j

# Run a quick test
./build/bin/llama-cli \
  -m models/Hy-MT1.5-1.8B-2bit.gguf \
  -p "Translate to Chinese: Hello, how are you?" \
  -n 64
```

Expected: Model loads and produces Chinese text output. If this fails, the GGUF's quantization type may not be supported -- see Troubleshooting section below.

---

### Task 4: Configure and deploy the SwiftUI app

**Context:** llama.cpp ships a SwiftUI example at `examples/llama.swiftui/`. It needs the XCFramework linked and the model bundled.

- [ ] **Step 1: Open the Xcode project**

```bash
open examples/llama.swiftui/llama.swiftui.xcodeproj
```

- [ ] **Step 2: Configure signing**

In Xcode:
1. Select the `llama.swiftui` target in the project navigator
2. Go to **Signing & Capabilities** tab
3. Set **Team** to your Apple ID
4. Change **Bundle Identifier** to something unique (e.g., `com.yourname.llamaswiftui`)

- [ ] **Step 3: Verify the XCFramework is linked**

In Xcode:
1. Select the `llama.swiftui` target
2. Go to **General** tab > **Frameworks, Libraries, and Embedded Content**
3. Confirm `llama.xcframework` is listed
4. If missing: drag `build-apple/llama.xcframework` into this section, set to **Embed & Sign**

- [ ] **Step 4: Add the GGUF model to the app bundle**

In Xcode:
1. Right-click the `llama.swiftui` group in the project navigator
2. Select **Add Files to "llama.swiftui"**
3. Navigate to `models/Hy-MT1.5-1.8B-2bit.gguf`
4. Check **Copy items if needed** and **Add to targets: llama.swiftui**

This bundles the 600MB model into the app. Build and deploy will take a few minutes due to the file size.

- [ ] **Step 5: Connect iPhone 14 and select it as build target**

1. Connect iPhone 14 via USB
2. Unlock the phone and trust the computer if prompted
3. In Xcode's toolbar, select your iPhone 14 from the device dropdown

- [ ] **Step 6: Build and deploy**

Press `Cmd+R` in Xcode to build and run on the device.

First run may prompt you to trust the developer profile on the iPhone:
- Go to **Settings > General > VPN & Device Management** on the iPhone
- Tap your developer profile and tap **Trust**
- Re-run from Xcode

Expected: App launches on iPhone 14 showing the llama.swiftui interface.

---

### Task 5: Test translation inference

**Context:** The model is a translation model using the Hunyuan chat template. The GGUF metadata includes the chat template, which llama.cpp should apply automatically.

- [ ] **Step 1: Load the model in the app**

In the app on iPhone:
1. Tap to select/load the model file (`Hy-MT1.5-1.8B-2bit.gguf`)
2. Wait for model loading (may take a few seconds)

Expected: Status indicates model is loaded successfully.

- [ ] **Step 2: Test basic translation**

Enter this prompt in the chat interface:

```
Translate to Chinese: Hello, how are you today?
```

Expected: Model generates Chinese translation output. Note the time to first token and total generation time.

- [ ] **Step 3: Test additional language pairs**

Try these prompts one at a time:

```
Translate to French: The weather is beautiful this morning.
```

```
Translate to Japanese: I would like to order coffee, please.
```

```
Translate to English: 今天天气真好，适合出去散步。
```

- [ ] **Step 4: Note performance metrics**

Record:
- Time to first token (responsiveness)
- Tokens per second (generation speed)
- Memory usage (Xcode > Debug Navigator > Memory while model is loaded)
- Any thermal throttling observed

---

## Troubleshooting

### GGUF quantization type not supported

If llama.cpp fails to load the model with an error about unknown quantization type, the 2-bit SEQ format may not be natively supported in the GGUF. Fallback approach:

1. Download the full safetensors model instead:
```bash
huggingface-cli download tencent/Hy-MT1.5-1.8B-2bit --local-dir ./models/hy-mt-safetensors
```

2. Convert to GGUF using llama.cpp's converter:
```bash
python convert_hf_to_gguf.py ./models/hy-mt-safetensors --outfile models/hy-mt-converted.gguf
```

3. Quantize with a standard llama.cpp quantization:
```bash
./build/bin/llama-quantize models/hy-mt-converted.gguf models/hy-mt-q4_0.gguf Q4_0
```

Note: This re-quantizes to Q4_0 (4-bit), which is larger (~1GB) but universally supported. The translation quality may differ from the original 2-bit SEQ.

### Chat template issues

If the model produces garbage instead of translations, the chat template may not be applied. Try wrapping prompts manually with Hunyuan tokens:

```
<｜hy_begin of_sentence｜>Translate to Chinese: Hello<｜hy_placeholder no_3｜><｜hy_User｜>Translate to Chinese: Hello<｜hy_Assistant｜>
```

Or modify the SwiftUI app's prompt formatting in `llama.swiftui/Models/LlamaState.swift` to use the correct template.

### Build script fails

Common fixes:
```bash
# Missing Xcode CLI tools
xcode-select --install

# CMake not found
brew install cmake

# Permission denied
chmod +x build-xcframework.sh
```
