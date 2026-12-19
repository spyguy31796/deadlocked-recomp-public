# wintools.sh -> user-level Windows build tools for the B2 GPU run, all under %USERPROFILE%\Deadlocked\win\tools
set -e
source "$(dirname "${BASH_SOURCE[0]}")/envrc.sh"
T=$DL_WIN/win/tools; mkdir -p $T; cd $T
V=v29.0.1.1; echo "wgpu $V"  # same as fetch_wgpu.sh default at d8a0a45
[ -f wgpu.zip ] || curl -sSLf -o wgpu.zip "https://github.com/gfx-rs/wgpu-native/releases/download/$V/wgpu-windows-x86_64-msvc-release.zip"
rm -rf wgpu-native && mkdir wgpu-native && (cd wgpu-native && 7z x -y ../wgpu.zip >/dev/null) && ls wgpu-native wgpu-native/lib
L=19.1.7
[ -f llvm.exe ] || curl -sSLf -o llvm.exe "https://github.com/llvm/llvm-project/releases/download/llvmorg-$L/LLVM-$L-win64.exe"
sha256sum llvm.exe wgpu.zip
rm -rf llvm && mkdir llvm && (cd llvm && 7z x -y ../llvm.exe >/dev/null) && ls llvm/bin/clang-cl.exe llvm/bin/lld-link.exe
