<p align="center">
  <img src="assets/icon.png" width="128" alt="Undertone app icon">
</p>

<h1 align="center">Undertone</h1>

<p align="center">
  Make gradients with film grain on your Mac and export them as PNG or JPEG at any canvas size.
  <br>
  Requires macOS 26 or later.
</p>

<p align="center">
  <img src="assets/screenshot.png" alt="Undertone showing the Soft Flamingo gradient with the library, canvas and inspector" width="860">
</p>

## Features

- **Six styles.** Organic, Mesh, Linear, Tonal, Glow and Aurora. The inspector shows each style as a thumbnail of your current colors.
- **Organic flow modes.** Still, Pull, Wave and Classic, with sliders for Pull, Softness and Swirl.
- **Mesh grid.** A 3 × 3 or 4 × 4 grid of points, each with its own color. Drag points to bend the seams.
- **OKLab blending.** Organic, Mesh and Linear mix colors in OKLab.
- **Film grain.** Grain amount and grain size sliders. Output is dithered to avoid banding.
- **Direct handles.** Drag color points, grid points, the Glow center and the Linear angle on the canvas.
- **Color tray.** Click a color to edit it, drag to reorder, pull it off the tray to remove it.
- **Color collections.** Named collections of colors. Coldwell Banker is added on first launch as an ordinary collection you can edit or delete. Export and import your own.
- **Gradient library.** A saved gradient keeps its colors, points, sliders, seed and canvas size. Editing one opens an unsaved copy that autosaves; ⌘S saves it as a new gradient, ⌥⌘S writes it back over the original. Drag saved gradients to reorder them. Duplicate, rename, delete and undo.
- **Names.** Gradients are named from their colors until you rename them. The dice button in Gradient › Rename… suggests another name from the colors.
- **Canvas sizes.** Presets for Instagram (2160 × 2880), Square (2048 × 2048) and Story (1440 × 2560), plus a custom size.
- **Export.** Save an image with ⌘E, copy it with ⇧⌘C, or drag the canvas into Finder or another app. Files are named like `Harbor Hush 2160x2880.png`.
- **Recipes.** Export a gradient as a `.undertone` file (JSON) and import it on another Mac. Double-clicking a `.undertone` file in Finder, or dropping it on the Dock icon, adds it to the library and opens it. Import Recipe also reads `.undertone.json` and `.json` recipes written by earlier versions.
- **GPU rendering.** Metal renders the canvas and exports. At launch Undertone compares GPU output with the CPU renderer and falls back to the CPU if any pixel differs by more than 2/255.

## Install

No prebuilt release is published yet. Build from source with Xcode command-line tools. Undertone builds against [DMKit](https://github.com/dmccullum/DMKit), the package its About window, Help menu, status capsule and inspector controls come from; Swift Package Manager fetches it from GitHub.

```sh
git clone https://github.com/dmccullum/Undertone.git
cd Undertone
zsh scripts/build-app.sh
open build/Undertone.app
```

You can also double-click `Build Undertone.command` in Finder. It builds the app, quits a running copy and opens the new build.

The app is ad-hoc signed and not notarized. It runs on the Mac that built it.

## Develop

```sh
swift run -c release   # run from the command line
swift test             # renderer, export, library and naming tests
```

Use the release configuration for `swift run`: the CPU renderer is much slower in debug builds. You can also open `Package.swift` in Xcode. The one package dependency is DMKit.

`UndertoneKit` is the renderer as a library product: it decodes `.undertone` recipes (and the earlier `.undertone.json`) and renders them to a `CGImage`, using Foundation, CoreGraphics and Metal only. Other apps add it with `.package(url: "https://github.com/dmccullum/Undertone.git", from: "0.1.0")`.

## Keyboard shortcuts

| Shortcut | Action |
| --- | --- |
| ⌘N | New gradient |
| ⌘S | Save as new gradient |
| ⌥⌘S | Update the gradient an unsaved copy came from |
| ⌘R | Randomize |
| ⌘Z | Undo |
| ⌘E | Export image |
| ⇧⌘C | Copy image |
| ⌃⌘S | Hide or show the sidebar |
| ⌥⌘I | Hide or show the inspector |
| ⌘0 | Reopen the window |

## Documentation

- [User guide](docs/USAGE.md): library, canvas, styles and file locations
- [Icon](docs/ICON.md): the app icon's layers and how to edit them
- [Claude skill](skills/README.md): render Organic backgrounds with grain from Node or a browser
- [Design plan](PLAN.md) and [verification notes](VERIFICATION.md)

## Releasing

Mac releases are Developer ID–signed, notarized DMGs that update through Sparkle 2 from `https://apps.danielm.cc/undertone/appcast.xml`.

The releasing Mac needs:

- the Developer ID Application certificate for team 6RTKH54L72 (`release.sh` signs with it; set `SIGN_IDENTITY` to use another)
- a `notarytool` keychain profile named `notary`
- the Sparkle EdDSA private key in the login keychain, matching the app's `SUPublicEDKey`
- `wrangler` signed in to the Cloudflare account that owns the `danielm-apps` R2 bucket
- DMKit checked out next to this repo

To release:

1. Raise the version: `CFBundleShortVersionString` in the Info.plist that `scripts/build-app.sh` writes, as X.Y.Z.
2. Add a `## X.Y.Z` section to the top of [RELEASE_NOTES.md](RELEASE_NOTES.md). It becomes the notes in the update window.
3. Commit, then run `scripts/release.sh` from a clean working tree.

`release.sh` raises the build number by 1 and commits it, then builds `Undertone.app` with `scripts/build-app.sh` and signs it with Developer ID and the hardened runtime into `dist/`. It hands the app to `../DMKit/tools/release-app.sh`, which notarizes and staples `dist/Undertone-X.Y.Z.dmg`, signs it for Sparkle, adds an appcast item with the release notes, and uploads the DMG (also as `undertone/latest.dmg`) and the appcast. Last, `release.sh` tags the build commit `vX.Y.Z`. It never pushes. `PUBLISH=0 scripts/release.sh` builds and notarizes without uploading.

## License

[GPL-3.0](LICENSE)
