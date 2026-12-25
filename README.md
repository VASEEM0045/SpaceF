# SpaceF

Native SwiftUI unsandboxed file manager and storage analyzer for **iOS 17.0+** (ARM64) designed for **TrollStore 2** sideloading.

- **Bundle Identifier:** `com.vntm.spaceF`
- **Target:** iOS 17.0+, ARM64, zero third-party frameworks
- **Distribution:** Unsigned `.ipa` fake-signed with `ldid-procursus` via GitHub Actions

## Phase 1 & Phase 2 Features

### Navigation & Design
- **Floating Pill-Shaped Taskbar:** Glassmorphic `Capsule()` with haptic feedback and `matchedGeometryEffect` indicator (`Dashboard`, `Analyzer`, `Browse`, `Cleaner`, `Settings`). Uses nested `.safeAreaInset(edge: .bottom)` so the Analyzer's sticky `Total / Used / Avail` bar sits cleanly above the pill bar without overlap.
- **5 Built-In Live Themes (`ThemeManager`):** Persisted across launches (`Frosted Glass` default, `Classic ES Blue`, `Midnight OLED`, `Minimalist Paper`, `Cyber Neon`).

### Storage Engine & Smart Internals
- **Async POSIX Storage Analyzer (`StorageScanner`):** Bounded `TaskGroup` (max 6 workers) with iterative `opendir` / `readdir` / `lstat` traversal, symlink loop protection, hard-link deduplication, and cancellation.
- **Background Category Indexer (`DashboardIndexService`):** Powers the Bento Dashboard category cards and Cleaner tab (large files, caches/temp, empty directories, 0-byte files).
- **App Name Resolver (`AppMetadataResolver`):** Reads `.com.apple.mobile_container_manager.metadata.plist` and `/var/containers/Bundle/Application/*/Info.plist` so container UUIDs show real app names and bundle IDs.
- **Smart Dynamic Icon Engine (`SmartIconProvider`) & Thumbnail Cache (`ThumbnailCache`):** Context-badged folders, color-coded file extension pills (archives, media, code/config, documents, `.nsp`/`.xci`/`.iso`/`.dylib` game ROMs & binaries), plus async `ImageIO` & `AVAssetImageGenerator` thumbnails.

### Power-User Screens
- **Bento Dashboard:** Animated hero storage ring, one-tap **Analyze Now** CTA, 7 clickable category cards (`Videos`, `Photos`, `Audio`, `Archives`, `Apps`, `Documents`, `Other`), and unsandboxed quick shortcuts (`/var/mobile`, `/var/mobile/Downloads`, `/var/mobile/Media/DCIM`, `/var/mobile/Containers/Data/Application`, `/var/containers/Bundle/Application`).
- **ES-Style Analyzer:** Header, interactive breadcrumbs, `Size | File/Storage % | File/Folder` columns, proportional fill bars, left accent strip, multi-select radio controls, sticky bottom storage/action bar, and critical system path deletion guards.
- **Browse:** Fast standard file manager with real-time search, extension/size filter chips (`.ipa`, `.zip`, `.mp4`, `Images`, `>500MB`), thumbnails, and app name resolution.
- **Cleaner:** Configurable Large Files Finder (`>50MB` to `>1GB`), safe-to-clear app caches/temp folders, empty directories, and 0-byte files.
- **Quick File Preview:** Built-in Text / Plist (XML & Binary) / JSON viewer with Raw/Pretty toggle + native `QLPreviewController` (`QuickLook`).

## Build & Sideload via GitHub Actions

1. Push this repository to GitHub with `main` as the default branch.
2. Run **Actions → Build SpaceF Unsigned IPA (TrollStore 2)** (runs on `macos-15`).
3. Download `SpaceF-TrollStore-IPA`, extract `SpaceF-TrollStore.ipa`, and install with **TrollStore 2**.
