import SwiftUI

struct GuideSection<Content: View>: View {
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            content
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frostCard(cornerRadius: 16)
    }
}

struct UserGuideView: View {
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "book.fill")
                        .font(.title3)
                        .foregroundStyle(FrostTheme.Colors.brand)
                    Text("TwinPixCleaner User Guide")
                        .font(.title3)
                        .fontWeight(.bold)
                }
                Spacer()
                Button("Done") {
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding()
            .background(.ultraThinMaterial)
            
            Divider()
            
            // Content
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    GuideSection {
                        Text("Getting Started")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text("TwinPixCleaner uses Apple Silicon and Vision Intelligence to safely clean duplicate, similar, and clutter photos on your Mac and Apple Photos library.")
                        
                        Text("Scanning Modes")
                            .font(.headline)
                            .padding(.top, 4)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "checkmark.seal.fill")
                                    .foregroundColor(FrostTheme.Colors.success)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Exact Match (Default)")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                    Text("Uses SHA-256 hashing to find bit-for-bit identical files. Safe to delete any duplicate copy.")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "sparkles")
                                    .foregroundColor(FrostTheme.Colors.brand)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Visual Similar")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                    Text("Uses Apple Vision feature prints to cluster near-identical shots and bursts, using face quality to keep the sharpest portrait.")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }

                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "sparkles.rectangle.stack")
                                    .foregroundColor(FrostTheme.Colors.brandAlt)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Smart Cleanup")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                    Text("Single local scan organizing photos into Screenshots, Receipts & Docs, Handwritten Notes, ID Photos, Blurry, and Large Files.")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                    
                    GuideSection {
                        Text("Scanning Sources")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        VStack(alignment: .leading, spacing: 6) {
                            Text("• **Folder Tile**: Click **Folder** or drag and drop any folder directly onto the app.")
                            Text("• **Apple Photos Tile**: Click **Apple Photos** to analyze your Photos library entirely on your Mac.")
                        }
                        .font(.subheadline)
                    }
                    
                    GuideSection {
                        Text("Reviewing, Quick Look & Deletion")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("• **Card / Tile Selection**: Click any photo thumbnail to select it — a floating bottom bar shows count, size to free, **Clear**, and **Delete**.")
                            Text("• **Keep This & Select Duplicates**: In duplicate sets, preserve one copy manually or keep the highest-quality photo automatically (with face quality for **Visual Match** sets).")
                            Text("• **Right-Click Context Menu**: Access Quick Look, Select/Deselect, Keep This, Reveal in Finder (local files), and Move to Trash.")
                            Text("• **Shortcuts**: **Spacebar** Quick Look, **⌘A** Select All *(Smart Cleanup)*, **⌘F** Search *(Smart Cleanup)*, **Esc** Clear Selection / Cancel Scan, **Delete** Trash, and **⌘Z** Undo local Trash deletions.")
                            Text("• **Apple Photos Deletions**: Items move to the native **Recently Deleted** album in Photos.")
                        }
                        .font(.subheadline)
                    }
                    
                    GuideSection {
                        Text("Smart Cleanup & Filters")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("• **Smart Cleanup Mode**: Switch to **Smart Cleanup** on the dashboard to sort photos in a single local pass into **Screenshots**, **Receipts & Docs**, **Handwritten Notes**, **ID Photos** (passports, driving licenses, college/employee/national ID cards), **Blurry & Low Quality**, and **Large Files**.")
                            Text("• **People Filters**: Quickly filter by **Has People**, **Solo**, **Group (2+)**, or **Headshots**.")
                            Text("• **Date & Size Filters**: Narrow results by age (3m / 6m / 1y / 2y) and minimum file size in both **Duplicate Cleanup** and **Smart Cleanup**.")
                            Text("• **ID Photo Protection**: Deleting any photo tagged as an ID Photo or more than 20 items at once triggers a confirmation prompt.")
                        }
                        .font(.subheadline)
                    }
                    
                    GuideSection {
                        Text("Skipped Items & iCloud")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("• **iCloud Photos**: Photos stored exclusively in iCloud are skipped to protect your internet bandwidth and avoid filling your local disk storage.")
                            Text("• **View Details**: Click 'View Details' on the top banner after a scan to see a categorized breakdown of skipped iCloud items and non-still media.")
                            Text("• **Clear Caches**: Use **Help ➔ Clear Similarity Cache** or **Clear Smart Cleanup Cache** in the macOS menu bar to free disk space. Raw OCR text is never stored on disk.")
                        }
                        .font(.subheadline)
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(
            minWidth: 720,
            idealWidth: 820,
            maxWidth: 1200,
            minHeight: 520,
            idealHeight: 640,
            maxHeight: 900
        )
        .frostBackground()
    }
}
