<div align="center">

<img width="132" src="assets/icon.png" alt="TwinPixCleaner icon">

# TwinPixCleaner

**AI-powered duplicate finder and smart photo cleaner for macOS.** Finds duplicate, visually similar and clutter photos to free up disk space, without uploading anything.

[![Release](https://img.shields.io/github/v/release/AkshayKrGupta/TwinPixCleaner?style=flat&color=5b4fe0&labelColor=1f1b4d)](https://github.com/AkshayKrGupta/TwinPixCleaner/releases)
[![Downloads](https://img.shields.io/github/downloads/AkshayKrGupta/TwinPixCleaner/total?style=flat&color=5b4fe0&labelColor=1f1b4d)](https://github.com/AkshayKrGupta/TwinPixCleaner/releases)
[![macOS 13+](https://img.shields.io/badge/macOS-13+-5b4fe0?style=flat&labelColor=1f1b4d&logo=apple&logoColor=white)](#installation)
[![Swift 6](https://img.shields.io/badge/Swift-6-5b4fe0?style=flat&labelColor=1f1b4d&logo=swift&logoColor=white)](#under-the-hood)
[![Apache 2.0](https://img.shields.io/github/license/AkshayKrGupta/TwinPixCleaner?style=flat&color=5b4fe0&labelColor=1f1b4d)](LICENSE)

<a href="https://github.com/AkshayKrGupta/TwinPixCleaner/releases/latest"><img height="58" src="assets/download.png" alt="Download for macOS"></a>

[Scan modes](#scan-modes) | [Which copy is kept](#which-copy-is-kept) | [Installation](#installation) | [Using it](#using-it) | [Shortcuts](#keyboard-shortcuts) | [Privacy](#privacy-and-permissions)

<img width="860" src="assets/TwinPixCleaner-SS-HomePage.png" alt="Start page with the three scan modes and the Folder and Apple Photos tiles">

</div>

Unlike traditional duplicate cleaners, TwinPixCleaner also finds similar images when the file names differ, the resolution changed, the image was cropped or a screenshot was edited. Everyday clutter is sorted in one local pass.

## Scan modes

| Mode | Finds | How |
|---|---|---|
| Exact Match | Identical files, even with different names | SHA-256 |
| Visual Similar | Burst shots, resized, cropped or edited copies | Apple Vision feature prints and face quality |
| Smart Cleanup | Everyday clutter, sorted into groups | One local pass with Vision, text recognition and blur detection |

Smart Cleanup sorts photos into screenshots, receipts and documents, handwritten notes, ID photos (passports, licenses, college and national IDs), blurry shots and large files.

| Duplicate Analysis | Smart Cleanup |
|:---:|:---:|
| <img src="assets/TwinPixCleaner-SS-DuplicateAnalysis.png" alt="Two similar photos side by side with a Visual Match badge"> | <img src="assets/TwinPixCleaner-SS-SmartCleanup.png" alt="Photo tiles with a sidebar for each group"> |
| Copies side by side, the best one is suggested | A sidebar for each group and for photos with people |

Filter both views by date, file size or people (Has People, Solo, Group 2+, Headshots), and sort by size, copies, date or name.

<details>
<summary>The filter popover</summary>

<img width="860" src="assets/TwinPixCleaner-SS-filters.png" alt="Date and size filter popover">

</details>

## Which copy is kept

**Select All Duplicates** keeps the best photo of every set and marks the rest. These points are compared from top to bottom:

| | Compared | Kept |
|:---:|---|---|
| 1 | Resolution | The most megapixels |
| 2 | Color depth | 10, 12 or 16 bit and HDR before 8 bit |
| 3 | Format | RAW (`.dng`, `.cr2`, `.nef` and others), then TIFF and PNG, then HEIC, then JPG and WebP |
| 4 | Camera data | Photos that still have their EXIF data (exposure, lens, GPS), which WhatsApp, Slack and social networks often remove |
| 5 | File size | The larger file, so less compression |
| 6 | Capture date | The earlier `DateTimeOriginal` from the camera. File system dates change when a file is copied or moved |
| 7 | Tie | Always the same choice, so repeated scans agree |

For visually similar sets, face quality counts too, so a sharp portrait is kept over a blink. Choosing the best copy helps most after merging libraries, folders, cloud backups or messenger downloads. Only the image header is read for this comparison, which takes less than a millisecond and does not load the picture into memory. You can always choose another photo with **Keep This**.

## Installation

### Option 1: Download

1. Download the DMG or zip from the [latest release](https://github.com/AkshayKrGupta/TwinPixCleaner/releases/latest)
2. Drag TwinPixCleaner to your Applications folder
3. **Right-click** the app, choose **Open** and confirm. You only need to do this once

> [!NOTE]
> The app is open source and not notarized by Apple, so macOS warns you the first time. If there is no Open button, open the app normally once, then go to **System Settings > Privacy & Security** and click **Open Anyway**.

### Option 2: Build from Source

```bash
git clone https://github.com/AkshayKrGupta/TwinPixCleaner.git
cd TwinPixCleaner
swift build -c release
./.build/release/TwinPixCleaner
```

To scan Apple Photos you need the bundled app, because macOS only asks for Photos permission there. Build it with `./scripts/build_app.sh` and open `TwinPixCleaner.app`.

## Using it

1. Choose a mode
2. Click **Folder** or drop a folder on the window, or click **Apple Photos**
3. Review the results, with Quick Look, filters and sorting
4. Click photos, or use **Keep This**, **Select Duplicates** (one set) or **Select All Duplicates**
5. Press **Delete**. The bar at the bottom shows how much space you get back

| Where the photo was | Where it goes |
|---|---|
| A folder | The Trash. <kbd>⌘</kbd> <kbd>Z</kbd> or **Undo** brings it back |
| Apple Photos | **Recently Deleted** in the Photos app |

Deleting an ID photo or more than 20 items at once asks for confirmation first.

<details>
<summary>More about the results</summary>

- **Skipped files:** a list shows what was not scanned and why, for example photos that are only in iCloud, videos and GIFs, or unreadable files. You can search it and copy it.
- **Toolbar:** number of sets and copies and the space you can free, next to Skipped, Filter, Sort, Appearance, Select All Duplicates and New Scan.
- **Visual Match badge:** marks sets that were found by similarity.
- **Selection bar:** appears at the bottom as soon as a photo is selected, with the exact size, **Clear** and **Delete**.
- **Smart Cleanup sidebar:** can be collapsed, and the people filters can be combined.
- **Right-click menu:** Quick Look, Select or Deselect, Keep This, Reveal in Finder, Move to Trash or Delete from Photos.
- **Sorting duplicates:** Largest First (default), Smallest First, Most Copies, Fewest Copies.
- **Sorting Smart Cleanup:** also Newest First, Oldest First and Name.
- **Smart Cleanup tiles:** size and date below each photo, an ID Card badge where it applies, Quick Look on hover.
- **Undo:** a set of duplicates is put back together when its files are restored.

</details>

## Keyboard shortcuts

| Shortcut | Action |
|---|---|
| <kbd>⌘</kbd> <kbd>N</kbd> | New scan |
| <kbd>Space</kbd> | Quick Look |
| <kbd>⌘</kbd> <kbd>A</kbd> | Select or deselect everything shown (Smart Cleanup) |
| <kbd>⌘</kbd> <kbd>F</kbd> | Search by file name (Smart Cleanup) |
| <kbd>Delete</kbd> | Delete the selected files |
| <kbd>Esc</kbd> | Clear the selection or cancel a scan |
| <kbd>⌘</kbd> <kbd>Z</kbd> | Undo the last local deletion |
| <kbd>⌘</kbd> <kbd>W</kbd> / <kbd>⌘</kbd> <kbd>Q</kbd> | Close the window / quit |

The interface is native, with frosted glass and your macOS accent color. The app also works with VoiceOver, Full Keyboard Access and Reduce Motion, in light and dark mode.

## Privacy and permissions

Everything is processed on your Mac. No servers, no tracking, no internet needed. The details are in the [privacy policy](PRIVACY.md).

| Permission | Needed for |
|---|---|
| Files and folders | Only the folders you choose |
| Photos library | Scanning and deleting in Apple Photos |
| Full Disk Access (optional) | System folders and external drives. Turn it on under **System Settings > Privacy & Security > Full Disk Access** |

Scan results are cached so the next scan is faster. The cache holds feature prints and metadata, never the recognized text. Old entries are removed at startup, and you can clear it from the menu. The code is open source, so you can check all of this yourself.

## Under the hood

```mermaid
flowchart LR
    A[Folder or<br>Apple Photos] --> B{Mode}
    B -- Exact Match --> C[Streaming SHA-256]
    B -- Visual Similar --> D[Vision feature prints<br>and vDSP distances]
    B -- Smart Cleanup --> E[Classifier, OCR,<br>blur and face checks]
    C --> F[Sets of duplicates]
    D --> G[Union-Find clusters,<br>screenshots kept apart]
    G --> F
    E --> H[Groups in the sidebar]
```

Built with Swift 6 and SwiftUI for Apple Silicon and Intel. On macOS 14 and later it uses the newer Vision revision for similar photos, macOS 13 uses the older one.

<details>
<summary>Technical details</summary>

| Part | Used |
|---|---|
| Exact Match | Streaming SHA-256 |
| Visual Similar | Vision feature prints, compared with Accelerate (`vDSP_distancesq`), and `VNDetectFaceCaptureQualityRequest` for faces |
| Clusters | Transitive Union-Find, with a separate pool for screenshots |
| Smart Cleanup | Vision classifier, OCR, blur score from the Laplacian variance (Accelerate), face and headshot counting |
| Choosing a copy | ImageIO header only (`kCGImageSourceShouldCache: false`) |
| Cache | Feature prints and Smart Cleanup metadata on disk, readable only by you (`0o600`), old entries expire |
| Apple Photos | PhotoKit |
| Deleting | FileManager with UndoManager |

</details>

### Performance

- Scans 1,000+ images in seconds and handles large libraries of 50,000+ files
- Uses the Neural Engine and GPU of Apple Silicon
- Limits how many thumbnails are decoded at once, to keep memory use low

## Contributing

Bug reports, ideas and changes are welcome. [CONTRIBUTING.md](CONTRIBUTING.md) explains the branches and commit messages, and the [Code of Conduct](CODE_OF_CONDUCT.md) applies. Questions go to the [issues](https://github.com/AkshayKrGupta/TwinPixCleaner/issues) or [LinkedIn](https://www.linkedin.com/in/akshay-kr-gupta/). If you find TwinPixCleaner useful, star it, share it with friends or leave feedback.

<div align="center"><sub>

[Apache License 2.0](LICENSE) | Made by [Akshay K Gupta](https://akshaykgupta.me)

If you use it commercially, please consider contributing back and respect the name and branding of TwinPixCleaner.

</sub></div>
