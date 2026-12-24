import SwiftUI

/// Shared floating bottom capsule shown when 1+ items are selected in either
/// Duplicate Results or Smart Cleanup.
struct FloatingSelectionBar: View {
    let selectedCount: Int
    let selectedBytes: Int64
    var warningBadge: String? = nil
    let onClear: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 1) {
                Text("\(selectedCount) selected")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                    .monospacedDigit()
                Text(ByteCountFormatter.string(fromByteCount: selectedBytes, countStyle: .file))
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.75))
                    .monospacedDigit()
            }

            if let warningBadge {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 11))
                        .accessibilityHidden(true)
                    Text(warningBadge)
                        .font(.system(size: 11, weight: .semibold))
                        .monospacedDigit()
                }
                .foregroundColor(FrostTheme.Colors.warning)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(FrostTheme.Colors.warning.opacity(0.18))
                .clipShape(Capsule())
            }

            Divider()
                .frame(height: 24)
                .overlay(Color.white.opacity(0.2))

            Button("Clear", action: onClear)
                .buttonStyle(.plain)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.85))

            Button(action: onDelete) {
                Label("Delete", systemImage: AppConstants.Icons.trash)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(FrostTheme.Colors.destructive)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(.ultraThickMaterial)
        .environment(\.colorScheme, .dark)
        .clipShape(Capsule())
        .overlay(
            Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.35), radius: 14, y: 6)
    }
}

/// Shared floating bottom confirmation toast after moving files to Trash or Recently Deleted.
struct FloatingUndoToast: View {
    let count: Int
    let isPhotos: Bool
    let onUndo: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(FrostTheme.Colors.success)
                .accessibilityHidden(true)

            if isPhotos {
                Text("Moved \(count) \(count == 1 ? "item" : "items") to Recently Deleted")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white)
            } else {
                Text("Moved \(count) \(count == 1 ? "file" : "files") to Trash")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white)
                Button("Undo", action: onUndo)
                    .buttonStyle(.borderless)
                    .foregroundStyle(FrostTheme.accentGradient)
                    .fontWeight(.semibold)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThickMaterial)
        .environment(\.colorScheme, .dark)
        .clipShape(Capsule())
        .overlay(
            Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.3), radius: 10, y: 4)
    }
}

/// Shared Date & Minimum Size popover content used by both Duplicate Results and Smart Cleanup.
struct DateSizeFilterPopoverContent: View {
    @Binding var criteria: PhotoFilterCriteria
    var hasAdditionalFilters: Bool = false
    var onReset: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Filters")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                if criteria.isActive || hasAdditionalFilters {
                    Button("Reset") {
                        if let onReset {
                            onReset()
                        } else {
                            criteria.reset()
                        }
                    }
                    .buttonStyle(.borderless)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(FrostTheme.Colors.brand)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Label("Date", systemImage: "calendar")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)

                Picker("Date", selection: $criteria.age) {
                    ForEach(AgeFilter.allCases) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            VStack(alignment: .leading, spacing: 6) {
                Label("Minimum Size", systemImage: "internaldrive")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)

                Picker("Minimum Size", selection: $criteria.minSize) {
                    ForEach(MinSizeFilter.allCases) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(16)
        .frame(width: 220)
    }
}
