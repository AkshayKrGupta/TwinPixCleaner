# TwinPixCleaner

<p align="center">
  <img src="AppIcon.png" alt="TwinPixCleaner Logo" width="128" height="128">
</p>

<p align="center">
  <strong>AI-powered duplicate finder & smart photo cleaner for macOS.</strong><br>
  Find duplicate, visually similar, and clutter photos to free up disk space
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-13.0+-blue.svg" alt="macOS 13.0+">
  <img src="https://img.shields.io/badge/Swift-6.0-orange.svg" alt="Swift 6.0">
  <img src="https://img.shields.io/badge/version-3.0.0-green.svg" alt="Version 3.0.0">
  <img src="https://img.shields.io/badge/License-Apache%202.0-blue.svg" alt="License: Apache-2.0">
</p>

---

<p align="center">
  <img width="900" alt="TwinPixCleaner Home Page" src="assets/TwinPixCleaner-SS-HomePage.png" />
  <br>
  <em>Choose Exact Match, Visual Similar, or Smart Cleanup — then scan any folder or your Apple Photos library.</em>
</p>

 

Built with SwiftUI, Apple Vision, and Accelerate — 100% local and offline.

Find & clean up:
* Exact duplicate photos & visually similar burst shots
* Screenshots, receipts & documents, and handwritten notes
* ID cards (passports, driving licenses, college/national IDs)
* Blurry / low-quality shots and large space-hogging files
* Photos with people (Has People, Solo, Group 2+, Headshots)

## 🎯 Why TwinPixCleaner
Unlike traditional duplicate cleaners, TwinPixCleaner detects visually similar images even when filenames differ, resolutions change, images are cropped, or screenshots are edited — and organizes everyday clutter in a single local pass.

<p align="center">
  <img width="900" alt="TwinPixCleaner Duplicate Analysis" src="assets/TwinPixCleaner-SS-DuplicateAnalysis.png" />
  <br>
  <em>Streamlined Duplicate Analysis toolbar with Visual Match badges, face-quality selection, and side-by-side comparison.</em>
</p>

<p align="center">
  <img width="900" alt="TwinPixCleaner Smart Cleanup" src="assets/TwinPixCleaner-SS-SmartCleanup.png" />
  <br>
  <em>Smart Cleanup pairs a collapsible Apple Photos–style sidebar with clean photo tiles and combinable People filters.</em>
</p>

<p align="center">
  <img width="900" alt="TwinPixCleaner Date and Size Filters" src="assets/TwinPixCleaner-SS-filters.png" />
  <br>
  <em>Unified Date and Minimum Size filter popover available across both Duplicate Analysis and Smart Cleanup.</em>
</p>

## ✨ Features

- 🔍 **Three Scanning Modes** - Choose between **Exact Match** (SHA-256), **Visual Similar** (Vision Rev2 + face quality), or **Smart Cleanup**
- 🗂️ **Smart Cleanup Mode** - Single-pass local scan sorting photos into Screenshots, Receipts & Docs, Handwritten Notes, ID Photos (passports, licenses, college/national ID cards), Blurry Shots, and Large Files
- 👥 **People & Date/Size Filters** - Instant filters for Has People, Solo, Group (2+), Headshots, Age, and Minimum File Size across views
- 🧠 **Accelerate & Vision Rev2 Engine** - Uses Apple Vision Rev2 ML feature prints with Accelerate (`vDSP_distancesq`) vector math and transitive Union-Find clustering
- 😊 **Face-Quality Duplicate Selection** - Visually similar/burst duplicate sets factor in Vision face capture quality so sharp, well-posed portraits are preserved over blurry blinks
- 📸 **Apple Photos Integration** - Securely scan your entire macOS/iCloud Photos library via native PhotoKit
- 📋 **Transparent Skipped Files Inspector** - Interactive details sheet categorizing skipped assets (iCloud-only items, non-still videos/GIFs, unreadable files) with search and clipboard export
- ⚡ **Persistent Local Caches** - ML feature prints and `0o600` metadata-only Smart Cleanup results are cached to disk (zero raw OCR text stored), with automatic startup pruning and manual clear commands
- 🎯 **100% Accurate** - Finds exact duplicates safely, or visually identical variations
- 🛡️ **Smart Quality-Based Selection** - 1-click "Select All Duplicates" intelligently retains the highest-quality photo in each group and flags lower-quality copies for deletion, with manual "Keep This" override
- 🗑️ **Safe Deletion & Undo** - Local files move to Trash with instant Toast & ⌘Z Undo; Apple Photos items move to the native "Recently Deleted" album (plus confirmation prompts for ID Cards and `>20` item batches)
- ✅ **Multi-Select & Floating Action Bar** - Select multiple images for batch deletion from a sleek bottom Frost capsule
- 👁️ **Native Quick Look & Context Menus** - Press Spacebar for full-resolution previews or right-click for Quick Look, Reveal in Finder, and quick actions
- 📊 **Smart Sorting** - Sort by size, copy count, date, or filename
- 🧊 **Frost Glass UI** - Native macOS interface with Dark and Light Mode support, tinted to match your macOS accent color
- ⌨️ **Keyboard Shortcuts** - ⌘N for new scan, ⌘A select all, ⌘F search, Esc clear/cancel, Spacebar Quick Look, Delete to remove, and ⌘Z undo
- ♿ **Accessible** - Full VoiceOver support, Full Keyboard Access, and Reduce Motion honored throughout
- 🔒 **Privacy First** - All processing happens locally, no data leaves your Mac

