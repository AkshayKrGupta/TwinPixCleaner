# TwinPixCleaner

<p align="center">
  <img src="AppIcon.png" alt="TwinPixCleaner Logo" width="128" height="128">
</p>

<p align="center">
  <strong>AI-powered duplicate photo cleaner for macOS with visual similarity detection.</strong><br>
  Find and remove duplicate images to free up disk space
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-13.0+-blue.svg" alt="macOS 13.0+">
  <img src="https://img.shields.io/badge/Swift-6.0-orange.svg" alt="Swift 6.0">
  <img src="https://img.shields.io/badge/version-3.0.0-green.svg" alt="Version 3.0.0">
  <img src="https://img.shields.io/badge/License-Apache%202.0-blue.svg" alt="License: Apache-2.0">
</p>

---

<p align="center">
  <img width="900" alt="TwinPixCleaner-Screenshot-1" src="assets/TwinPixCleaner-Screenshot-1.png" />
  <br>
  <em>Choose folders or Apple Photos to detect duplicate and visually similar images using Apple Vision intelligence.</em>
</p>

 

AI-Powered (Apple Vision Intelligence powered) duplicate photo cleaner for macOS.

Find:
* Exact duplicate Photos
* Visually similar images
* Burst shots
* Duplicate screenshots
* Large unused images

Built with SwiftUI + Apple Vision Framework.

## 🎯 Why TwinPixCleaner
Unlike traditional duplicate cleaners, TwinPixCleaner can detect visually similar images even when:
- filenames differ
- resolutions change
- images are cropped
- screenshots are edited

<p align="center">
  <img width="900" alt="TwinPixCleaner-Screenshot-2" src="assets/TwinPixCleaner-Screenshot-2.png" />
  <br>
  <em>Automatically group exact duplicates and similar images for fast and efficient cleanup.</em>
</p>

## ✨ Features

- 🔍 **Dual Scanning Modes** - Choose between pure SHA-256 exact hashing or AI-powered Visual Similarity
- 🗂️ **Smart Cleanup Mode** - Single-pass local scan sorting photos into Screenshots, Receipts & Docs, Handwritten Notes, ID Photos (passports, licenses, college/national ID cards), Blurry Shots, and Large Files
- 👥 **People & Date/Size Filters** - Instant filters for Has People, Solo, Group (2+), Headshots, Age, and Minimum File Size across views
- 🧠 **Accelerate & Vision Rev2 Engine** - Uses Apple Vision Rev2 ML feature prints with Accelerate (`vDSP_distancesq`) vector math and transitive Union-Find clustering
- 😊 **Face-Quality Duplicate Selection** - Visually similar/burst duplicate sets factor in Vision face capture quality so sharp, well-posed portraits are preserved over blurry blinks
- 📸 **Apple Photos Integration** - Securely scan your entire macOS/iCloud Photos library via native PhotoKit
- 📋 **Transparent Skipped Files Inspector** - Interactive details sheet categorizing skipped assets (iCloud-only items, non-still videos/GIFs, unreadable files) with search and clipboard export
- ⚡ **Persistent Similarity Cache** - ML feature prints are cached to disk for instant subsequent scans, with automatic startup pruning and a manual clear command
- 🎯 **100% Accurate** - Finds exact duplicates safely, or visually identical variations
- 🛡️ **Smart Quality-Based Selection** - 1-click "Select All Duplicates" intelligently retains the highest-quality photo in each group and flags lower-quality copies for deletion, with manual "Keep This" override
- 🗑️ **Safe Deletion & Undo** - Files moved to Trash or Photos "Recently Deleted" Album; an on-screen Undo toast and ⌘Z both restore them instantly
- ✅ **Multi-Select** - Select multiple images for batch deletion
- 👁️ **Native Quick Look** - Press Spacebar for instant, full-resolution interactive previews
- 📊 **Smart Sorting** - Sort by size or number of copies
- 🧊 **Frost Glass UI** - Stunning, interactive native macOS interface with dark mode support, tinted to match your macOS accent color
- ⌨️ **Keyboard Shortcuts** - ⌘N for new scan, Delete to remove files, ⌘Z to undo, Spacebar for Quick Look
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
2. **Select a folder** to scan, or click **Scan Apple Photos**
3. **Review duplicates** - sorted by size by default
4. **Select files** to delete (click to select, use "Keep This", or "Select All Duplicates")
5. **Delete** - Press Delete key or click "Delete Selected"
6. **Done!** - Files are safely moved to Trash (press ⌘Z to undo anytime)

## 📖 User Guide

### Scanning for Duplicates

**Method 1: Button**
- Click "Select Folder to Scan"
- Choose any folder on your Mac
- Wait for scan to complete

**Method 2: Drag & Drop**
- Drag any folder onto the app window
- Scan starts automatically

**Method 3: Apple Photos Library**
- Click "Scan Apple Photos"
- Grant permission to access your Photos library
- App securely scans your entire library without reading raw files

**Method 4: Keyboard Shortcut**
- Press ⌘N to start a new scan

### Understanding Results

The results view shows:
- **Duplicate Sets**: Sets of identical or visually similar images
- **Duplicate Photos**: Extra duplicate copies found (excluding 1 kept copy per set)
- **Can Be Freed**: Potential disk space you can free up
- **File Size**: Size of each duplicate file
- **Skipped Items Warning**: Click **"View Details"** to inspect skipped iCloud or non-photo files

### Sorting Options

Use the sort dropdown to prioritize:
- **Largest First** (default) - Free up space quickly
- **Smallest First** - Start with small files
- **Most Copies** - Files with most duplicates
- **Fewest Copies** - Files with fewer duplicates

### Selecting Files

- **Single Click**: Select/deselect one file
- **"Keep This" Button**: Instantly keeps the chosen photo and flags all other copies in that set for deletion
- **"Select Duplicates" (per set)**: Evaluates image quality inside that set, preserves the best copy, and selects the remaining copies for deletion
- **"Select All Duplicates" (top summary strip)**: Runs the same quality-based selection across every duplicate set in one go
- **Delete Key**: Delete all selected files
- **Spacebar / Eye Icon**: Open native Quick Look preview
- **Hover**: View file details (name, path, dimensions, metadata, size)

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
- **Undo Mistakes**: Press **⌘Z** or click **"Undo"** on the toast to instantly restore files deleted in your session
- You can recover files from Trash before emptying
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
| Delete/Backspace | Delete Selected Files |
| ⌘Z | Undo Last Deletion |
| ⌘W | Close Window |
| ⌘Q | Quit App |

## 🛠️ Technical Details

- **Language**: Swift 6.0
- **UI Framework**: SwiftUI (macOS 13+)
- **Architecture**: Apple Silicon & Intel Universal
- **Exact Detection**: Streaming SHA-256 hashing
- **Visual Similarity**: Apple Vision Rev2 ML Feature Prints + Accelerate Framework (`vDSP_distancesq`)
- **Clustering Algorithm**: Transitive Union-Find with screenshot pool separation
- **Caching**: Disk-backed ML vector cache with automatic TTL pruning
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
