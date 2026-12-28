# Tavern — Native macOS Launcher for `vodka-macos`

**Tavern** is a lightweight (~5 MB), native macOS SwiftUI launcher and all-in-one manager built specifically for [`mathiash98/vodka-macos`](https://github.com/mathiash98/vodka-macos) on Apple Silicon Macs (macOS 14+).

Designed to make setting up, optimizing, updating, modding, and launching the title effortless for everyday macOS users — with **zero Electron/WebView overhead** and **auto-close on launch** so 100% of your Mac's RAM and CPU stays free while playing.

---

## Key Features

- **Native macOS SwiftUI App (~5 MB):** Fast startup, crisp SF Pro / SF Mono typography, pure dark UI, and auto-close on launch (0% CPU / 0 MB RAM consumed during gameplay).
- **Mac Hardware Optimizer (M1–M5 × Unified Memory):** Automatically detects your exact Apple Silicon chip, GPU, ray-tracing tier, and RAM (16 GB–128+ GB) and recommends a tailored preset:
  - **M1 / M2 (No Hardware RT — Software BVH):** Defaults to `MetalFX 2×`, Metal 4 off, conservative scaling, and lighter shadow/RT load so software BVH stays playable.
  - **M3 (1st-Gen Hardware RT):** Defaults to `MetalFX 2×` with memory-safe presets for 16–18 GB Macs and balanced Series X tuning on M3 Max / Ultra.
  - **M4 (2nd-Gen Hardware RT):** Defaults to `MetalFX 2×` with FSR 4 Full+RG, Metal 4, and Anti-Lag across M4 Base / Pro / Max / Ultra.
  - **M5 (Family 10 Neural Accelerators + 3rd-Gen RT):** **AMD Redstone 3× + Silhouette Hair Guard** (`120 Hz` pacing) is standard across all M5 presets.
  - Includes an interactive **Custom Chip Preview** simulator to inspect any M1–M5 configuration.
- **Shader Prewarming & Cache Status:** Automatically detects whether your D3DMetal shader & pipeline cache is **Warm** or **Cold**. Clicking **Prewarm Shaders** runs `--prewarm` with your active profile, displays live progress, and **automatically closes the prewarm process when finished** so you can immediately click **PLAY**.
- **Saveable Profiles & Standalone `.app` Shortcut Exporter:** Save unlimited named launch profiles and export any profile as a standalone double-clickable macOS `.app` shortcut — including a **custom `.app` icon picker** (PNG, JPG, WebP, HEIC, or `.icns` automatically converted into a retina macOS app icon).
- **Cleanly Categorized Settings + Experimental Inspector:**
  - **Graphics & Frame Gen:** Console preset (`Series S` / `Series X` / `PS5 Pro`), resolution, render scale, base FPS cap, VSync, borderless, Metal 4, FSR 4, MetalFX 2× / Redstone 2× / Redstone 3× + Hair Guard, and HDR nits/paper-white.
  - **Controls, Glyphs & Optional Screenshot Hotkey:** Switch between **Both (Controller + Keyboard & Mouse)**, **Keyboard & Mouse Only**, or **Controller Only**; pick on-screen button glyphs (**Auto**, **PlayStation**, **Xbox**, or **PC Keys Only**, synced to both `LARP_PROMPTS` and `bindings.ini`); optionally enable a zero-overhead background screenshot hotkey for **any controller** (PlayStation, Xbox, Switch Pro, Generic) and **any button** (manual picker or live **Detect Button**), unified with `LARP_PHOTO_DIR`.
  - **Perf & Visual Fixes:** Plain-English switches for Anti-Lag, Fresh Input, Apple Silicon opt-in shader/RT optimizations, and verified visual bug fixes.
  - **Advanced / Experimental:** Live **Presently Enabled Flags** summary strip plus a searchable catalog of all supported environment overrides with risk badges (`SAFE` / `EXPERIMENTAL` / `CAUTION`).
- **VISE Mod Manager:** Auto-detects VISE in your staged `bin` directory. If missing (or outdated), downloads and installs the latest release from [`letilav0/VISE`](https://github.com/letilav0/VISE) in one click. Drag-and-drop or pick `.zip`, `.asi`, `.luau`, or folders, and toggle plugins, scripts, and native mods cleanly on/off without deleting files.
- **Save File Manager:** Auto-locates your active `LARP_DATA_DIR` saves folder, reveals it in Finder, creates timestamped `.zip` backups in one click, and safely restores backups (automatically snapshotting current saves before restoring).
- **GitHub Sync & Build:** Check incoming commits on `mathiash98/vodka-macos` (`main`), safely stash & sync local checkouts, clone a fresh checkout, and run `./start-macos.sh --setup-crossarch` with live streaming output.
- **Session Log Viewer:** Browse launcher and runtime logs with quick filters (**Errors / Warnings**, **FPS / Perf**, **Anti-Lag**, **Frame Gen**), live search, copy, and Finder reveal.

---

## Installation

### Option 1: Download Prebuilt App (Easiest)
1. Download the latest `Tavern-v1.0.0-macOS-arm64.zip` from the [**Releases**](https://github.com/tyomechka/tavern/releases) page.
2. Unzip and drag **`Tavern.app`** into `/Applications` (or your Desktop).
3. If macOS shows an unsigned app warning on first launch, right-click **`Tavern.app` → Open** (or run `xattr -cr /Applications/Tavern.app`).

### Option 2: Build From Source
Requires macOS 14+ on Apple Silicon and Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/tyomechka/tavern.git
cd tavern
./scripts/build-app.sh
open build/Tavern.app
```

---

## Step-by-Step User Guide

### 1. First-Time Setup (`Setup & Sync` tab)
1. **vodka-macos Folder:** Click **Browse...** to select an existing `vodka-macos` checkout, or click **Clone Fresh** to clone `mathiash98/vodka-macos` automatically.
2. **Game Files Folder:** Click **Browse...** and select the folder containing your game files (`game_scarlett_master.exe` and `.rpf` archives).
3. **Build the Host Binary:** If the status badge says **Not Built Yet**, click **Setup / Build CrossArch** and wait for the build to complete in the live console.

### 2. Pick Optimal Settings (`Mac Optimizer` tab)
1. Open **Mac Optimizer** — Tavern automatically detects your Apple Silicon chip, RT hardware tier, and Unified Memory.
2. Review the suggested preset, resolution, and frame generation mode, then click **Apply to Active Profile** (or **Save as New Profile**).

### 3. Prewarm Shaders (Recommended Once)
1. On the **Play** page, check the **Shaders Warm / Cold** indicator.
2. If shaders are cold (or after toggling shader-keyed flags), click **Prewarm Shaders → Start Prewarm**.
3. Let the prewarm process translate shaders and preload Metal pipelines — it will **automatically close itself** when finished.

### 4. Launch & Play
- Click the yellow **PLAY** button on the **Play** page.
- By default (**Auto-Close Tavern on Game Launch**), Tavern exits immediately after launching so zero background memory or CPU is used while playing.
- Want a 1-click Desktop icon for a specific profile? Click **Create .app**, optionally upload your own app icon image, and export a standalone shortcut.

### 5. Installing Mods with VISE (`Mods (VISE)` tab)
- Click **Install Latest VISE** (or simply drag-and-drop a `.zip`, `.asi`, or `.luau` mod — Tavern installs the latest VISE automatically if missing).
- Toggle individual plugins, scripts, or native mods on/off cleanly without deleting them.

### 6. Backing Up Saves (`Save Backups` tab)
- View your active save folder, click **Open in Finder**, or click **Create Backup** to archive a timestamped `.zip` snapshot.
- Clicking **Restore** automatically creates a safety backup of your current saves before restoring.

---

## Troubleshooting

- **Controller Home/PS button opens macOS Games or Launchpad:** In macOS **System Settings → Game Controllers**, select your controller and disable the option that opens Launchpad/Games when pressing the Home button.
- **CleanShot X integration:** If CleanShot X is running, the optional controller screenshot hotkey triggers `cleanshot://capture-fullscreen` without stealing window focus; otherwise it falls back seamlessly to macOS `screencapture` inside your chosen screenshot folder (which is also bound to `LARP_PHOTO_DIR`).
- **Keeping `vodka-macos` up to date:** Open **Setup & Sync → Check for Updates → Sync to Main → Setup / Build CrossArch**.

---

## License & Credits

Licensed under **GPL-3.0-or-later** (matching the `vodka-macos` ecosystem).
- Built for [`mathiash98/vodka-macos`](https://github.com/mathiash98/vodka-macos).
- VISE integration downloads official releases from [`letilav0/VISE`](https://github.com/letilav0/VISE).
