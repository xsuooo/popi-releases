# Popi — Open-Source & LGPLv2.1 Compliance Notice

Popi dynamically links against pure LGPL builds of **FFmpeg** and **libmpv** (compiled strictly with `--disable-gpl --disable-nonfree --disable-version3` and `-Dgpl=false`), together with permissive/LGPL supporting libraries such as **libass** (ISC), **dav1d** (BSD-2-Clause), **harfbuzz** (MIT), **fribidi** (LGPLv2.1+), **freetype** (FTL), **libplacebo** (LGPLv2.1+), and **mbedtls** (Apache-2.0).

## LGPLv2.1+ Obligations & User Rights
1. **Replaceable Shared Libraries**: FFmpeg and libmpv are distributed strictly as dynamically linked shared libraries (`libmpv-2.dll` on Windows; `libmpv.2.dylib` on macOS). Users may replace these libraries with ABI-compatible pure-LGPL builds.
2. **Full License Text**: The complete GNU Lesser General Public License v2.1 text is bundled alongside this notice in `COPYING.LESSER`.
3. **Corresponding Source & Reproducible Build Scripts**: Exact pinned dependency versions, reproducible LGPL build workflows, and corresponding source information are published publicly at:
   https://github.com/xsuooo/popi-releases
4. **Bundled CJK Fallback Font**: Popi bundles `Noto Sans SC Regular` under the SIL Open Font License 1.1 (`assets/fonts/OFL-1.1-LICENSE.txt`).

## Trademark Disclaimer
Popi is an independent third-party desktop media player compatible with Emby Server. Popi is not affiliated with, sponsored by, or endorsed by Emby LLC.
