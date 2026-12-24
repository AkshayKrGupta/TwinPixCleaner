import SwiftUI

struct DuplicateGroupRow: View {
    @ObservedObject var viewModel: AppViewModel
    let group: DuplicateGroup
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack(spacing: 10) {
                Image(systemName: group.isVisualMatch ? "sparkles" : AppConstants.Icons.exactMatch)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(group.isVisualMatch ? FrostTheme.Colors.brandAlt : FrostTheme.Colors.brand)
                
                Text(group.isVisualMatch ? "Similar Set" : "Duplicate Set")
                    .font(.system(size: 15, weight: .semibold))

                if group.isVisualMatch {
                    Text("Visual Match")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(FrostTheme.Colors.brandAlt)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2.5)
                        .background(FrostTheme.Colors.brandAlt.opacity(0.14))
                        .clipShape(Capsule())
                        .help("Face capture quality is considered when choosing the best copy to keep")
                }
                
                Spacer()
                
                HStack(spacing: 16) {
                    Label(ByteCountFormatter.string(fromByteCount: group.fileSize, countStyle: .file), systemImage: AppConstants.Icons.docText)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .monospacedDigit()
                    
                    Label("\(group.fileURLs.count) copies", systemImage: AppConstants.Icons.photoCopies)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .monospacedDigit()
                    
                    Button(action: {
                        viewModel.selectAllDuplicates(in: group)
                    }) {
                        Label(AppConstants.Strings.selectSetDuplicates, systemImage: AppConstants.Icons.checkmarkCircle)
                            .font(.system(size: 12, weight: .medium))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                    }
                    .buttonStyle(.frostPrimary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial)
            
            Divider()

            // Images — an adaptive grid so sets reflow to use available window width
            // instead of requiring horizontal scroll, and wrap into rows for larger sets.
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 12)], alignment: .leading, spacing: 12) {
                ForEach(group.fileURLs, id: \.self) { url in
                    DuplicateItemView(
                        url: url,
                        isSelected: viewModel.selectedFiles.contains(url),
                        metadata: viewModel.getFileMetadata(url: url),
                        onToggleSelection: { viewModel.toggleSelection(for: url) },
                        onDelete: { viewModel.deleteFile(url: url, in: group) },
                        onKeep: { viewModel.keepOnly(url, in: group) },
                        onPreview: {
                            let idx = group.fileURLs.firstIndex(of: url) ?? 0
                            viewModel.toggleQuickLook(for: group.fileURLs, at: idx)
                        }
                    )
                }
            }
            .padding(16)
        }
        .frostCard(cornerRadius: AppConstants.UI.cardCornerRadius)
    }
}
