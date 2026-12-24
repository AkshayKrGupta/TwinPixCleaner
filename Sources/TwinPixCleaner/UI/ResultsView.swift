import SwiftUI

enum SortOption: String, CaseIterable {
    case largestFirst = "Largest First"
    case smallestFirst = "Smallest First"
    case mostCopies = "Most Copies"
    case fewestCopies = "Fewest Copies"
}

struct ResultsView: View {
    @ObservedObject var viewModel: AppViewModel
    let groups: [DuplicateGroup]
    @State private var sortOption: SortOption = .largestFirst
    @State private var filterCriteria = PhotoFilterCriteria()
    @State private var showFilterPopover = false
    @State private var isAnimatingCheckmark = false
    @AppStorage("appTheme") private var currentTheme: AppTheme = .system
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var filteredGroups: [DuplicateGroup] {
        guard filterCriteria.isActive else { return groups }
        return groups.filter { group in
            guard filterCriteria.minSize.matches(fileSize: group.fileSize) else {
                return false
            }
            if filterCriteria.age == .all {
                return true
            }
            return group.fileURLs.contains { url in
                let date = viewModel.getQualityInfo(for: url).creationDate
                return filterCriteria.age.matches(creationDate: date)
            }
        }
    }

    var sortedGroups: [DuplicateGroup] {
        switch sortOption {
        case .largestFirst:
            return filteredGroups.sorted { $0.fileSize > $1.fileSize }
        case .smallestFirst:
            return filteredGroups.sorted { $0.fileSize < $1.fileSize }
        case .mostCopies:
            return filteredGroups.sorted { $0.fileURLs.count > $1.fileURLs.count }
        case .fewestCopies:
            return filteredGroups.sorted { $0.fileURLs.count < $1.fileURLs.count }
        }
    }

    var stats: DuplicateStats {
        DuplicateStats(groups: filteredGroups)
    }

    private var selectedBytes: Int64 {
        let selected = viewModel.selectedFiles
        var total: Int64 = 0
        for group in groups {
            for url in group.fileURLs where selected.contains(url) {
                total += group.fileSize
            }
        }
        return total
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                if groups.isEmpty {
                    emptyStateView
                } else {
                    toolbar
                    Divider()
                    if filteredGroups.isEmpty {
                        filteredEmptyStateView
                    } else {
                        resultsList
                    }
                }
            }

            keyboardShortcuts

