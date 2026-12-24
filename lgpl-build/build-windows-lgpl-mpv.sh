#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Popi — Reproducible Pure-LGPLv2.1 Windows x64 libmpv-2.dll Builder (MSYS2 MINGW64)
# ==============================================================================
# Builds pinned FFmpeg + mpv (libmpv-2.dll) strictly under LGPLv2.1+ with ZERO
# GPL / GPLv3 / nonfree components, collects only audited non-GPL runtime DLLs,
# verifies package licenses via pacman, and runs binary marker scanning.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT_DIR="${1:-$(pwd)/dist/lgpl-libmpv-win64}"
WORK_DIR="${WORK_DIR:-$(pwd)/_lgpl_build}"
PREFIX="${WORK_DIR}/prefix"

FFMPEG_TAG="${FFMPEG_TAG:-n7.1.1}"
MPV_TAG="${MPV_TAG:-v0.40.0}"
JOBS="${JOBS:-$(nproc 2>/dev/null || echo 4)}"

mkdir -p "${WORK_DIR}" "${PREFIX}" "${OUT_DIR}/libmpv/include/mpv" "${OUT_DIR}/runtime"

export PKG_CONFIG_PATH="${PREFIX}/lib/pkgconfig:${MINGW_PREFIX:-/ucrt64}/lib/pkgconfig"
export PATH="${PREFIX}/bin:${PATH}"

echo "=== [1/6] Auditing installed MSYS2 package licenses ==="
# Ensure zero GPL-only media codecs are even present in the build sysroot.
PKG_PREFIX="${MINGW_PACKAGE_PREFIX:-mingw-w64-ucrt-x86_64}"
FORBIDDEN_PKGS=(
  "${PKG_PREFIX}-x264"
  "${PKG_PREFIX}-x265"
  "${PKG_PREFIX}-xvidcore"
  "${PKG_PREFIX}-rubberband"
  "${PKG_PREFIX}-vid.stab"
  "${PKG_PREFIX}-ffmpeg"
  "${PKG_PREFIX}-mpv"
)
for pkg in "${FORBIDDEN_PKGS[@]}"; do
  if pacman -Q "${pkg}" >/dev/null 2>&1; then
    echo "[FATAL] Forbidden GPL/preinstalled media package detected in sysroot: ${pkg}" >&2
    exit 1
  fi
done
echo "[OK] Sysroot free of forbidden GPL media packages."

echo "=== [2/6] Fetching pinned FFmpeg (${FFMPEG_TAG}) and mpv (${MPV_TAG}) ==="
if [[ ! -d "${WORK_DIR}/ffmpeg" ]]; then
  git clone --depth 1 --branch "${FFMPEG_TAG}" https://github.com/FFmpeg/FFmpeg.git "${WORK_DIR}/ffmpeg"
fi
if [[ ! -d "${WORK_DIR}/mpv" ]]; then
  git clone --depth 1 --branch "${MPV_TAG}" https://github.com/mpv-player/mpv.git "${WORK_DIR}/mpv"
fi

FFMPEG_COMMIT="$(git -C "${WORK_DIR}/ffmpeg" rev-parse HEAD)"
MPV_COMMIT="$(git -C "${WORK_DIR}/mpv" rev-parse HEAD)"
echo "Pinned FFmpeg: ${FFMPEG_TAG} (${FFMPEG_COMMIT})"
echo "Pinned mpv   : ${MPV_TAG} (${MPV_COMMIT})"

echo "=== [3/6] Building Pure-LGPLv2.1 FFmpeg (${FFMPEG_TAG}) ==="
FFMPEG_FLAGS=(
  "--prefix=${PREFIX}"
  "--target-os=mingw32"
  "--arch=x86_64"
  "--enable-static"
  "--disable-shared"
  "--disable-gpl"
  "--disable-nonfree"
  "--disable-version3"
  "--disable-debug"
  "--disable-doc"
  "--disable-programs"
  "--disable-avdevice"
  "--disable-encoders"
  "--enable-encoder=png"
  "--enable-encoder=mjpeg"
  "--disable-muxers"
  "--enable-muxer=image2"
  "--disable-indevs"
  "--disable-outdevs"
  "--enable-runtime-cpudetect"
  "--enable-d3d11va"
  "--enable-dxva2"
  "--enable-schannel"
  "--enable-zlib"
  "--enable-bzlib"
  "--enable-libdav1d"
  "--enable-libxml2"
  "--disable-autodetect"
  "--enable-iconv"
)

