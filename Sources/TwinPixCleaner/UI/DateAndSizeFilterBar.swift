import SwiftUI

/// Reusable Frost-styled Age & Minimum Size filter bar shared by Duplicate Results and Smart Cleanup.
struct DateAndSizeFilterBar: View {
    @Binding var criteria: PhotoFilterCriteria
    var summaryText: String? = nil

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "line.3.horizontal.decrease.circle")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(criteria.isActive ? FrostTheme.Colors.brand : .secondary)
                    .accessibilityHidden(true)

                Text("Filter")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)
            }

            filterMenu(
                icon: "calendar",
                title: "Date",
                selection: $criteria.age
            ) {
                ForEach(AgeFilter.allCases) { option in
                    Text(option.rawValue).tag(option)
                }
            }

            filterMenu(
                icon: "internaldrive",
                title: "Size",
                selection: $criteria.minSize
            ) {
                ForEach(MinSizeFilter.allCases) { option in
                    Text(option.rawValue).tag(option)
                }
            }

            if criteria.isActive {
                Button("Clear Filters") {
                    criteria.reset()
                }
                .buttonStyle(.borderless)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(FrostTheme.Colors.brand)
            }

            Spacer()

            if let summaryText {
                Text(summaryText)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)
                    .monospacedDigit()
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private func filterMenu<Value: Hashable, Content: View>(
        icon: String,
        title: String,
        selection: Binding<Value>,
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .accessibilityHidden(true)

            Picker(title, selection: selection) {
                content()
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .controlSize(.small)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Color.primary.opacity(0.06))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(.white.opacity(0.2), lineWidth: 0.5)
        )
    }
}
