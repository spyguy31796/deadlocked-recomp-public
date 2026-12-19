set -e
cd ~/deadlocked/tools
[ -x bin/micromamba ] || curl -Ls https://micro.mamba.pm/api/micromamba/linux-64/latest | tar -xj bin/micromamba
export MAMBA_ROOT_PREFIX=$HOME/deadlocked/tools/mamba
./bin/micromamba create -y -p $HOME/deadlocked/tools/env -c conda-forge \
  clang clangxx lld llvm-tools cmake ninja python=3.12 pkg-config sdl2 sdl3 \
  xorg-libx11 xorg-libxext xorg-libxrandr xorg-libxcursor xorg-libxi xorg-libxfixes xorg-libxscrnsaver xorg-xorgproto \
  wayland wayland-protocols libxkbcommon libvulkan-headers libvulkan-loader libgl-devel libegl-devel mesalib \
  pulseaudio-client alsa-lib libudev libdrm git zlib zstd lz4-c 7zip unzip libcxx
