# TwinPixCleaner User Guide

## Table of Contents
1. [Getting Started](#getting-started)
2. [Scanning for Duplicates](#scanning-for-duplicates)
3. [Smart Cleanup & Filters](#smart-cleanup--filters)
4. [Reviewing Results](#reviewing-results)
5. [Deleting Duplicates](#deleting-duplicates)
6. [Tips & Best Practices](#tips--best-practices)
7. [Troubleshooting](#troubleshooting)

---

## Getting Started

### First Launch

When you first open TwinPixCleaner, you'll see the dashboard with:
- App logo and title
- A single 3-mode selector: **Exact Match** | **Visual Similar** | **Smart Cleanup**
- Equal-weight **Folder** and **Apple Photos** source tiles (plus drag & drop)
- Appearance toggle, User Guide link, and version info

### Granting Permissions

For best results, grant Full Disk Access:

1. Open **System Settings**
2. Go to **Privacy & Security**
3. Click **Full Disk Access**
4. Click the **+** button
5. Navigate to Applications and select **TwinPixCleaner**
6. Toggle the switch to enable

> **Note**: This is optional but recommended for scanning system folders and external drives.

---

## Scanning for Duplicates

### Method 1: Folder Tile

1. Choose your mode (**Exact Match**, **Visual Similar**, or **Smart Cleanup**)
2. Click the **Folder** tile
3. Navigate to the folder you want to scan and click **"Open"**
4. Scanning begins automatically

**Recommended Folders to Scan:**
- `~/Pictures` - Your Photos library
- `~/Downloads` - Downloaded images
- `~/Desktop` - Desktop files
- External drives - USB drives, SD cards

### Method 2: Drag & Drop

1. Open Finder
2. Locate the folder you want to scan
3. Drag the folder onto the TwinPixCleaner window
4. Release to start scanning in the active mode

### Method 3: Apple Photos Tile

1. Choose your mode (**Exact Match**, **Visual Similar**, or **Smart Cleanup**)
2. Click the **Apple Photos** tile
3. When prompted, grant permission to access your Photos
4. The app securely scans your entire library locally

### Method 4: Keyboard Shortcut

Press **⌘N** (Command + N) to return to the dashboard for a new scan

### Scanning Modes

TwinPixCleaner offers three scanning modes:

**1. Exact Match (Default)**
- Finds files that are bit-for-bit identical
- Uses SHA-256 hashing for 100% accuracy
- Safe to delete any copy - they're completely identical
- Fast and efficient

**2. Visual Similar**
- Finds images that look similar but may have differences
- Uses Apple's Vision framework for perceptual analysis
- Factors in Vision face capture quality when picking the sharpest copy to keep
- Detects similar images with different:
  - File sizes or resolutions
  - Compression levels
  - Minor edits or crops
  - File formats (JPG vs PNG of same image)
- Uses a fixed similarity threshold tuned for reliable results — there's no manual slider to adjust

**3. Smart Cleanup**
- Single local scan categorizing photos into **Screenshots**, **Receipts & Docs**, **Handwritten Notes**, **ID Photos**, **Blurry & Low Quality**, and **Large Files**
- Combines with **People**, **Date**, **Size**, and **Filename Search** filters

### During Scanning

You'll see:
- Progress bar showing completion percentage
- Current file being processed
- **Cancel Scan** button to stop

**Scanning Time:**
- Small folders (< 100 files): Seconds
- Medium folders (100-1,000 files): Under a minute
- Large folders (1,000-10,000 files): 1-5 minutes
- Very large folders (10,000+ files): 5-15 minutes

---

## Smart Cleanup & Filters

Switch to **Smart Cleanup** on the dashboard to analyze a folder or Apple Photos library in a single local pass:

- **Buckets**: **Screenshots**, **Receipts & Docs**, **Handwritten Notes**, **ID Photos** (passports, driving licenses, college/employee/national ID cards — individual headshots stay in the **People → Headshots** filter), **Blurry & Low Quality**, and **Large Files** (≥ 10 MB).
- **People Filters**: Narrow results by **Has People**, **Solo**, **Group (2+)**, or **Headshots**.
- **Date & Size Filters**: Filter by age (**3m / 6m / 1y / 2y**) and minimum file size (**1 / 5 / 10 / 25 MB**) in both **Duplicate Cleanup** and **Smart Cleanup**.
- **Face-Quality Duplicate Selection**: In visually similar/burst duplicate sets, "Select Duplicates" and "Select All Duplicates" factor in Vision face capture quality so sharp, well-posed portraits are kept over slightly higher-resolution blurry shots.
- **Safety Guardrail**: Deleting any **ID Photo** or more than **20 items** at once triggers a confirmation dialog.
- **Privacy & Cache**: Smart Cleanup caches only category tags, sharpness scores, face counts/capture quality, and basic file metadata (`0o600` permissions) — raw OCR text is never stored on disk. Clear it anytime via **Help → Clear Smart Cleanup Cache**.

---

## Reviewing Results

### Understanding the Results View

Both **Duplicate Analysis** and **Smart Cleanup** share a streamlined macOS layout:

**Top Toolbar (`54 pt`):**
- Title and live inline stats (set/duplicate counts and reclaimable size, or photo count and size)
- Compact **Skipped** pill (when items were skipped)
- **Filter** popover (Date: `3m / 6m / 1y / 2y` and Minimum Size: `1 / 5 / 10 / 25 MB`)
- **Sort** menu and **Appearance** menu *(or sidebar toggle + Search in Smart Cleanup)*
- **Select All Duplicates** / **Select All** and **New Scan** buttons

**Floating Bottom Selection Bar:**
- Appears only when 1+ items are selected, displaying the count, bytes to free, **Clear** (`Esc`), and **Delete**
- Reused by the confirmation toast after deletion (**Undo** for local Trash files; **Recently Deleted** notice for Apple Photos)

### Duplicate Sets

Each group shows:
- **Group Header**: **Duplicate Set** or **Similar Set** (with a **Visual Match** pill when face-quality selection applies), file size, copy count, and a **Select Duplicates** button for that set
- **Image Previews**: Adaptive grid of rounded cards with selection checkmark ring and right-click context menu (*Quick Look, Select, Keep This, Reveal in Finder, Move to Trash*)
- **File Information**: Name and full path below each image

### Sorting Results

Click the **sort dropdown** to change order:

**Largest First** (Default)
- Shows biggest files first
- Best for maximizing space savings
- Recommended for most users

**Smallest First**
- Shows smallest files first
- Useful for quick cleanup

**Most Copies**
- Shows files with most duplicates first
- Good for finding heavily duplicated images

**Fewest Copies**
- Shows files with fewest duplicates first
- Useful for targeted cleanup

### Viewing File Details

**Hover over any image** to see:
- File name
- Full file path
- Creation date
- File size

This helps you decide which copy to keep.

---

## Deleting Duplicates

### Selecting Files

**Single Selection:**
- Click on any image to select it
- Selected images show an accent-colored border and checkmark (matches your macOS accent color)
- Click again to deselect

**Multiple Selection:**
- Click multiple images to select them (or press **⌘A** in Smart Cleanup)
- Selected count and reclaimable size appear in the **floating bottom selection bar**

**Keyboard Selection:**
- Use mouse/trackpad to click images
- Press **Delete** or **Backspace** to remove selected files, or **Esc** to clear selection

### Deletion Methods

**Method 1: Delete Button (Floating Bar)**
1. Select one or more files
2. Click the red **Delete** button in the floating bottom bar
3. Files are moved to Trash *(or "Recently Deleted" for Apple Photos)*

**Method 2: Delete Key**
1. Select one or more files
2. Press **Delete** or **Backspace** key
3. Files are moved to Trash *(or "Recently Deleted" for Apple Photos)*

**Method 3: Individual Delete**
1. Click **Trash** on a duplicate card, or right-click any photo → **Move to Trash** / **Delete from Photos**
2. That single file is moved to Trash *(or "Recently Deleted" for Apple Photos)*

> **Safety Guardrail (Smart Cleanup):** Deleting any **ID Photo** or more than **20 items** at once triggers a confirmation prompt.

### After Deletion

- Deleted files are **removed from the list**
- Duplicate groups with only 1 remaining file are **removed**
- Toolbar stats **update automatically**
- Local Finder files are moved to **Trash** with a bottom toast (**"Moved N files to Trash · Undo"**) that lets you restore them with one click or **⌘Z**
- Apple Photos items are moved to the **"Recently Deleted"** album with a confirmation notice (recover them inside the Photos app)

### Recovering Deleted Files

If you deleted a file by mistake, the fastest fix is the **Undo** button on the toast that appears right after deletion (it stays visible for a few seconds). You can also press **⌘Z** at any time during your session to undo the most recent deletion.

If the toast has already disappeared and you're past the ⌘Z window:

**For Finder Files:**
1. Open **Finder**
2. Click **Trash** in the sidebar
3. Find the deleted file
4. Right-click and select **"Put Back"**

**For Apple Photos:**
1. Open the native **Photos** app
2. Go to **Recently Deleted** in the sidebar
3. Select the photo(s) and click **Recover**

> **Important**: Empty Trash only when you're sure you don't need the files!

---

## Tips & Best Practices

### Before Scanning

✅ **Backup Important Files**
- Always have a backup before deleting files
- Use Time Machine or cloud backup

✅ **Start Small**
- Test on a small folder first
- Get familiar with the interface

✅ **Close Other Apps**
- For faster scanning, close memory-intensive apps

### During Review

✅ **Check File Paths**
- Hover to see where each file is located
- Keep files in organized locations
- Delete files from messy folders (Downloads, Desktop)

✅ **Sort by Largest First**
- Free up the most space quickly
- Focus on big files first

✅ **Review Before Deleting**
- Make sure you're keeping the right copy
- Check file locations and dates

### Choosing Which Copy to Keep

**Keep the file that is:**
- In a more organized location (e.g., Photos library vs. Downloads)
- In your main photo library
- Has a better filename
- Is in a backed-up location

**Delete the file that is:**
- In Downloads or Desktop
- Has a generic name (e.g., "IMG_1234.jpg")
- Is a duplicate in a temporary location

### After Deletion

✅ **Review Trash**
- Check Trash before emptying
- Make sure you didn't delete anything important

✅ **Empty Trash**
- Free up disk space permanently
- Only when you're certain

✅ **Run Regular Scans**
- Scan monthly to keep your Mac clean
- Prevent duplicate buildup

---

## Troubleshooting

### App Won't Scan Certain Folders

**Problem**: "Permission denied" or folder won't scan

**Solution**:
1. Grant Full Disk Access (see Getting Started)
2. Make sure you own the folder
3. Try scanning a subfolder instead

### Scan is Very Slow

**Problem**: Scanning takes too long

**Solutions**:
- Close other apps to free up memory
- Scan smaller folders
- Avoid scanning network drives
- Check if your Mac is low on storage

### No Duplicates Found

**Problem**: Scan completes but shows "No duplicates found"

**Possible Reasons**:
- Folder actually has no duplicates (good!)
- Files are similar but not identical
- Different file formats (JPG vs. PNG)
- Images are edited versions (not exact copies)

**Note**: In Exact Match mode, TwinPixCleaner only finds **exact** duplicates. Switch to **Visual Similar** mode to find similar (but not identical) images.

### Can't Delete Files

**Problem**: Delete button doesn't work or files won't delete

**Solutions**:
1. Check if files are open in another app
2. Verify you have write permissions
3. Try restarting TwinPixCleaner
4. Check if disk is full

### App Crashes During Scan

**Problem**: App quits unexpectedly

**Solutions**:
1. Update to latest macOS version
2. Restart your Mac
3. Scan smaller folders
4. Check Console app for error logs
5. Contact developer with crash report

### Deleted Wrong File

**Problem**: Accidentally deleted the wrong copy

**Solution**:
1. Open Trash immediately
2. Find the file
3. Right-click → "Put Back"
4. File returns to original location

**Prevention**:
- Always hover to check file details
- Review selections before deleting
- Start with small batches

---

## Keyboard Shortcuts Reference

| Shortcut | Action |
|----------|--------|
| ⌘N | Start new scan |
| Spacebar | Toggle Quick Look preview |
| ⌘A | Select / Deselect all filtered *(Smart Cleanup)* |
| ⌘F | Focus filename search *(Smart Cleanup)* |
| Delete/Backspace | Delete selected files |
| Esc | Clear selection / Cancel active scan |
| ⌘Z | Undo last local Trash deletion |
| ⌘W | Close window |
| ⌘Q | Quit app |
| Click | Select/deselect file |
| Right-click | Context menu (Quick Look, Select, Reveal in Finder, Trash) |
| Hover | View file details / Quick Look hint |

---

## Accessibility

TwinPixCleaner supports:
- **VoiceOver**: each duplicate thumbnail announces its filename and full metadata (dimensions, date, path), with actions to toggle selection or open Quick Look preview
- **Full Keyboard Access**: Tab between thumbnails and press Return/Space to select, without needing a mouse
- **Reduce Motion**: animations (the scanning pulse, the empty-state checkmark) respect this System Settings preference

---

## Getting Help

### Still Need Help?

**Contact Developer:**
- LinkedIn: [Akshay K Gupta](https://www.linkedin.com/in/akshay-kr-gupta/)
- Website: [akshaykgupta.me](https://akshaykgupta.me)
- GitHub Issues: Report bugs or request features

**Before Contacting:**
- Check this guide thoroughly
- Try restarting the app
- Update to latest version
- Note any error messages

---

## Privacy & Safety

### Your Data is Safe

✅ All processing happens on your Mac  
✅ No internet connection required  
✅ No data sent to any server  
✅ No tracking or analytics  
✅ Files only moved to Trash (recoverable)  

### Best Practices

- Always backup before mass deletions
- Review Trash before emptying
- Keep important files in organized locations
- Run regular scans to prevent buildup

---

<p align="center">
  <strong>Happy Cleaning! 🎉</strong><br>
  Keep your Mac organized and free up valuable disk space
</p>
