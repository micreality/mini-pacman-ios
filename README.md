# Mini Pac-Man (iOS)

A super basic, dependency-free SwiftUI Pac-Man test app built via GitHub Actions on `macos-latest`.

## Features
- 15×17 symmetric maze with dots, power pellets, and horizontal wrap tunnel
- Animated Pac-Man with swipe gestures **and** on-screen D-pad controls
- 4 ghosts (Blinky, Pinky, Inky, Clyde) with chase/scatter AI, frightened mode, and eaten state
- Score, persistent high score, 3 lives, level progression, pause, and restart
- Zero external dependencies or asset files — all rendered via SwiftUI `Canvas`

## Building with GitHub Actions
Every push to `main` (or manual `workflow_dispatch`) runs `.github/workflows/build-ios.yml` on `macos-latest`:
1. Generates `MiniPacMan.xcodeproj` with **XcodeGen** from `project.yml`
2. Builds the app for `iphoneos` (Release, unsigned)
3. Packages `MiniPacMan-unsigned.ipa` and uploads it as the **`MiniPacMan-unsigned-ipa`** workflow artifact

You can download the `.ipa` from the **Actions** tab and sideload it with AltStore, SideStore, or Sideloadly, or open the generated project locally on macOS with:
```bash
brew install xcodegen
xcodegen generate
open MiniPacMan.xcodeproj
```
