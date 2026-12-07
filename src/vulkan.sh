#!/bin/bash
# vulkaninfo runs and reports a device.
. "$(dirname "$0")/lib.sh"

require vulkaninfo
if ! out=$(vulkaninfo --summary 2>&1); then
  echo "$out"
  fail "vulkaninfo --summary"
  exit 1
fi
mapfile -t devices < <(grep -oP 'deviceName\s*=\s*\K.*' <<<"$out")
grep_no_errors "no Vulkan loader errors (vulkaninfo)" "$out"
check "Vulkan device(s) found: ${#devices[@]}" test "${#devices[@]}" -gt 0
for d in "${devices[@]}"; do echo "  - $d"; done

# Running vkcube requires a display. We can use virtual displays for
# GH runners (xvfb for X11 and weston headless for wayland).
# This doesn't test the actual pixels being rendered (so it wouldn't catch
# something like a completely black screen). It just ensures that vkcube
# exits with the right return code.
run_vkcube() { # $1 = wsi (xcb|wayland)
  require vkcube
  # Checks to see if the "--wsi" option is valid
  # if invalid, runs the separate binary
  if [ "$2" == "false" ]; then
    if [ "$1" == "xcb" ]; then
      out=$(vkcube --c 100 2>&1)
      rc=$?
    elif [ "$1" == "wayland" ]; then
      out=$(vkcube-wayland --c 100 2>&1)
      rc=$?
    fi
  else
    out=$(vkcube --c 100 --wsi "$1" 2>&1)
    rc=$?
  fi
  [ "$rc" -eq 0 ] || echo "$out"
  check "vkcube runs ($1)" test "$rc" -eq 0
  grep_no_errors "no Vulkan loader errors (vkcube $1)" "$out"
}

USE_WSI=true

if [ -n "$(command -v vkcube-wayland)" ]; then
  USE_WSI=false
fi

if [ -n "$DISPLAY" ]; then
  run_vkcube xcb $USE_WSI
else
  skip "vkcube x11 (no DISPLAY)"
fi

if [ -n "$WAYLAND_DISPLAY" ]; then
  run_vkcube wayland $USE_WSI
else
  skip "vkcube wayland (no WAYLAND_DISPLAY)"
fi

exit "$FAILED"