# Verify configure flags against compliance gate before building
if echo "${FFMPEG_FLAGS[*]}" | grep -qE -- "--enable-gpl|--enable-nonfree|--enable-version3|--enable-libx264|--enable-libx265|--enable-postproc"; then
  echo "[FATAL] FFmpeg flags violated LGPLv2.1 gate!" >&2
  exit 1
fi

if [[ "${BUILD_STAGE:-all}" == "all" || "${BUILD_STAGE:-all}" == "ffmpeg" ]]; then
  if [[ -f "${PREFIX}/lib/libavcodec.a" && -f "${PREFIX}/lib/pkgconfig/libavcodec.pc" ]]; then
    echo "[OK] Reusing cached Pure-LGPLv2.1 FFmpeg (${FFMPEG_TAG}) in ${PREFIX}."
  else
    mkdir -p "${WORK_DIR}/ffmpeg-build"
    pushd "${WORK_DIR}/ffmpeg-build" >/dev/null
    "${WORK_DIR}/ffmpeg/configure" "${FFMPEG_FLAGS[@]}"
    # Hard gate on generated config.h: zero GPL / GPLv3 / nonfree / GPL encoders
    grep -qE '^#define CONFIG_GPL 0$' config.h || { echo "[FATAL] CONFIG_GPL != 0" >&2; exit 1; }
    grep -qE '^#define CONFIG_NONFREE 0$' config.h || { echo "[FATAL] CONFIG_NONFREE != 0" >&2; exit 1; }
    grep -qE '^#define CONFIG_GPLV3 0$' config.h || { echo "[FATAL] CONFIG_GPLV3 != 0" >&2; exit 1; }
    grep -qE '^#define CONFIG_LGPLV3 0$' config.h || { echo "[FATAL] CONFIG_LGPLV3 != 0" >&2; exit 1; }
    grep -qE '^#define CONFIG_LIBX264 0$' config.h || { echo "[FATAL] CONFIG_LIBX264 != 0" >&2; exit 1; }
    grep -qE '^#define CONFIG_LIBX265 0$' config.h || { echo "[FATAL] CONFIG_LIBX265 != 0" >&2; exit 1; }
    grep -qE '^#define CONFIG_POSTPROC 0$' config.h || { echo "[FATAL] CONFIG_POSTPROC != 0" >&2; exit 1; }
    echo "[OK] FFmpeg config.h verified: CONFIG_GPL=0, CONFIG_NONFREE=0, CONFIG_GPLV3=0, CONFIG_LGPLV3=0, LIBX264=0, LIBX265=0, POSTPROC=0"
    make -j"${JOBS}"
    make install
    popd >/dev/null
  fi
fi

if [[ "${BUILD_STAGE:-all}" == "ffmpeg" ]]; then
  echo "=== BUILD_STAGE=ffmpeg complete ==="
  exit 0
fi

echo "=== [4/6] Building Pure-LGPLv2.1 libmpv (${MPV_TAG}) ==="
MPV_FLAGS=(
  "--prefix=${PREFIX}"
  "--buildtype=release"
  "-Dgpl=false"
  "-Dlibmpv=true"
  "-Dcplayer=false"
  "-Dtests=false"
  "-Dmanpage-build=disabled"
  "-Dhtml-build=disabled"
  "-Dpdf-build=disabled"
  "-Dlua=disabled"
  "-Djavascript=disabled"
  "-Dlibbluray=disabled"
  "-Ddvdnav=disabled"
  "-Drubberband=disabled"
  "-Dvapoursynth=disabled"
  "-Dopenal=disabled"
  "-Dsdl2=disabled"
  "-Dsdl2-audio=disabled"
  "-Dsdl2-gamepad=disabled"
  "-Dsdl2-video=disabled"
  "-Dsixel=disabled"
  "-Dlibarchive=disabled"
  "-Dd3d11=enabled"
  "-Ddirect3d=disabled"
  "-Dd3d-hwaccel=enabled"
  "-Dd3d9-hwaccel=enabled"
  "-Dgl=enabled"
  "-Dplain-gl=enabled"
  "-Dgl-win32=enabled"
  "-Dgl-dxinterop=auto"
  "-Dshaderc=enabled"
  "-Dspirv-cross=enabled"
  "-Dvulkan=auto"
  "-Dwasapi=enabled"
  "-Dlcms2=enabled"
  "-Duchardet=auto"
  "-Dzimg=disabled"
)

rm -rf "${WORK_DIR}/mpv-build"
meson setup "${WORK_DIR}/mpv-build" "${WORK_DIR}/mpv" "${MPV_FLAGS[@]}"
grep -qE '^#define HAVE_GPL 0$' "${WORK_DIR}/mpv-build/config.h" || { echo "[FATAL] mpv HAVE_GPL != 0" >&2; exit 1; }
echo "[OK] mpv config.h verified: HAVE_GPL=0"
ninja -C "${WORK_DIR}/mpv-build" -j"${JOBS}"

