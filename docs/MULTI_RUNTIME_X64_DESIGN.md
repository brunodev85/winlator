# Multi-Runtime x86_64 Design

Status: design/audit baseline; implementation not yet complete.

## Goals

- Keep the upstream Winlator application as the only application base.
- Support multiple x86_64 Windows compatibility runtimes selectable per container.
- Keep large runtime payloads out of the APK; install verified archives on demand.
- Preserve existing containers and the current built-in Wine behavior.
- Use Box64 as the x86_64 execution path. Do not make ARM64EC the primary path.
- Keep graphics and audio components independently selectable where the existing app supports them.

## Repository audit (2026-12-06)

The repository is an upstream-based Winlator tree with three Git submodules:
- `app` -> `brunodev85/winlator-app`
- `gladio` -> `brunodev85/gladio`
- `vortek` -> `brunodev85/vortek`

The app submodule is pinned to commit `a030f552f452158a2db64fdb32b490fa19c0b48d`.
The current application already has:
- `WineInfo` for identifying installed Wine builds.
- `WineInstaller` for importing a Wine archive and generating a Wine prefix template.
- `Container.wineVersion` persisted in each container's `.container` JSON.
- `ContainerManager` logic to extract the matching prefix template.
- Settings and container-detail UI that enumerate installed Wine versions.
- Installable component archives for Box64, DXVK, VKD3D, WineD3D, and graphics drivers.

The root repository currently tracks Box64/DXVK/VKD3D/driver payloads under `installable_components`. Wine Gecko and Mono add-ons are stored separately. These are not complete Wine or Proton runtime distributions.

## Key design decision

Do not treat Proton as a Wine archive with a different label. Proton needs a runtime adapter and a verified package layout. A runtime descriptor should declare:
- stable runtime ID and display name;
- runtime family (`wine`, `proton`, or `ge-proton`);
- version and x86_64 guest architecture;
- archive format and download metadata;
- expected executable/layout and required libraries;
- prefix initialization strategy;
- compatibility flags and package checksum.

## Proposed compatibility model

Introduce a runtime abstraction without removing `WineInfo` immediately:

- `RuntimeDescriptor`: immutable metadata for one runtime.
- `RuntimeManager`: enumerate installed runtimes and resolve IDs.
- `RuntimePackageInstaller`: download/import, checksum-verify, safely extract, validate, and atomically activate an archive.
- `RuntimeAdapter`: family-specific executable paths, environment, prefix setup, and launch preparation.
- `WineRuntimeAdapter`: wraps the existing Wine prefix generation flow first.
- `ProtonRuntimeAdapter`: added only after an actual Android-compatible Proton package has passed layout and launch validation.

Container persistence should add a new optional `runtimeId` field while continuing to read existing `wineVersion` values. Existing containers must continue to resolve to the built-in Wine runtime if `runtimeId` is absent. Do not migrate or rewrite user containers until runtime resolution and rollback tests pass.

## Package safety and integrity

- Never execute files directly from an unverified archive.
- Reject path traversal, absolute paths, symlinks escaping the extraction root, and unexpected file types.
- Verify SHA-256 before extraction.
- Extract into a temporary directory, validate required files and ELF architecture, then atomically rename into the installed-runtimes directory.
- Keep the previous runtime installed until the new runtime has passed validation.
- Store install state separately from runtime metadata; an interrupted install must not appear as installed.
- Do not bundle large runtime payloads in the APK.

## Implementation stages

1. Add descriptor/model and unit tests; no behavior change.
2. Add runtime catalog and local installed-runtime discovery.
3. Adapt the current Wine installer behind the runtime abstraction.
4. Add per-container runtime selection and backward-compatible persistence.
5. Add a Proton adapter only after selecting and validating a real Android-compatible x86_64 package.
6. Add package import/download, SHA-256 verification, safe extraction, rollback, and install logs.
7. Run build, unit, container-creation, existing-container migration, and launch smoke tests.

## Acceptance criteria

- Existing containers load without modification.
- Built-in Wine remains selectable and is the fallback.
- A runtime cannot be selected unless its package validation succeeds.
- A failed or interrupted install leaves no partially installed runtime.
- Each container retains its own runtime selection.
- The APK does not include Wine/Proton runtime payload archives.
- The app builds successfully and tests cover malformed manifests, invalid checksums, unsafe archive paths, missing executables, and unknown runtime IDs.

## Current limitations

This repository audit does not yet prove that any Proton build is compatible with this Android/Box64 environment. Proton support remains gated on an actual package, license review, architecture/layout validation, and launch tests. Performance improvements are not assumed; they must be measured on target devices.
