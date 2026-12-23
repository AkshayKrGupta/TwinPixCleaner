import SwiftUI

struct SmartPhotoCardView: View {
    let photo: IndexedPhoto
    let isSelected: Bool
    let metadata: String
    let onToggleSelection: () -> Void
    let onDelete: () -> Void
    let onPreview: () -> Void

    @State private var isHovering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            thumbnail
            infoSection
        }
        .frame(maxWidth: .infinity)
        .background(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: AppConstants.UI.defaultCornerRadius))
        .overlay(
            Group {
                if isSelected {
                    RoundedRectangle(cornerRadius: AppConstants.UI.defaultCornerRadius)
                        .strokeBorder(FrostTheme.accentGradient, lineWidth: 2)
                } else {
                    RoundedRectangle(cornerRadius: AppConstants.UI.defaultCornerRadius)
                        .strokeBorder(.white.opacity(0.2), lineWidth: 0.5)
                }
            }
        )
        .shadow(
            color: isSelected ? Color.accentColor.opacity(0.3) : Color.black.opacity(0.08),
            radius: isSelected ? 8 : 3,
            y: isSelected ? 4 : 1
        )
        .scaleEffect(reduceMotion ? 1.0 : (isSelected ? 1.02 : 1.0))
        .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
    }

    private var thumbnail: some View {
        Button(action: {
            onToggleSelection()
            DispatchQueue.main.async {
                NSApplication.shared.keyWindow?.makeFirstResponder(nil)
            }
        }) {
            // Keep layout bounds strictly owned by Color.clear so wide/tall images in
            // UniversalImageView (.aspectRatio(.fill)) can never expand the card or push
            // the top-left badge pills outside the visible cell edge.
            Color.clear
                .frame(height: 185)
                .frame(maxWidth: .infinity)
                .overlay {
                    UniversalImageView(url: photo.url)
                }
                .clipped()
                .overlay(alignment: .top) {
                    HStack(alignment: .top, spacing: 6) {
                        badgeStack
                        Spacer(minLength: 4)
                        selectionCheckbox
                    }
                    .padding(8)
                }
                .overlay {
                    if isHovering {
                        ZStack(alignment: .topLeading) {
                            quickLookHint
                            metadataOverlay
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .clipped()
                    }
                }
                .onHover { hovering in
                    withAnimation(.easeInOut(duration: 0.15)) {
                        isHovering = hovering
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(photo.url.lastPathComponent)
        .accessibilityValue(metadata)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityAction(named: Text("Preview")) { onPreview() }
    }

    private var badgeStack: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(photo.matches.prefix(2), id: \.bucket) { match in
                Text(badgeLabel(for: match))
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(badgeColor(for: match.bucket).opacity(0.85))
                    .clipShape(Capsule())
                    .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
            }
        }
        .allowsHitTesting(false)
    }

    private func badgeLabel(for match: BucketMatch) -> String {
        if match.bucket == .idPhoto, let subtype = match.subtype {
            return subtype.displayLabel
        }
        return match.bucket.shortLabel
    }

    private func badgeColor(for bucket: CleanupBucket) -> Color {
        switch bucket {
        case .screenshot: return FrostTheme.Colors.brand
        case .receiptDocument: return Color.teal
        case .handwrittenNote: return Color.indigo
        case .idPhoto: return FrostTheme.Colors.warning
        case .blurry: return FrostTheme.Colors.destructive
        case .largeFile: return FrostTheme.Colors.brandAlt
        }
    }

    private var selectionCheckbox: some View {
        ZStack {
            Circle()
                .fill(Color.black.opacity(0.35))
                .frame(width: 26, height: 26)

            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 19, weight: .medium))
                .foregroundStyle(isSelected ? AnyShapeStyle(FrostTheme.accentGradient) : AnyShapeStyle(Color.white))
                .symbolRenderingMode(.hierarchical)
        }
        .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
        .allowsHitTesting(false)
    }

    private var quickLookHint: some View {
        VStack {
            Spacer()
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: AppConstants.Icons.eyePreview)
                        .font(.system(size: 11, weight: .medium))
                    Text("Space to Preview")
                        .font(.system(size: 10, weight: .medium))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.black.opacity(0.55))
                .clipShape(Capsule())
                .foregroundStyle(.white)
                .contentShape(Rectangle())
                .onTapGesture { onPreview() }
                Spacer()
            }
        }
        .padding(8)
        .transition(.opacity)
        .accessibilityHidden(true)
    }

    private var metadataOverlay: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(metadata)
                .font(.system(size: 10))
                .foregroundColor(.white)
                .lineSpacing(2)
                .padding(8)
        }
        .background(.ultraThickMaterial)
        .environment(\.colorScheme, .dark)
        .cornerRadius(8)
        .padding(8)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var infoSection: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 3) {
                Text(photo.url.lastPathComponent)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(photo.url.path)

                HStack(spacing: 6) {
                    Text(ByteCountFormatter.string(fromByteCount: photo.fileSize, countStyle: .file))
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .monospacedDigit()

                    if let date = photo.creationDate {
                        Text("•")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary.opacity(0.6))
                        Text(date.formatted(date: .abbreviated, time: .omitted))
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)

            Divider()

            Button(action: {
                DispatchQueue.main.async {
                    NSApplication.shared.keyWindow?.makeFirstResponder(nil)
                }
                onDelete()
            }) {
                HStack(spacing: 4) {
                    Image(systemName: AppConstants.Icons.trash)
                        .font(.system(size: 11, weight: .medium))
                    Text(AppConstants.Strings.trash)
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundColor(FrostTheme.Colors.destructive)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .background(.ultraThinMaterial)
    }
}
