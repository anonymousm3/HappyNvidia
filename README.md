# HappyNvidia

HappyNvidia is a Windows x64 NVIDIA RTX build with a custom keyboard and mouse layout. The default launcher uses Series S, direct mouse look, a 1280x720 output, DLSS Performance, and FSR frame generation at 2x. You supply your own compatible game folder.

## Play the Windows release

1. Install the [Microsoft Visual C++ x64 Redistributable](https://learn.microsoft.com/en-us/cpp/windows/latest-supported-vc-redist) if it is missing.
2. Extract `HappyNvidia-Windows-NVIDIA.zip` to a writable folder. Run `Setup.cmd` and select the folder containing `game_scarlett_master.exe` for game build 1.0.2.1. Setup downloads the pinned Direct3D, SDL, DLSS, and FSR files from their vendors and checks their SHA-256 hashes.
3. Run `Play-Series-S.cmd`. The first run builds a pipeline cache for your GPU and driver. Fresh installs start with their own settings, saves, and cache.

`Play-Series-S.cmd -Check` verifies the setup without starting the game. Use the F10 menu to adjust graphics for your GPU. Logs go into `logs`.

## Controls

`M` opens the mouse-enabled world map. Left-click sets a waypoint, left or middle drag pans, and the wheel zooms. `Tab` or Mouse4 opens the loadout wheel, Mouse5 is Focus during gameplay, and `[` and `]` change look sensitivity. Held `W` becomes throttle as the driving controls take over. The full preset is `windows/controls.ini` in the source and `controls.ini` in the Windows package.

## Build from source

Install the Visual Studio C++ build tools, the Windows SDK, Rust for `x86_64-pc-windows-msvc`, and a DirectX Shader Compiler with HLSL 2021 support. The shipped build used DXC `v1.8.2505.1`. Set `DXC` to the full path to `dxc.exe` if the correct version is outside the Windows SDK. Run `Build-Windows.ps1`. It builds the executable and replacement shaders and stages them in `windows`. Run `Setup.cmd` and `Play-Series-S.cmd` from that folder.

## Source and license

Based on CNF-Larp v1.1.8 by gamingwithhomie and contributors, commit `33974a0ba4cc8adea01966f8301bd421e673e2d6`. Modified December 7, 2026 for the combined keyboard and mouse layout, vehicle bindings, windowed mouse capture, and the Windows setup and preset.

- VIctory by Marvisak and contributors is licensed under GPL-3.0-or-later.
- Darner and contributors are credited for DualSense HID, button prompts, NVIDIA profile tools, HDR10, exposure, AMD fixes, and controller hold support. Darner is licensed under GPL-3.0-or-later.
- XCL by ivall and contributors is credited as behavioral reference. XCL is licensed under GPL-2.0-only.

The project is licensed under GPL-3.0-or-later. See `LICENSE` and the third-party notices in the source tree. The Windows ZIP uses the source in the matching `HappyNvidia-Source.zip`. The runtime libraries fetched during setup retain their vendors' licenses.
