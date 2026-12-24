#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Popi — Pure LGPLv2.1 FFmpeg + libmpv Configuration & Binary Compliance Gate
# ==============================================================================
# Commercial closed-source distribution REQUIRES strict LGPL dynamic libraries.
# This script documents the canonical configure flags and enforces a hard CI gate
# that aborts immediately if any GPL or nonfree flag or binary marker is detected.

TARGET_OS="${1:-$(uname -s | tr '[:upper:]' '[:lower:]')}"
OUT_DIR="${2:-$(pwd)/native-libs/${TARGET_OS}}"

FFMPEG_LGPL_FLAGS=(
  "--enable-shared"
  "--disable-static"
  "--disable-gpl"
  "--disable-nonfree"
  "--disable-version3"
  "--disable-programs"
  "--disable-doc"
  "--disable-encoders"
  "--enable-encoder=png"
  "--enable-encoder=mjpeg"
  "--disable-muxers"
  "--enable-libdav1d"
)

# Note: libplacebo is mandatory/always-enabled in mpv v0.40+.
MPV_LGPL_FLAGS=(
  "-Dgpl=false"
  "-Dlibmpv=true"
  "-Dcplayer=false"
  "-Dmanpage-build=disabled"
  "-Dpdf-build=disabled"
  "-Dlua=disabled"
  "-Djavascript=disabled"
  "-Dlibbluray=disabled"
  "-Ddvdnav=disabled"
  "-Drubberband=disabled"
  "-Dvapoursynth=disabled"
)

if [[ "${TARGET_OS}" == "darwin" || "${TARGET_OS}" == "macos" ]]; then
  FFMPEG_LGPL_FLAGS+=("--enable-videotoolbox" "--enable-securetransport")
elif [[ "${TARGET_OS}" == "windows" || "${TARGET_OS}" == mingw* || "${TARGET_OS}" == msys* ]]; then
  FFMPEG_LGPL_FLAGS+=("--enable-d3d11va" "--enable-dxva2" "--enable-schannel")
  MPV_LGPL_FLAGS+=("-Dd3d11=enabled" "-Ddirect3d=disabled" "-Dd3d-hwaccel=enabled" "-Dgl=enabled" "-Dplain-gl=enabled" "-Dwasapi=enabled")
fi

FORBIDDEN_CONFIG_REGEX='--enable-gpl|--enable-nonfree|--enable-version3|gpl=true|--enable-libx264|--enable-libx265|--enable-libxvid|--enable-libvidstab|--enable-librubberband|--enable-postproc'
FORBIDDEN_BINARY_REGEX='--enable-gpl|--enable-nonfree|--enable-version3|--enable-libx264|--enable-libx265|--enable-libxvid|--enable-libvidstab|--enable-librubberband|--enable-postproc|x264_encoder_open|x264_param_default|x265_encoder_open|x265_api_get|xvid_encore|postproc_version|libx264-|libx265-|xvidcore\.dll|postproc-'

audit_build_config() {
  local config_text="$1"
  if echo "${config_text}" | grep -qE -- "${FORBIDDEN_CONFIG_REGEX}"; then
    echo "[FATAL] GPL, GPLv3, or nonfree configuration detected! Blocking build." >&2
    exit 1
  fi
  echo "[OK] LGPLv2.1 configure-flag audit passed (zero GPL/nonfree flags detected)."
}

audit_binary_lgpl() {
  local bin_path="$1"
  if [[ ! -f "${bin_path}" ]]; then
    echo "[FATAL] Binary not found for LGPL audit: ${bin_path}" >&2
    exit 1
  fi
  if grep -aEiq -- "${FORBIDDEN_BINARY_REGEX}" "${bin_path}"; then
    local matched
    matched="$(grep -aEio -- "${FORBIDDEN_BINARY_REGEX}" "${bin_path}" | sort -u | tr '\n' ' ')"
    echo "[FATAL] GPL/nonfree markers detected inside binary: ${bin_path} (${matched})" >&2
    echo "        Rebuild with strict LGPLv2.1 flags (--disable-gpl --disable-nonfree --disable-version3 -Dgpl=false)." >&2
    exit 1
  fi
  echo "[OK] Binary LGPLv2.1 audit passed: ${bin_path}"
}

if [[ -n "${AUDIT_BINARY:-}" ]]; then
  audit_binary_lgpl "${AUDIT_BINARY}"
  exit 0
fi

if [[ -n "${AUDIT_DIR:-}" ]]; then
  shopt -s nullglob
  found=0
  for bin in "${AUDIT_DIR}"/*.dll "${AUDIT_DIR}"/*.dylib; do
    found=1
    audit_binary_lgpl "${bin}"
  done
  if [[ "${found}" -eq 0 ]]; then
    echo "[FATAL] No shared libraries found in AUDIT_DIR=${AUDIT_DIR}" >&2
    exit 1
  fi
  exit 0
fi

echo "=== Target OS: ${TARGET_OS} ==="
echo "=== Output Dir: ${OUT_DIR} ==="
echo "FFmpeg flags: ${FFMPEG_LGPL_FLAGS[*]}"
echo "libmpv flags: ${MPV_LGPL_FLAGS[*]}"

audit_build_config "${FFMPEG_LGPL_FLAGS[*]} ${MPV_LGPL_FLAGS[*]}"

if [[ "${AUDIT_ONLY:-0}" == "1" ]]; then
  echo "AUDIT_ONLY=1 set; skipping compilation."
  exit 0
fi

if [[ "${TARGET_OS}" == "windows" || "${TARGET_OS}" == mingw* || "${TARGET_OS}" == msys* ]]; then
  exec bash "$(dirname "$0")/build-windows-lgpl-mpv.sh" "${OUT_DIR}"
fi

cat <<'EOF'
[INFO] macOS native build runner recipe:
  1. Fetch pinned FFmpeg (n7.1.1) and mpv (v0.40.0) with dav1d, libass, harfbuzz,
     fribidi, freetype, libplacebo, and MoltenVK (all LGPLv2.1/MIT/BSD/ISC/Apache-2.0).
  2. Configure & build FFmpeg with FFMPEG_LGPL_FLAGS and audit `ffmpeg -buildconf`.
  3. Configure & build mpv with Meson using MPV_LGPL_FLAGS.
  4. Verify via `AUDIT_DIR=<out> bash scripts/build-lgpl-mpv/build-lgpl.sh macos` and `otool -L`.
EOF
