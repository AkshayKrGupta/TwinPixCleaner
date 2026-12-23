import SwiftUI

struct DuplicateItemView: View {
    let url: URL
    let isSelected: Bool
    let metadata: String
    let onToggleSelection: () -> Void
    let onDelete: () -> Void
    let onKeep: () -> Void
    let onPreview: () -> Void

    @State private var isHovering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)

        VStack(spacing: 0) {
            thumbnail
            infoSection
        }
        .frame(width: 200)
        .background(isSelected ? Color.accentColor.opacity(0.10) : Color.clear)
        .background(.ultraThinMaterial)
        .clipShape(shape)
        .overlay(
            Group {
                if isSelected {
                    shape.strokeBorder(FrostTheme.accentGradient, lineWidth: 2.5)
                } else {
                    shape.strokeBorder(
                        colorScheme == .dark ? Color.white.opacity(0.12) : Color.black.opacity(0.08),
                        lineWidth: isHovering ? 1 : 0.75
                    )
                }
            }
        )
        .shadow(
            color: isSelected
                ? FrostTheme.Colors.brand.opacity(0.28)
                : Color.black.opacity(isHovering ? 0.14 : 0.08),
            radius: isSelected ? 8 : (isHovering ? 6 : 3),
            y: isSelected || isHovering ? 3 : 1
        )
        .scaleEffect(reduceMotion ? 1.0 : (isSelected ? 0.985 : 1.0))
        .animation(reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.75), value: isSelected)
    }

    private var thumbnail: some View {
        Button(action: {
            onToggleSelection()
            // Give focus back to the window right after acting, so a focused thumbnail
            // doesn't keep intercepting the Space key from the global Quick Look shortcut
            // (a focused button on macOS treats Space as its own press).
            DispatchQueue.main.async {
                NSApplication.shared.keyWindow?.makeFirstResponder(nil)
            }
        }) {
            ZStack(alignment: .topTrailing) {
                UniversalImageView(url: url)
                selectionCheckbox
            }
            .frame(width: 200, height: 200)
            .clipped()
            .overlay {
                if isHovering {
                    ZStack(alignment: .topLeading) {
                        quickLookHint
                        metadataOverlay
                    }
                    .frame(width: 200, height: 200)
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
        .accessibilityLabel(url.lastPathComponent)
        .accessibilityValue(metadata)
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

            Button {
                onKeep()
            } label: {
                Label(AppConstants.Strings.keepThis, systemImage: AppConstants.Icons.keepShield)
            }

            if url.isFileURL {
                Button {
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                } label: {
                    Label("Reveal in Finder", systemImage: "folder")
                }
            }

            Divider()

            Button(role: .destructive) {
                onDelete()
            } label: {
                Label(url.scheme == "photos" ? "Delete from Photos" : "Move to Trash", systemImage: AppConstants.Icons.trash)
            }
        }
    }

    /// Purely decorative selection indicator — the whole thumbnail is the actual tap/focus
    /// target (see `thumbnail`'s outer `Button`), so this carries no interaction of its own.
    private var selectionCheckbox: some View {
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
        .padding(7)
        .allowsHitTesting(false)
    }

    private var quickLookHint: some View {
        VStack {
            Spacer()
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: AppConstants.Icons.eyePreview)
                        .font(.system(size: 12, weight: .medium))
                    Text("Space to Preview")
                        .font(.system(size: 11, weight: .medium))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.55))
                .clipShape(Capsule())
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.3), radius: 3, y: 1)
                .contentShape(Rectangle())
                .onTapGesture { onPreview() }
                Spacer()
            }
        }
        .padding(8)
        .transition(.opacity)
        .accessibilityHidden(true) // preview is exposed via the thumbnail's own accessibility action
    }

    private var metadataOverlay: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(metadata)
                .font(.system(size: 11, weight: .regular))
                .foregroundColor(.white)
                .lineSpacing(2)
                .padding(10)
        }
        .background(.ultraThickMaterial)
        .environment(\.colorScheme, .dark)
        .cornerRadius(8)
        .shadow(color: .black.opacity(0.3), radius: 8, y: 2)
        .padding(8)
        .frame(maxWidth: 200, alignment: .leading)
        .transition(.opacity.combined(with: .scale(scale: 0.95)))
        .allowsHitTesting(false)
        .accessibilityHidden(true) // metadata is exposed via the thumbnail's accessibilityValue, not just on hover
    }

    private var infoSection: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(url.lastPathComponent)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(url.path)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .padding(.bottom, 8)

            Divider()

            HStack(spacing: 0) {
                ActionBarButton(icon: AppConstants.Icons.keepShield, title: AppConstants.Strings.keepThis, tint: FrostTheme.Colors.brand, action: onKeep)
                Divider().frame(height: 20)
                ActionBarButton(icon: AppConstants.Icons.trash, title: AppConstants.Strings.trash, tint: FrostTheme.Colors.destructive, action: onDelete)
            }
        }
        .frame(width: 200)
        .background(.ultraThinMaterial)
    }
}

/// A pill-less inline action button used in the item's bottom action bar (Keep This / Delete).
private struct ActionBarButton: View {
    let icon: String
    let title: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: {
            // Dismiss active focus so removing the item does not cause
            // AppKit to jump focus to preceding rows and scroll the view up.
            DispatchQueue.main.async {
                NSApplication.shared.keyWindow?.makeFirstResponder(nil)
            }
            action()
        }) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .medium))
                Text(title)
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundColor(tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
