# build.ps1 — builds llama.cpp for Windows (x64) using MSVC + CMake
# Requires: Visual Studio 2022 (Desktop C++ workload) or Build Tools, CMake, Git

$ErrorActionPreference = "Stop"

$repoUrl = "https://github.com/ggml-org/llama.cpp.git"
$srcDir  = "llama.cpp"
$buildDir = "build"

if (-not (Test-Path $srcDir)) {
    Write-Host "Cloning llama.cpp..."
    git clone --depth 1 $repoUrl $srcDir
} else {
    Write-Host "llama.cpp already present, pulling latest..."
    Push-Location $srcDir
    git pull
    Pop-Location
}

Push-Location $srcDir

# Configure. Toggle GGML_CUDA=ON if you have an NVIDIA GPU + CUDA toolkit installed
# for much faster inference than CPU-only.
cmake -B $buildDir `
    -G "Visual Studio 17 2022" -A x64 `
    -DCMAKE_BUILD_TYPE=Release `
    -DLLAMA_BUILD_TESTS=OFF `
    -DLLAMA_BUILD_EXAMPLES=ON `
    -DGGML_CUDA=OFF

Write-Host "Building (Release, this takes a few minutes)..."
cmake --build $buildDir --config Release -j

Write-Host ""
Write-Host "Done. Binary at: $srcDir\$buildDir\bin\Release\llama-cli.exe"
Write-Host ""
Write-Host "Run with a model, streaming layers from disk via mmap (low RAM mode):"
Write-Host "  .\$buildDir\bin\Release\llama-cli.exe -m <model.gguf> -p `"hello`" --mmap"
Write-Host ""
Write-Host "Run fully loaded into RAM (faster, needs enough RAM for the model):"
Write-Host "  .\$buildDir\bin\Release\llama-cli.exe -m <model.gguf> -p `"hello`" --no-mmap"

Pop-Location
