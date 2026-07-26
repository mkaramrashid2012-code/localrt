#!/usr/bin/env bash
# build.sh — builds llama.cpp for Android (arm64-v8a) using the NDK toolchain
# Requires: Android NDK (set ANDROID_NDK_HOME), CMake, Git
set -euo pipefail

if [[ -z "${ANDROID_NDK_HOME:-}" ]]; then
  echo "ERROR: ANDROID_NDK_HOME is not set."
  echo "Install the NDK via Android Studio > SDK Manager > SDK Tools > NDK,"
  echo "then: export ANDROID_NDK_HOME=/path/to/Android/sdk/ndk/<version>"
  exit 1
fi

REPO_URL="https://github.com/ggml-org/llama.cpp.git"
SRC_DIR="llama.cpp"
BUILD_DIR="build"
ABI="arm64-v8a"          # covers virtually all modern Android phones
API_LEVEL=24              # Android 7.0+; bump if you need newer-only APIs

if [[ ! -d "$SRC_DIR" ]]; then
  echo "Cloning llama.cpp..."
  git clone --depth 1 "$REPO_URL" "$SRC_DIR"
else
  echo "llama.cpp already present, pulling latest..."
  (cd "$SRC_DIR" && git pull)
fi

cd "$SRC_DIR"

cmake -B "$BUILD_DIR" \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI="$ABI" \
  -DANDROID_PLATFORM=android-$API_LEVEL \
  -DCMAKE_BUILD_TYPE=Release \
  -DLLAMA_BUILD_TESTS=OFF \
  -DLLAMA_BUILD_EXAMPLES=ON \
  -DGGML_OPENMP=OFF

echo "Building (Release)..."
cmake --build "$BUILD_DIR" --config Release -j"$(nproc)"

echo ""
echo "Done. Binaries in: $SRC_DIR/$BUILD_DIR/bin/"
echo ""
echo "Deploy to a device:"
echo "  adb push $BUILD_DIR/bin/llama-cli /data/local/tmp/"
echo "  adb push <your-model>.gguf /data/local/tmp/"
echo "  adb shell"
echo "  cd /data/local/tmp && chmod +x llama-cli"
echo "  ./llama-cli -m <your-model>.gguf -p \"hello\" --mmap   # low-RAM, layer-streamed"
echo "  ./llama-cli -m <your-model>.gguf -p \"hello\" --no-mmap # fully loaded, faster if it fits"
