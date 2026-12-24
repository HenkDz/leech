# Vendored from Blood

`abi` and `ui` are packages of [Blood](https://github.com/anomalyco/blood), under the MIT License. [LICENSE](LICENSE) and [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) come from the root of that repository. The folders keep the layout they have there.

- Source: `pkg/abi` and `pkg/ui` at `0d07ddcf89721ce27cff19f8a346029fc0f28937`, the Blood 0.0.22 release commit.
- Left out: the packages below `pkg/ui` that Leech does not use (`android`, `app`, `desktop`, `examples`, `inbox`, `terminal`, `web`) and Blood's own tests (`*_tests.blood`).
- The commit that adds the folders holds every file unmodified. Every later change is listed below.

To move to a newer Blood, replace the folders with that revision's, then apply the later commits that touch `pkg/ui`.

## Changes

- `package.blood` files: the batches for the tests that were left out are gone, and so is `ui`'s test dependency on `verify`.
- `ui/win` (`d3d12_win.c`, `shell_win.c`, `ui_win.h`): Direct3D 12 draws custom materials, as Metal does upstream. `blood_win_register_material` compiles an HLSL pixel shader for a slot with the system's `d3dcompiler_47.dll`. It returns false when a shader does not compile, and the slot then draws as a plain quad. Building this file needs Clang 19 or later for `#embed`.
- `ui/package.blood`: lets the package call `blood_win_*` symbols.
- `ui/win` (`shell_win.c`, `uia_win.c`): `shcore.dll` and `uiautomationcore.dll` load only from System32, not from the folder that holds the app.
- `ui/win`, `ui/linux`, `ui/mac` (`shell_win.c`, `x11_linux.c`, `wayland_linux.c`, `shell_mac.m`) and `ui_host_abi.h`: right button presses and releases reach `View.on_input`. The library already routed them, but the shells dropped them. On Windows and Linux the Menu key arrives as Shift+F10.
- `ui/win/shell_win.c`: the `cube` symbol has a Windows icon.
