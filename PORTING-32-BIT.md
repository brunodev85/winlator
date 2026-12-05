# Experimental 32-bit port status

**There is no working 32-bit Android APK in this repository yet.** Do not install
or redistribute an ARM64 APK as if it supported 32-bit-only phones. Winlator is
Wine compatibility software, not a Windows 7/10 operating-system image: its
Windows version setting changes what applications see, not the underlying OS.
The existing 64-bit Wine setup has Windows 7 and 10 compatibility settings and
can run some 32-bit Windows programs through WoW64. Compatibility is not assured.

## ARMv7 build path (experimental)

The `Experimental ARMv7 APK` workflow builds only the 32-bit target from the
community [Spektralnerd Winlator ARMv7 port](https://github.com/Spektralnerd/winlator-app/tree/armv7),
pinned to commit `4bb18f892a400247a8f02dee78735d3fb114a633`. It uses that
port's LGPL-2.1 source and scripts: cross-build ARMHF glibc, patched Box86,
ALSA and graphics libraries; build custom i386 Wine and a Win32 prefix; check
and assemble the runtime; fetch the official Android FluidSynth dependencies;
then build an `armeabi-v7a` debug APK. The source and its license are fetched
by `scripts/prepare-armv7-port.sh` into a separate build directory. This is a
separate community source tree, not the original `app` submodule or the earlier
landscape patch. The workflow checks ELF architecture and that key bundled
assets match the staged 32-bit assets. A separate retry workflow produced an
experimental debug prerelease, not a production release.

The ARMHF library, Wine and runtime-assembly stages succeeded in run
[47450065729](https://github.com/kushaladhikari982648-lgtm/winlator-for-entry-level/actions/runs/47450065729).
The APK was built and its packaging checked in run
[47453005210](https://github.com/kushaladhikari982648-lgtm/winlator-for-entry-level/actions/runs/47453005210).
An updated build in [run 47471467266](https://github.com/kushaladhikari982648-lgtm/winlator-for-entry-level/actions/runs/47471467266) adds a fragment restoration fix for a reported startup crash. This does not establish that the fix works on a phone; it has not yet been retested on one. The upstream port uses a publicly available debug signing
key: APKs are experimental, cannot be trusted as production releases, and may
not update other Winlator installations. Back up data before testing. Runtime
libraries and Wine are built by the workflow, not checked into this repository;
third-party source and packages must be reviewed and their license notices
retained before distributing binaries. An APK passing packaging checks does not
prove Wine, a browser, a particular game or PowerVR acceleration works.

## What is here

* `design/landscape-ui.png` is the selected concept, not a screenshot.
* `patches/winlator-landscape.patch` contains the first, lightweight landscape
  navigation and dark palette changes for the pinned `app` submodule. It uses
  existing native Android views, not a web UI. It is an adaptation, not a
  pixel-perfect implementation of the concept.
* `scripts/build-box86-armhf.sh` builds **one experimental component**: Box86
  v0.3.8 for Linux ARMv7 hard-float with NEON. A cross-build has succeeded and
  its ELF header was checked, but it has not been run on a phone. It does not
  build Wine or an APK, integrate with Winlator, or work on CPUs without NEON.
  Its glibc requirements must be matched to the eventual Linux userspace. The
  exact Box86 source commit is pinned in the script. The script makes two small
  build-time source adjustments for older GCC (ARMv7 assembler flags and FPSCR
  instructions); those changes have not been tested on hardware. Box86 is an
  upstream project; retain its license and source/notice obligations when
  distributing it.
* `scripts/build-wine-x86.sh` is an experimental recipe for building the
  **Winlator-custom Wine 10.10 source** for x86 Linux and i386 Windows PE DLLs.
  It requires 32-bit X11, OpenGL, FreeType, fontconfig, ALSA and GnuTLS at build
  time, verifies selected outputs, and creates a staging archive. This new
  recipe and its workflow have not yet successfully run; it is not integrated
  into an Android rootfs or tested with Box86. These requirements are build
  settings, not proof that graphics, audio, browser TLS or Windows apps work.
* `Experimental builds` is a manually triggered GitHub Actions workflow that
  attempts both component builds and a **separate ARM64 debug APK** with the
  UI patch. These jobs have not been verified on hardware. Debug APKs are signed
  with a debug key, not a production key.

## Example target: Tecno Spark 4 Lite

Published specifications describe the Spark 4 Lite as a MediaTek Helio A22
with four Cortex-A53 cores, a PowerVR GE83xx-series GPU, 2 GB RAM and Android 9;
listings disagree on the precise GE8300/GE8320 GPU name and Android Go labeling
([GSMArena](https://www.gsmarena.com/tecno_spark_4_lite-10007.php),
[GSMchoice](https://www.gsmchoice.com/en/catalogue/tecno/spark4lite/)).
The CPU's 64-bit capability does not prove a particular Android installation
supports 64-bit apps. Check the actual device's supported ABIs and GLES/Vulkan
drivers. Treat this as an example baseline, not a verified device profile.

ExaGear working on a phone suggests some 32-bit x86 programs are feasible on
that device; it does not supply the missing Winlator components or establish
that Wine, browsers, all games, or Windows itself will work. For this class of
phone, prioritize a 32-bit x86 Wine smoke test, GLES rendering, low memory use,
and older games; defer optional Vulkan/DirectX paths until tested.

## Why a 32-bit port needs more work

The checked-in app has `arm64-v8a` JNI libraries, CMake paths hard-coded to
those libraries, an ARM64 rootfs and a Box64 launcher. An ARMv7 APK filter alone
would be misleading. A real port must include and validate all of the following:

Run `scripts/check-android-abi.py app/app/src/main/jniLibs/arm64-v8a
app/app/src/main/jniLibs/armeabi-v7a` after initializing the app submodule to
compare the prebuilt JNI filenames and ELF architectures. The current checkout
is missing all 24 matching ARMv7 prebuilt libraries. This inventory does not
cover native libraries generated by CMake, dependencies, or ABI compatibility;
a passing result is necessary but not sufficient for an APK to run.

1. ARMv7 Android JNI libraries and their complete dependency closures (including
   audio, glib, FluidSynth, renderer and C++ runtime), with CMake selecting the
   correct ABI. Check every packaged `.so`, not just its folder name.
2. A compatible 32-bit ARM Linux userspace, loader and libraries, including the
   Winlator-specific integration and services. Match glibc, hard/soft-float ABI,
   minimum kernel, NEON requirements, and Android linker/execution restrictions.
3. Box86 integration and a compatible **32-bit x86 Wine** build with Winlator's
   patches, Windows DLLs and container templates. Wine and Box86 are separate
   projects and require their own build and licensing compliance. The current
   launcher always invokes Box64 and expects the existing Wine/rootfs layout.
4. Compatible graphics and audio paths for PowerVR. Test OpenGL ES support and
   Vulkan availability per device; Turnip is an Adreno-specific driver. Avoid
   assuming a particular driver or universally best settings for all PowerVRs.
5. Fresh-install and upgrade tests, x86 Wine smoke tests, Windows 7/10 mode
   tests, browser networking and TLS tests, and representative games on actual
   32-bit PowerVR hardware. Test memory usage, frame times, heat and crashes.

The upstream source includes Wine Gecko and an Internet Explorer entry, but
that is not proof that modern websites work or are secure. Gecko is not a
current full-featured browser. Browser compatibility, HTTPS and security must
be tested with an appropriate supported browser; use Android's up-to-date
browser for sensitive browsing until then.

## Building the pieces

For the landscape ARM64 debug build, install JDK 17 and the Android SDK with
platform 35, NDK 24.0.8215888 and CMake 3.22.1, then:

```sh
git submodule update --init --recursive
scripts/apply-app-patch.sh
cd app && bash gradlew assembleDebug
```

For the experimental Box86 component on a Linux build host, install CMake,
make, Python 3, git, and an `arm-linux-gnueabihf` GCC/binutils cross toolchain:

```sh
scripts/build-box86-armhf.sh artifacts/box86-armhf
```

To attempt the separate x86 Wine build on an Ubuntu 24.04 x86_64 host, install
multilib GCC/G++, the i686 MinGW compiler, make, bison, flex, pkg-config,
gettext, and the **i386** development packages listed in the `wine-x86` job of
`.github/workflows/experimental-builds.yml`, then run:

```sh
scripts/build-wine-x86.sh artifacts/wine-x86.tar.gz
```

The script pins Winlator's Wine 10.10 source to commit
`2b9afc38d9531d384f038bbaaf3f637e515fb297`. It checks the Wine and server ELF
headers, the x86 Unix ntdll and an i386 PE DLL, and runs `wine --version` on
the build host. The version command is **not** a Wine application or browser
test. The resulting x86 glibc dependencies must be matched to a suitable x86
runtime in a 32-bit ARM rootfs before Box86 can use it; a build-host archive is
not a drop-in replacement for Winlator's rootfs. The recipe has not been run
here because the required i386 build environment is missing.

This creates a Linux ELF binary, not a standalone Android library. Before use,
verify its interpreter, dependencies and symbol versions against the selected
ARMv7 rootfs, then run it on the target device. The build script checks ELF
architecture and the hard-float flag, not runtime compatibility. No third-party
binary or generated build output is committed here.

### Cross-build observation (not a phone test)

A local build with GCC 5.4.0 and CMake 3.31.10 produced an ELF32 ARM EABI5
hard-float executable. `readelf` reported `/lib/ld-linux-armhf.so.3`, NEON and
VFPv4 attributes, and GLIBC symbols up to 2.17. It dynamically needs libc,
libm, libdl, librt, libpthread, libresolv and libgcc_s. Those are Linux
libraries, not Android's Bionic libraries. The compiler/sysroot used defaults
to Cortex-A7, so this specific build must not be assumed to run on every ARMv7
CPU. No Wine, Android app, renderer, GLES or on-device tests were run. A new
build with a different toolchain can have different requirements; inspect it
again rather than assuming these observations apply.

## PowerVR starting point for the current ARM64 build

For a compatible device, begin with a low virtual desktop resolution such as
800×600 or 960×540 if available, and try WineD3D with the available OpenGL
backends (e.g. VirGL); compare against other available paths per game. DXVK
requires a compatible Vulkan path and can perform differently by driver.
Keep a known-good container and change one setting at a time. These are test
starting points, not tested optimizations or guarantees. Never select Turnip
for PowerVR as though it were a PowerVR driver.


## ARMv7 controls and gameplay presets (experimental)

Build `47506440300`, from commit `8c412ba`, includes the fragment-restoration
fix plus `patches/armv7-controls-presets.patch`. The APK was built, the converter
unit tests passed, and its packaged ARMv7 libraries and runtime assets were
checked. It has not been tested on an actual phone. It is debug-signed with a
public key; back up app data before installing.

The existing Input Controls screen supports creating, duplicating, editing and
exporting Winlator profiles. Its file importer now accepts native `.icp` and a
best-effort conversion of Pojav-style JSON versions 3–8, including ordinary
GLFW keyboard/mouse buttons and WASD sticks. Positions, sizes, styles and
joystick behavior are approximations; drawers and launcher-specific actions are
skipped, and unsupported expressions fall back to editable positions. MJ files
are only supported where they actually use this Pojav format. Imports are
bounded, validated and assigned unique names; the original file is not changed.

Container details offer Recommended, Performance, Compatibility, Stability and
Battery Saver presets with a confirmation showing the settings that will change.
They are starting points based on RAM and existing driver defaults, not
benchmarks or guarantees; software rendering may be extremely slow and Vulkan
may fail. Changing a wrapper resets its configuration, including its GPU
identity. The GPU identity list includes the NVIDIA **GT 550M** (PCI device
0x0dd6) as well as existing RTX entries. These settings only change reported
identity; they do not provide an NVIDIA GPU, extra VRAM, ray tracing or RTX.
Battery Saver lowers resolution; it does not impose an FPS limit or guarantee
battery savings. Save the container after applying a preset.

APK: https://github.com/kushaladhikari982648-lgtm/winlator-for-entry-level/releases/download/armv7-test-47506440300/Winlator-11.2-ARMv7-experimental-debug.apk