echo "=== [5/6] Staging libmpv-2.dll, import lib, headers & transitive non-GPL runtime DLLs ==="
cp -f "${WORK_DIR}/mpv-build/libmpv-2.dll" "${OUT_DIR}/runtime/libmpv-2.dll"
cp -f "${WORK_DIR}/mpv-build/libmpv.dll.a" "${OUT_DIR}/libmpv/libmpv.dll.a"
cp -f "${WORK_DIR}/mpv/include/mpv/"*.h "${OUT_DIR}/libmpv/include/mpv/"

MINGW_BIN="${MINGW_PREFIX:-/ucrt64}/bin"
AUDIT_LOG="${OUT_DIR}/AUDIT_REPORT.txt"
{
  echo "Popi Pure-LGPLv2.1 Windows x64 libmpv Build Audit"
  echo "================================================="
  echo "BuiltAtUTC    : $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "FFmpeg        : ${FFMPEG_TAG} (${FFMPEG_COMMIT})"
  echo "mpv           : ${MPV_TAG} (${MPV_COMMIT})"
  echo "FFmpeg Flags  : ${FFMPEG_FLAGS[*]}"
  echo "mpv Flags     : ${MPV_FLAGS[*]}"
  echo ""
  echo "--- Runtime DLL Dependency & License Audit ---"
} > "${AUDIT_LOG}"

# BFS resolve all non-Windows DLL dependencies from MINGW64/bin
declare -A VISITED=()
QUEUE=("${OUT_DIR}/runtime/libmpv-2.dll")
VISITED["libmpv-2.dll"]=1

while [[ ${#QUEUE[@]} -gt 0 ]]; do
  CURRENT="${QUEUE[0]}"
  QUEUE=("${QUEUE[@]:1}")

  while IFS= read -r dll_name; do
    [[ -z "${dll_name}" ]] && continue
    lower_name="$(echo "${dll_name}" | tr '[:upper:]' '[:lower:]')"
    [[ -n "${VISITED[${lower_name}]:-}" ]] && continue
    VISITED["${lower_name}"]=1

    if [[ -f "${MINGW_BIN}/${dll_name}" ]]; then
      cp -f "${MINGW_BIN}/${dll_name}" "${OUT_DIR}/runtime/${dll_name}"
      QUEUE+=("${OUT_DIR}/runtime/${dll_name}")

      owner_pkg="$(pacman -Qoq "${MINGW_BIN}/${dll_name}" 2>/dev/null || echo "UNKNOWN")"
      pkg_lic="$(pacman -Qi "${owner_pkg}" 2>/dev/null | awk -F': ' '/^Licenses/{print $2; exit}' || echo "UNKNOWN")"
      echo "  [BUNDLED] ${dll_name} <- ${owner_pkg} | Licenses: ${pkg_lic}" | tee -a "${AUDIT_LOG}"

      # Strict license gate: allow LGPL, MIT, BSD, ISC, Apache, Zlib, FTL, MPL,
      # Public Domain, bzip2, libpng, Khronos, and GCC Runtime Library Exception.
      # Reject any pure GPL library without LGPL/permissive/GCC-exception alternative.
      if echo "${pkg_lic}" | grep -Eiq '\bGPL' && \
         ! echo "${pkg_lic}" | grep -Eiq 'LGPL|FTL|MIT|BSD|Apache|ISC|MPL|GCC-exception|custom:GPL-with-GCC-exception|spdx:GPL-3\.0-or-later WITH GCC-exception'; then
        echo "[FATAL] Pure GPL-only runtime dependency detected: ${dll_name} (${owner_pkg} : ${pkg_lic})" >&2
        exit 1
      fi
    else
      echo "  [SYSTEM]  ${dll_name}" >> "${AUDIT_LOG}"
    fi
  done < <(objdump -p "${CURRENT}" | awk '/DLL Name:/{print $3}')
done

echo "=== [6/6] Running strict binary GPL marker scan across ALL staged DLLs ==="
AUDIT_DIR="${OUT_DIR}/runtime" bash "${SCRIPT_DIR}/build-lgpl.sh" windows | tee -a "${AUDIT_LOG}"

echo "" >> "${AUDIT_LOG}"
echo "--- SHA-256 Checksums ---" >> "${AUDIT_LOG}"
(cd "${OUT_DIR}/runtime" && sha256sum *.dll) | tee -a "${AUDIT_LOG}"

echo "=== Pure-LGPLv2.1 Windows x64 libmpv build complete: ${OUT_DIR} ==="