            // Floating bottom slot: Selection Action Bar (priority) or Undo Toast
            if !viewModel.selectedFiles.isEmpty {
                FloatingSelectionBar(
                    selectedCount: viewModel.selectedFiles.count,
                    selectedBytes: selectedBytes,
                    onClear: { viewModel.selectedFiles.removeAll() },
                    onDelete: { viewModel.deleteSelectedFiles() }
                )
                .padding(.bottom, 20)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if viewModel.showUndoToast {
                FloatingUndoToast(
                    count: viewModel.lastDeletionCount,
                    isPhotos: viewModel.lastDeletionWasPhotos,
                    onUndo: { viewModel.undoLastBatch() }
                )
                .padding(.bottom, 20)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.82), value: viewModel.selectedFiles.isEmpty)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: viewModel.showUndoToast)
        .sheet(isPresented: $viewModel.showSkippedFilesSheet) {
            SkippedFilesSheetView(summary: viewModel.lastScanSkippedSummary)
        }
    }

    // MARK: - Unified Slim Toolbar (matches SmartCleanupView)

    private var toolbar: some View {
        let currentStats = stats
        let savingsText = ByteCountFormatter.string(fromByteCount: currentStats.potentialSavings, countStyle: .file)

        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Duplicate Analysis")
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(1)

                HStack(spacing: 4) {
                    Text("\(currentStats.setCount) \(currentStats.setCount == 1 ? "set" : "sets")")
                    Text("·")
                    Text("\(currentStats.duplicateCount) \(currentStats.duplicateCount == 1 ? "duplicate" : "duplicates")")
                    Text("·")
                    Text("\(savingsText) to free")
                }
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .monospacedDigit()
                .lineLimit(1)
            }

            Spacer(minLength: 8)

            if viewModel.lastScanSkippedCount > 0 {
                Button {
                    viewModel.showSkippedFilesSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(FrostTheme.Colors.warning)
                            .accessibilityHidden(true)
                        Text("\(viewModel.lastScanSkippedCount) skipped")
                            .font(.system(size: 11, weight: .medium))
                            .monospacedDigit()
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Color.primary.opacity(0.06))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .help("Inspect skipped iCloud or non-still items")
            }

            // Filter Popover (Date + Min Size)
            Button {
                showFilterPopover.toggle()
            } label: {
                Image(systemName: filterCriteria.isActive
                      ? "line.3.horizontal.decrease.circle.fill"
                      : "line.3.horizontal.decrease.circle")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(filterCriteria.isActive ? FrostTheme.Colors.brand : .primary)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            .help("Filter by Date or Size")
            .accessibilityLabel("Filter by Date or Size")
            .popover(isPresented: $showFilterPopover, arrowEdge: .bottom) {
                DateSizeFilterPopoverContent(criteria: $filterCriteria)
            }

            // Sort Menu
            Menu {
                ForEach(SortOption.allCases, id: \.self) { option in
                    Button {
                        sortOption = option
                    } label: {
                        if sortOption == option {
                            Label(option.rawValue, systemImage: "checkmark")
                        } else {
                            Text(option.rawValue)
                        }
                    }
                }
            } label: {
                Image(systemName: "arrow.up.arrow.down")
                    .font(.system(size: 13, weight: .medium))
                    .frame(width: 28, height: 28)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Sort Duplicate Sets")
            .accessibilityLabel("Sort Duplicate Sets")

            // Appearance Menu (compact alternative to full footer bar)
            Menu {
                ForEach(AppTheme.allCases) { theme in
                    Button {
                        currentTheme = theme
                    } label: {
                        if currentTheme == theme {
                            Label(theme.rawValue, systemImage: "checkmark")
                        } else {
                            Text(theme.rawValue)
                        }
                    }
                }
            } label: {
                Image(systemName: "circle.lefthalf.filled")
                    .font(.system(size: 13, weight: .medium))
                    .frame(width: 28, height: 28)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Appearance")
            .accessibilityLabel("Appearance")

            // Select All Duplicates
            Button {
                viewModel.selectAllDuplicatesAcrossAllGroups(only: filterCriteria.isActive ? filteredGroups : nil)
                DispatchQueue.main.async {
                    NSApplication.shared.keyWindow?.makeFirstResponder(nil)
                }
            } label: {
                HStack(spacing: 5) {
                    if viewModel.isSelectingAllDuplicates {
                        ProgressView()
                            .controlSize(.mini)
                            .tint(.white)
                    } else {
                        Image(systemName: AppConstants.Icons.checkmarkCircle)
                            .font(.system(size: 11, weight: .medium))
                    }
                    Text(AppConstants.Strings.selectAllDuplicates)
                        .font(.system(size: 12, weight: .medium))
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 5)
            }
            .buttonStyle(.frostPrimary)
            .disabled(viewModel.isSelectingAllDuplicates || currentStats.duplicateCount == 0)
            .help("Keep the highest-quality copy in each set (using face quality for similar shots)")

            // New Scan
            Button(AppConstants.Strings.newScan) {
                viewModel.reset()
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.horizontal, 16)
        .frame(height: 54)
        .background(.ultraThinMaterial)
    }

    // MARK: - Results List & Empty States

    private var resultsList: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(sortedGroups) { group in
                    DuplicateGroupRow(viewModel: viewModel, group: group)
                }
            }
            .padding(20)
            .padding(.bottom, viewModel.selectedFiles.isEmpty && !viewModel.showUndoToast ? 24 : 84)
        }
        .focusable()
        .onDeleteCommand {
            if !viewModel.selectedFiles.isEmpty {
                viewModel.deleteSelectedFiles()
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                NSApplication.shared.keyWindow?.makeFirstResponder(nil)
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 64, weight: .light))
                .foregroundStyle(FrostTheme.Colors.success)
                .symbolRenderingMode(.hierarchical)
                .accessibilityHidden(true)
                .scaleEffect(reduceMotion ? 1.0 : (isAnimatingCheckmark ? 1.0 : 0.5))
                .opacity(reduceMotion ? 1.0 : (isAnimatingCheckmark ? 1.0 : 0.0))
                .animation(reduceMotion ? nil : .spring(response: 0.6, dampingFraction: 0.5, blendDuration: 0.5).delay(0.1), value: isAnimatingCheckmark)
                .onAppear {
                    isAnimatingCheckmark = true
                }

            VStack(spacing: 8) {
                Text(AppConstants.Strings.noDuplicatesFound)
                    .font(.system(size: 26, weight: .semibold))
                Text(AppConstants.Strings.noDuplicatesDesc)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }

            Button {
                viewModel.reset()
            } label: {
                Text(AppConstants.Strings.newScan)
                    .font(.system(size: 14, weight: .semibold))
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.frostPrimary)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var filteredEmptyStateView: some View {
        VStack(spacing: 14) {
            Image(systemName: "line.3.horizontal.decrease.circle")
                .font(.system(size: 48, weight: .light))
                .foregroundColor(.secondary)
                .accessibilityHidden(true)

            Text("No sets match these filters")
                .font(.system(size: 20, weight: .semibold))

            Text("Try adjusting the Date or Minimum Size filter.")
                .font(.system(size: 13))
                .foregroundColor(.secondary)

            Button {
                filterCriteria.reset()
            } label: {
                Text("Reset Filters")
                    .font(.system(size: 14, weight: .semibold))
                    .padding(.horizontal, 22)
                    .padding(.vertical, 9)
            }
            .buttonStyle(.frostPrimary)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Keyboard Shortcuts

    private var keyboardShortcuts: some View {
        Group {
            Button("") {
                if !viewModel.selectedFiles.isEmpty {
                    viewModel.toggleQuickLook(for: Array(viewModel.selectedFiles))
                }
            }
            .keyboardShortcut(.space, modifiers: [])

            Button("") {
                if !viewModel.selectedFiles.isEmpty {
                    viewModel.selectedFiles.removeAll()
                }
            }
            .keyboardShortcut(.escape, modifiers: [])
        }
        .opacity(0)
        .frame(width: 0, height: 0)
        .accessibilityHidden(true)
    }
}
