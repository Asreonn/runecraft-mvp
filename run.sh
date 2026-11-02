#!/usr/bin/env bash
# Play RuneCraft on the discrete NVIDIA GPU of a hybrid laptop (PRIME render offload). Godot's GL renderer otherwise
# runs on the integrated GPU: measured here 13-14 ms per frame on the Intel iGPU vs 2 ms on the RTX 4060 (docs/PERF.md).
# Without an NVIDIA driver it simply starts on the default GPU. Extra arguments go to Godot (e.g. ./run.sh -- --seed 42).
cd "$(dirname "$0")"
if [ -e /usr/share/glvnd/egl_vendor.d/10_nvidia.json ] || command -v nvidia-smi >/dev/null 2>&1; then
  export __NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia __VK_LAYER_NV_optimus=NVIDIA_only
  [ -e /usr/share/glvnd/egl_vendor.d/10_nvidia.json ] && export __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/10_nvidia.json
fi
exec "${GODOT_BIN:-godot}" --path . "$@"
