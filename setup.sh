#!/bin/bash
set -e

echo "=== Step 1: Check prerequisites ==="
xcode-select -p || { echo "ERROR: Xcode CLI tools missing. Run: xcode-select --install"; exit 1; }
command -v cmake || { echo "Installing cmake..."; brew install cmake; }
command -v huggingface-cli || { echo "Installing huggingface-cli..."; pip install huggingface-hub; }

echo "=== Step 2: Clone llama.cpp ==="
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

if [ -d "llama.cpp" ]; then
    echo "llama.cpp already exists, pulling latest..."
    cd llama.cpp && git pull && cd ..
else
    git clone https://github.com/ggml-org/llama.cpp
fi
cd llama.cpp

echo "=== Verify hunyuan-dense support ==="
grep "hunyuan.dense" src/llama-arch.cpp || { echo "ERROR: hunyuan-dense not supported in this build"; exit 1; }
echo "hunyuan-dense support confirmed"

echo "=== Step 3: Build XCFramework (this takes several minutes) ==="
./build-xcframework.sh
ls build-apple/llama.xcframework/ || { echo "ERROR: XCFramework build failed"; exit 1; }
echo "XCFramework built successfully"

echo "=== Step 4: Download GGUF model (~600MB) ==="
mkdir -p models
huggingface-cli download AngelSlim/Hy-MT1.5-1.8B-2bit-GGUF \
    Hy-MT1.5-1.8B-2bit.gguf --local-dir ./models
ls -lh models/Hy-MT1.5-1.8B-2bit.gguf

echo "=== Step 5: Desktop sanity check ==="
cmake -B build && cmake --build build --config Release -j
echo "Running test inference..."
./build/bin/llama-cli \
    -m models/Hy-MT1.5-1.8B-2bit.gguf \
    -p "Translate to Chinese: Hello, how are you?" \
    -n 64

echo ""
echo "============================================"
echo "  CLI steps complete!"
echo "============================================"
echo ""
echo "Next steps in Xcode:"
echo ""
echo "  1. Open the project:"
echo "     open examples/llama.swiftui/llama.swiftui.xcodeproj"
echo ""
echo "  2. Set signing: target > Signing & Capabilities > set Team + unique Bundle ID"
echo "  3. Verify framework: General > Frameworks > confirm llama.xcframework is linked"
echo "  4. Add model: Right-click project > Add Files > models/Hy-MT1.5-1.8B-2bit.gguf"
echo "  5. Connect iPhone via USB, select it in toolbar, press Cmd+R"
echo "  6. Trust dev profile on iPhone: Settings > General > VPN & Device Management"
echo "  7. Test: Load model in app, enter 'Translate to Chinese: Hello, how are you today?'"
echo ""
