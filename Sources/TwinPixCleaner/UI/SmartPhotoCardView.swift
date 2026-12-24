import SwiftUI

/// Clean, Apple Photos–inspired square tile with contextual badge pills,
/// hover-revealed selection/Quick Look chrome, and a single-line size · date caption.
struct SmartPhotoCardView: View {
    let photo: IndexedPhoto
    let isSelected: Bool
    let showAllCategoryBadges: Bool
    let metadata: String
    let onToggleSelection: () -> Void
    let onPreview: () -> Void
    let onDelete: () -> Void

    @State private var isHovering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    private static let captionDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("MMM yyyy")
        return formatter
    }()

    private var visibleMatches: [BucketMatch] {
        if showAllCategoryBadges {
            // Prioritize ID Card so safety tags are never crowded out.
            let sorted = photo.matches.sorted { lhs, rhs in
                if lhs.bucket == .idPhoto && rhs.bucket != .idPhoto { return true }
                if rhs.bucket == .idPhoto && lhs.bucket != .idPhoto { return false }
                return false
            }
            return Array(sorted.prefix(2))
        }
        // Inside a focused bucket view, hide redundant tags — keep only ID Card for safety.
        return photo.matches.filter { $0.bucket == .idPhoto }
    }

    private var captionText: String {
        let sizeText = ByteCountFormatter.string(fromByteCount: photo.fileSize, countStyle: .file)
        if let date = photo.creationDate {
            return "\(sizeText) · \(Self.captionDateFormatter.string(from: date))"
        }
        return sizeText
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            thumbnail
            Text(captionText)
                .font(.system(size: 11, weight: .regular))
                .foregroundColor(isSelected ? .primary : .secondary)
                .monospacedDigit()
                .lineLimit(1)
                .padding(.horizontal, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .help(metadata)
    }

    private var thumbnail: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)

        return Button(action: {
            onToggleSelection()
            DispatchQueue.main.async {
                NSApplication.shared.keyWindow?.makeFirstResponder(nil)
            }
        }) {
            // Color.clear strictly owns tile dimensions so wide/tall images inside
            // UniversalImageView (.aspectRatio(.fill)) can never overflow or clip badges.
            Color.clear
                .aspectRatio(1, contentMode: .fit)
                .frame(maxWidth: .infinity)
                .overlay {
                    UniversalImageView(url: photo.url)
                }
                .overlay {
                    if isSelected {
                        Color.accentColor.opacity(0.14)
                    }
                }
                .clipShape(shape)
                .overlay(alignment: .top) {
                    HStack(alignment: .top, spacing: 4) {
                        badgeStack
                        Spacer(minLength: 4)
                        selectionIndicator
                    }
                    .padding(7)
                }
                .overlay(alignment: .bottomLeading) {
                    if isHovering {
                        quickLookButton
                            .padding(7)
                            .transition(.opacity)
                    }
                }
                .overlay {
                    if isSelected {
                        shape.strokeBorder(FrostTheme.accentGradient, lineWidth: 2.5)
                    } else {
                        shape.strokeBorder(
                            colorScheme == .dark ? Color.white.opacity(0.12) : Color.black.opacity(0.08),
                            lineWidth: isHovering ? 1 : 0.75
                        )
                    }
                }
                .shadow(
                    color: isSelected
                        ? FrostTheme.Colors.brand.opacity(0.28)
                        : Color.black.opacity(isHovering ? 0.16 : 0.08),
                    radius: isSelected ? 8 : (isHovering ? 6 : 3),
                    y: isHovering || isSelected ? 3 : 1
                )
                .scaleEffect(reduceMotion ? 1.0 : (isSelected ? 0.97 : 1.0))
                .animation(reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.75), value: isSelected)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: isHovering)
                .onHover { isHovering = $0 }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(photo.url.lastPathComponent)
        .accessibilityValue("\(captionText). \(metadata)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityAction(named: Text("Preview")) { onPreview() }
        .contextMenu {
            Button {
                onPreview()
            } label: {
                Label("Quick Look", systemImage: "eye")
            }

            Button {
                onToggleSelection()
            } label: {
                Label(isSelected ? "Deselect" : "Select", systemImage: isSelected ? "circle" : "checkmark.circle")
            }

            if photo.url.isFileURL {
                Button {
                    NSWorkspace.shared.activateFileViewerSelecting([photo.url])
                } label: {
                    Label("Reveal in Finder", systemImage: "folder")
                }
            }

            Divider()

            Button(role: .destructive) {
                onDelete()
            } label: {
                Label(photo.url.scheme == "photos" ? "Delete from Photos" : "Move to Trash", systemImage: AppConstants.Icons.trash)
            }
        }
    }

    @ViewBuilder
    private var badgeStack: some View {
        let matches = visibleMatches
        if !matches.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(matches, id: \.bucket) { match in
                    Text(match.bucket == .idPhoto ? (match.subtype?.displayLabel ?? "ID Card") : match.bucket.shortLabel)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2.5)
                        .background(badgeColor(for: match.bucket).opacity(0.88))
                        .clipShape(Capsule())
                        .shadow(color: .black.opacity(0.22), radius: 2, y: 1)
                }
            }
            .allowsHitTesting(false)
        }
    }

    private func badgeColor(for bucket: CleanupBucket) -> Color {
        switch bucket {
        case .screenshot: return FrostTheme.Colors.brand
        case .receiptDocument: return .teal
        case .handwrittenNote: return .indigo
        case .idPhoto: return FrostTheme.Colors.warning
        case .blurry: return FrostTheme.Colors.destructive
        case .largeFile: return FrostTheme.Colors.brandAlt
        }
    }

    @ViewBuilder
    private var selectionIndicator: some View {
        if isSelected || isHovering {
            ZStack {
                Circle()
                    .fill(Color.black.opacity(isSelected ? 0.25 : 0.32))
                    .frame(width: 24, height: 24)

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(FrostTheme.accentGradient)
                        .background(Circle().fill(.white).padding(3))
                } else {
                    Image(systemName: "circle")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(.white.opacity(0.95))
                }
            }
            .shadow(color: .black.opacity(0.22), radius: 2, y: 1)
            .allowsHitTesting(false)
        }
    }

    private var quickLookButton: some View {
        HStack(spacing: 4) {
            Image(systemName: AppConstants.Icons.eyePreview)
                .font(.system(size: 10, weight: .medium))
            Text("Space")
                .font(.system(size: 10, weight: .medium))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.black.opacity(0.58))
        .clipShape(Capsule())
        .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
        .contentShape(Rectangle())
        .onTapGesture { onPreview() }
        .accessibilityHidden(true)
    }
}