## 📥 Installation

### Option 1: Download Release (Recommended)
1. Download the latest release from [Releases](https://github.com/AkshayKrGupta/TwinPixCleaner/releases)
2. Open the DMG file (or unzip `TwinPixCleaner.zip`)
3. Drag TwinPixCleaner to your Applications folder
4. Launch from Applications

### Option 2: Build from Source
```bash
# Clone the repository
git clone https://github.com/AkshayKrGupta/TwinPixCleaner.git
cd TwinPixCleaner

# Build release version
swift build -c release

# Run the app
./.build/release/TwinPixCleaner
```

### ⚠️ Troubleshooting: "Apple could not verify..." Error
Since this app is open-source and not notarized by Apple, macOS Gatekeeper may show a warning when you try to open it for the first time. To open it safely:

**Method 1 (Recommended):**
1. Open **Finder** and go to where the app is located (e.g., your Applications folder).
2. **Right-click** (or Control-click) on `TwinPixCleaner.app`.
3. Select **Open** from the context menu.
4. Click **Open** on the warning dialog.

**Method 2 (If Method 1 doesn't show an "Open" button):**
1. Try to open the app normally by double-clicking it.
2. Go to **System Settings > Privacy & Security**.
3. Scroll down to the **Security** section.
4. Look for a message saying *“TwinPixCleaner” was blocked from use* and click **Open Anyway**.

*(You only need to do this once. After that, you can open the app normally by double-clicking it.)*

## 🚀 Quick Start

1. **Launch TwinPixCleaner**
2. **Choose a mode**: **Exact Match**, **Visual Similar**, or **Smart Cleanup**
3. **Click a source tile**: **Folder** (or drag & drop a folder) or **Apple Photos**
4. **Review & filter** — use the Filter popover (Date / Size), Sort menu, or Smart Cleanup sidebar
5. **Select & delete** — click photos (or use **Keep This**, **Select Duplicates**, or **Select All**), then use the floating bottom bar or press **Delete**
6. **Done!** - Local files move to Trash (press **⌘Z** to undo anytime); Apple Photos items move to "Recently Deleted"

## 📖 User Guide

### Scanning Your Photos

**Method 1: Folder Tile**
- Click the **Folder** tile and choose any folder or drive on your Mac

**Method 2: Drag & Drop**
- Drag any folder directly onto the app window to start scanning in the active mode

**Method 3: Apple Photos Tile**
- Click the **Apple Photos** tile and grant Photos permission
- App securely analyzes your library locally without uploading anything

**Method 4: Keyboard Shortcut**
- Press **⌘N** to return to the dashboard for a new scan

### Understanding Results

**Duplicate & Similar Results:**
- **Slim Toolbar**: Shows set count, duplicate count, and reclaimable size alongside **Skipped**, **Filter** (Date / Size), **Sort**, **Appearance**, **Select All Duplicates**, and **New Scan**
- **Similar Set Badge**: Sets detected by Visual Similarity show a **Visual Match** pill and use Vision face capture quality when picking the best copy to keep
- **Floating Selection Bar**: Appears at the bottom when 1+ photos are selected, showing exact bytes to free, **Clear**, and **Delete**

**Smart Cleanup:**
- **Collapsible Sidebar**: Switch between **All Photos**, **Screenshots**, **Receipts & Docs**, **Handwritten Notes**, **ID Photos** (passports, driving licenses, college/national ID cards), **Blurry & Low Quality**, and **Large Files**, plus combinable **People** filters (**Has People**, **Solo**, **Group 2+**, **Headshots**)
- **Photo Tiles**: Clean square tiles with a 1-line `size · date` caption, contextual **ID Card** badges, and hover **Quick Look** preview
- **Safety Guardrail**: Deleting any **ID Photo** or more than **20 items** at once triggers a confirmation dialog

### Sorting Options

Use the sort menu in the toolbar to prioritize:
- **Largest First** (default) - Free up space quickly
- **Smallest First** - Start with small files
- **Most Copies / Fewest Copies** *(Duplicate Cleanup)*
- **Newest First / Oldest First / Name (A–Z)** *(Smart Cleanup)*

### Selecting Files

- **Single Click**: Select/deselect one file
- **Right-Click Context Menu**: Quick Look, Select/Deselect, Keep This *(duplicates)*, Reveal in Finder *(local files)*, Move to Trash / Delete from Photos
- **"Keep This" Button**: Instantly keeps the chosen photo and flags all other copies in that set for deletion
- **"Select Duplicates" (per set)**: Evaluates image quality (plus face capture quality for Visual Match sets), preserves the best copy, and selects the rest
- **"Select All Duplicates" / "Select All" (toolbar)**: Applies selection across the current (filtered) view
- **Delete Key**: Move selected items to Trash / Recently Deleted
- **Spacebar / Eye Icon**: Open native Quick Look preview
- **Esc**: Clear selection (or cancel an active scan)

### 🧠 How TwinPixCleaner Chooses Which Photo to Keep

When cleaning photo duplicates—especially after merging multiple libraries, folders, cloud backups, or messaging downloads—deciding which copy to keep can be difficult. TwinPixCleaner uses an intelligent, zero-overhead **Image Quality Evaluator** that automatically identifies the true original and marks lower-quality copies for deletion:

1. **Resolution & Pixel Dimensions (Megapixels)**:
   - High-resolution originals (e.g. 24MP, 12MP, or 4K) are prioritized over scaled-down, compressed, or resized copies.
2. **Color Bit Depth & Dynamic Range**:
   - 10-bit, 12-bit, or 16-bit wide-gamut and HDR photos (such as Apple ProRAW or camera RAW) are prioritized over 8-bit SDR versions.
3. **Format Quality Tier**:
   - Preserves uncompressed or higher-fidelity formats:
     $$\text{RAW (.dng, .cr2, .nef, etc.)} > \text{Lossless (.tiff, .png)} > \text{Modern High-Efficiency (.heic)} > \text{Standard Lossy (.jpg, .webp)}$$
4. **EXIF Camera Metadata Preservation**:
   - Photos with intact camera metadata (exposure, lens model, shutter speed, GPS coordinates) are preserved over copies stripped of metadata by messaging apps (WhatsApp, Slack) or social networks.
5. **File Size (Compression Ratio)**:
   - When resolution and format are identical, the file with the larger byte size is kept, preserving higher bitrates and lower compression artifacts.
6. **Capture Date via Camera EXIF**:
   - When files are identical in quality, TwinPixCleaner checks the true camera capture timestamp (`DateTimeOriginal` from EXIF/TIFF) rather than macOS filesystem creation dates (which get overwritten when files are copied, downloaded, or moved). The earlier capture date is preserved as the original photo.
7. **Deterministic Tie-Breaking**:
   - A deterministic tie-breaker ensures selection consistency across repeat scans.

> **Zero-Memory Header Parsing**: The evaluator reads only the image header bytes using Apple ImageIO (`kCGImageSourceShouldCache: false`), executing in sub-milliseconds without decoding bitmap pixels into memory.

### Safe Deletion & Undo

- All deleted files go to **macOS Trash** (or "Recently Deleted" in Apple Photos)
- **Undo Mistakes**: For local files, press **⌘Z** or click **"Undo"** on the toast to restore files deleted in your session
- Apple Photos items can be recovered from the native **"Recently Deleted"** album in the Photos app
- Full duplicate sets are cleanly reconstructed upon restoration

## 🔒 Privacy & Permissions

### Required Permissions

**File Access**
- TwinPixCleaner needs permission to read folders you select
- Granted automatically when you choose a folder

**Photos Library** (If using Apple Photos Scan)
- Needs permission to access and delete photos from your library
- Safe deletion moves photos to the native "Recently Deleted" album

**Full Disk Access** (Optional)
- Required for system folders and external drives
- Enable in: System Settings → Privacy & Security → Full Disk Access
- Add TwinPixCleaner to the list

### Privacy Guarantee

✅ **100% Local Processing** - No cloud, no servers  
✅ **No Data Collection** - We don't track anything  
✅ **No Internet Required** - Works completely offline  
✅ **Open Source** - Verify the code yourself  

Read our full [Privacy Policy](PRIVACY.md)

## ⌨️ Keyboard Shortcuts

| Shortcut | Action |
|----------|--------|
| ⌘N | New Scan |
| Spacebar | Toggle Quick Look Preview |
| ⌘A | Select / Deselect All Filtered *(Smart Cleanup)* |
| ⌘F | Focus Filename Search *(Smart Cleanup)* |
| Delete/Backspace | Delete Selected Files |
| Esc | Clear Selection / Cancel Scan |
| ⌘Z | Undo Last Local Deletion |
| ⌘W | Close Window |
| ⌘Q | Quit App |

## 🛠️ Technical Details

- **Language**: Swift 6.0
- **UI Framework**: SwiftUI (macOS 13+)
- **Architecture**: Apple Silicon & Intel Universal
- **Exact Detection**: Streaming SHA-256 hashing
- **Visual Similarity**: Apple Vision Rev2 ML Feature Prints + Accelerate Framework (`vDSP_distancesq`) + `VNDetectFaceCaptureQualityRequest` tie-breaking
- **Smart Cleanup**: Single-pass on-device Vision classifier, OCR, Accelerate Laplacian-variance blur scoring, and face/headshot counting
- **Clustering Algorithm**: Transitive Union-Find with screenshot pool separation
- **Caching**: Disk-backed ML vector cache and `0o600` metadata-only Smart Cleanup cache with automatic TTL pruning (no raw OCR text stored)
- **File Operations**: Native FileManager APIs with UndoManager integration

## 📊 Performance

- Scans **1,000+ images** in seconds
- Vector-accelerated ML inference with Accelerate framework
- Concurrent thumbnail decodes bounded for low memory footprint
- Handles **large photo libraries** (50,000+ files) smoothly
- Optimized for Apple Silicon Neural Engine & GPU

## 🤝 Contributing

Contributions are welcome! Found a bug, have a feature idea, or want to submit a change? See [CONTRIBUTING.md](CONTRIBUTING.md) for how to report issues, our branching strategy, and commit message format. This project follows the [Contributor Covenant Code of Conduct](CODE_OF_CONDUCT.md).

## 📄 License

This project is licensed under the Apache License 2.0.
You are free to use, modify, and distribute this software in accordance with the license terms.
See the [License](LICENSE) file for details.

## 💼 Commerical Usage

While the Apache-2.0 license permits commercial usage, please consider contributing back to the project and respecting the original work and branding of TwinPixCleaner.

## 👨‍💻 Developer
 
**Akshay K Gupta**  
[Website](https://akshaykgupta.me)

## 🐛 Support

Found a bug or have a feature request?
- Open an [Issue](https://github.com/AkshayKrGupta/TwinPixCleaner/issues)
- Contact via [LinkedIn](https://www.linkedin.com/in/akshay-kr-gupta/)

## ⭐ Show Your Support

If you find TwinPixCleaner useful, please:
- ⭐ Star this repository
- 📢 Share with friends
- 💬 Leave feedback

---

<p align="center">
  Made with ❤️ for macOS
</p>
