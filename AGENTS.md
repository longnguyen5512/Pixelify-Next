# AGENTS.md

This file provides guidance to Antigravity and other AI coding agents when working with code in this repository.

## Overview

Pixelify-Next is a Magisk/KernelSU root module that brings Pixel-exclusive features (Pixel launcher, call screening, NGA, live wallpapers, Photos unlimited, and GMS fingerprint spoofing) to non-Pixel and older-Pixel devices. This checkout is the **`DEV`** branch of `longnguyen5512/Pixelify-Next` (`fork`), forked from `BasGame1/Pixelify-Next` (`origin`), tuned for the Pixel 5 (`redfin`, Android 17) stack in `../pixel5-root-suite/`. It bundles Quick Share / AirDrop via the nested `mosey-p8a/` submodule.

User docs: `README.md`, `installation.md`, `changelog.md`, `TODO.md`.

## Build

Gradle multi-project with two variants, `:beta` and `:stable` (see `settings.gradle`; shared config in `module.gradle`). The Pixel 5 build is **beta**. Entry point:

```bash
./build.sh -b         # beta: builds VK + no-VK zips, then cleans
./build.sh -s         # stable
./build.sh -a         # all
./build.sh            # interactive menu
./build_and_flash.sh  # build then adb-flash
```

Under the hood these call `./gradlew :beta:zipRelease` and `:beta:novkzipRelease` (`--no-configuration-cache`). The Gradle tasks (`beta/build.gradle`) assemble the module: `prepareMagiskFiles*` syncs `beta/module/` plus the Zygisk `.so`, and `buildMosey*` (an `Exec` task) runs `scripts/build_mosey.sh` to fold in the `mosey-p8a` submodule output. If `mosey-p8a/` isn't cloned, the mosey step is skipped with a warning. Output zips land in `out/` (`PixelifyNext-BETA-v7.1-no-VK.zip` is the one flashed via `ksud` on Pixel 5). Build config: `abiFilters "arm64-v8a"` only, NDK pinned by `rootProject.ext.ndkVersion`. There are no tests; verify on-device.

## Architecture

- **Two halves.** `beta/module/` is the shell module (install `customize.sh`, `post-fs-data.sh`, `service.sh`, per-feature `install_*.sh`, the WebUI in `webroot/`, and `config.prop`). `beta/zygisk/src/main/cpp/` is the native Zygisk library that does the per-app fingerprint spoofing (`pixelify.cpp`, `photos.cpp`, `camera.cpp`, `tensor*.cpp`).
- **Spoofing dispatch** is in `pixelify.cpp`: `getSpoofVars(package)` returns a per-package Pixel profile (GMS unstable → Pixel 2, Photos → Pixel XL, AICore/Bard, etc.). `isExcluded()` returns early and, in `preAppSpecialize`, sets `DLCLOSE_MODULE_LIBRARY` so the library is dropped from excluded processes.
- **`config.prop`** is the user-facing feature matrix (0/1). It is read by the shell scripts at install/boot. The `-no-VK` variant omits the Vulkan-related pieces.

## Pixel 5 invariants (do not regress)

- `isExcluded()` in `pixelify.cpp` **must** list `com.google.android.gms`, `com.android.vending`, and `com.eltavine.duckdetector`, so this module never spoofs them. AlwaysStrong owns attestation for those, and overlap breaks the `STRONG` verdict.
- In `config.prop`: `GLOBAL_SPOOFING=0` (never overwrite `ro.build.fingerprint` / `ro.product.model` globally — it must match `Build.FINGERPRINT` for BRENE / AlwaysStrong / Duck Detector), `ENABLE_DPS=0` (DPS already present from NikGapps on this device), and `QUICK_SHARE=1` (pulls in `mosey-p8a`).
- The `mosey-p8a` submodule points at the `longnguyen5512` fork. See `mosey-p8a/CLAUDE.md` for its own build and PAC/cfg80211 constraints.
