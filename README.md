# Leech 🩸

A native disk explorer built with [Blood](https://github.com/anomalyco/blood). Leech uses Metal on macOS, Vulkan on Linux and Direct3D 12 on Windows.

## Install with Homebrew

On an Apple silicon Mac with macOS 15 or later, install Leech and scan your home folder.

```sh
brew install cyriltovena/tap/leech
leech "$HOME"
```

Pass a folder to limit the scan. Use `leech /` for **This Mac**. macOS can restrict access to some folders. Leech reports skipped folders. Press **⌘R** to rescan.

The [Homebrew formula](https://github.com/cyriltovena/homebrew-tap) installs a prebuilt command with an ad hoc signature. The binary has no Apple notarization.

## Linux with Nix

From this checkout, run the graphical explorer or print a scan summary:

```sh
nix run . -- "$HOME"
nix run . -- "$HOME" --time
```

The flake supplies Blood 0.0.22, Clang, wgpu-native and the desktop tools. The graphical view needs a Vulkan driver and a Wayland or X11 session. On x86-64 the Blood compiler requires x86-64-v3. Tested on x86-64 NixOS with Wayland.

Linux uses flat tiles. The liquid effects and 3D view need macOS or Windows. Scans count allocated blocks, skip mounted subdirectories and do not follow directory symlinks. Scan each mounted volume separately. Reflinks can count more than once. The desktop actions use xdg-open and GIO Trash.

For local development with Blood 0.0.22 already installed, run `nix develop`, then `blood test`.

## Windows preview

Use Windows 10 or 11 on x64 with AVX2. Extract the Windows zip from [Releases](https://github.com/cyriltovena/leech/releases). Open **Leech.exe** to scan your user profile. The preview is unsigned. If Windows reports a missing VCRUNTIME140.dll, install the [Microsoft Visual C++ x64 runtime](https://aka.ms/vc14/vc_redist.x64.exe). You can also drag a folder onto the executable or use PowerShell.

```powershell
.\Leech.exe "D:\Projects"
```

The Windows preview includes the live map with its liquid effects, the 3D view, search, filters, worktree inspection, **Show in File Explorer** and the [right-click menu](#right-click-a-card). It skips reparse points and offline placeholders. Sizes are the space files take on the disk, so sparse and compressed files count for what they use, and a file with several hard links counts once.

Leech compiles its shaders at startup. If the graphics driver refuses them, it shows a plain flat map without 3D and says so below the map.

Cleanup works as on macOS: check folders, review their paths and combined size, then confirm. Leech moves them to the Recycle Bin and shows a result for each folder. It never deletes permanently: when a folder is too large for the bin, or the drive has none, Leech leaves it in place and says so. It checks every path again right before the move and refuses links, drive roots, system folders and folders that changed since the scan.

## Explore your disk

Leech draws the disk as it scans. Larger tiles use more space. Red shows folders worth a closer look, such as build output, package caches and local model downloads. Switch to **3D** to follow a large file through its parent folders. Each layer has its own size scale.

![Leech showing the path from a sample workspace to node_modules](docs/leech.png)

## Right-click a card

Right-click any card, on the flat map or in 3D, for a menu about that exact item. The Menu key and **Shift+F10** open it for the selected card. On a Mac, Control-click works too.

![The menu of a node_modules folder](docs/menu.png)

The header shows the name, size, share of the parent folder, category, age and the number of files and folders inside. Each card lists only what it can do.

| Action | Key | |
| --- | --- | --- |
| Zoom in, Zoom to parent | Z, U | |
| Trace in 3D | V | Follows the file, or the largest file of a folder. |
| Show only this category | F | Again to show every category. |
| Find folders with this name | S | For cleanup folders that share their name with others. |
| Open | O | Not offered for programs, scripts and files without an extension. Show those in their folder instead. |
| Show in File Explorer, Finder or folder | E | |
| Open terminal here | T | macOS and Windows. |
| Open in editor | D | Only for editors that Leech finds. With several, pick one from a list instead of the key. |
| Copy | C, N, M | Full path, name or size summary. |
| Largest files inside | | Goes to the file on the map. |
| Properties | P | Windows. |
| Rescan in a new window | R | Windows. Scans just this folder and leaves the current map alone. |
| Add to cleanup selection | A | Again to take it out. |
| Move to Recycle Bin or Trash | Del | Opens the same review as **Cleanup**. Nothing moves until you confirm. |

Use the arrow keys, Enter and Escape, or press an action's key while the menu is open. Worktrees, single files and folders that Leech does not know as cleanup candidates have no cleanup actions, and the menu says why. The menu follows its card while a scan is running and closes when the card is gone.

## Find and review folders

- Search by path or category. Combine categories with size and age filters. **Matches only** resizes the map to show the results.
- Click a folder to inspect it. On macOS, use **Open** (⌘O) to browse its contents in Finder, **Reveal** to select it in its parent folder, or **Copy Path** (⌥⌘C) to copy its full path. With no item selected, the shortcuts use the current map folder.
- In **Cleanup**, check multiple folders across pages. In 3D, open **Review folders** first. Select **Review** to see the paths and combined size. Use **Back** to edit the selection.
- Click **This Mac** to clear the file trace and return to the root. Drag the 3D map to turn it.

**Check each path before you move it.** Leech uses file and folder names to identify cleanup candidates. A match can still contain files you need. The confirmation moves the selected folders to the Trash, or to the Recycle Bin on Windows. Each move can succeed or fail independently. Leech never empties either one. The size estimate can differ from the space you recover.

## Git worktrees

Worktrees and individual large files are for inspection only. Run Git checks only on repositories you trust. Local checks use cached remote information. The optional GitHub check uses an authenticated `gh` CLI to look up the commit and pull requests on GitHub. Leech does not fetch, push or remove worktrees.

## Build for Windows

Use Windows x64 with PowerShell 7, the Visual Studio C++ tools, Clang and LLD 19 or later, and [Blood 0.0.22](https://github.com/anomalyco/blood/releases/tag/v0.0.22). Put `blood`, `clang` and `lld-link` on `PATH`, then run this from the repository root.

```powershell
./tools/windows.ps1
```

The script writes **dist/Leech.exe**, then tests scans, a Direct3D frame and the window. It keeps its test folders in `../leech-win-test`. Pass `-Work` to choose another folder.

## Build for macOS

Use an Apple silicon Mac with macOS 15 or later, Xcode Command Line Tools 16.3 or later and [Blood](https://blood-lang.org). The project pins Blood 0.0.22 and carries its own copy of the UI library.

```sh
git clone https://github.com/cyriltovena/leech.git
cd leech
blood build leech.main --release -o leech
./leech "$HOME"
```

## Build a local macOS app

With the prerequisites above, run these commands from the repository root.

```sh
./scripts/package-macos.sh
mkdir -p "$HOME/Applications"
mv -i dist/Leech.app "$HOME/Applications/"
```

For upgrades, quit Leech and replace the previous app in Finder. Press **⌘Space** and type **Leech** to open it. Launching without a folder starts the This Mac scan. To scope a scan, use `open -n "$HOME/Applications/Leech.app" --args "$HOME/Documents"`.

Pass an existing arm64 release executable to the script to skip compilation, for example `./scripts/package-macos.sh ./leech`. The app is ad hoc signed for local use. Public distribution requires separate signing and notarization for normal Gatekeeper acceptance.

## Development

```sh
blood test
blood check
blood lint
```

Run `./leech "$HOME" --time` to print scan statistics without opening a window. The optional `--render` mode writes raw BGRA frames to standard output, and its `menu` tour shows the right-click menu. Use sample folders for recordings because paths and file names are visible.

Blood's UI library is in [`pkg`](pkg/README.md) with small patches for Direct3D 12 and right clicks.

[MIT license](LICENSE). The code in `pkg` is Blood's, under [its own MIT license](pkg/LICENSE) and [third-party notices](pkg/THIRD-PARTY-NOTICES.md).
