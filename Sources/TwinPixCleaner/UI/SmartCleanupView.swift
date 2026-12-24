import SwiftUI

/// Apple Photos–inspired Smart Cleanup workspace:
/// Collapsible translucent sidebar (Buckets + combinable People filter),
/// one slim top toolbar (Search, Filter popover, Sort, Select All, New Scan),
/// spacious rounded photo tiles, and a floating bottom action bar shown only when selecting.
struct SmartCleanupView: View {
    @ObservedObject var appViewModel: AppViewModel
    @ObservedObject var smartViewModel: SmartCleanupViewModel

    @State private var isSidebarVisible = true
    @State private var showFilterPopover = false
    @State private var pendingDeleteURLs: [URL] = []
    @State private var showDeleteConfirmation = false
    @FocusState private var isSearchFocused: Bool
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .bottom) {
            HStack(spacing: 0) {
                if isSidebarVisible {
                    sidebar
                        .frame(width: 218)
                        .transition(.move(edge: .leading).combined(with: .opacity))

                    Divider()
                }

                VStack(spacing: 0) {
                    toolbar
                    Divider()
                    mainContent
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            // Hidden keyboard shortcuts for native macOS ergonomics
            keyboardShortcuts

            // Floating bottom slot: Selection Action Bar (priority) or Undo Toast
            if !smartViewModel.selectedFiles.isEmpty {
                FloatingSelectionBar(
                    selectedCount: smartViewModel.selectedFiles.count,
                    selectedBytes: smartViewModel.selectedBytes,
                    warningBadge: smartViewModel.selectedIDPhotoCount > 0 ? "\(smartViewModel.selectedIDPhotoCount) ID" : nil,
                    onClear: { smartViewModel.clearSelection() },
                    onDelete: { requestDelete(Array(smartViewModel.selectedFiles)) }
                )
                .padding(.bottom, 20)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if appViewModel.showUndoToast {
                FloatingUndoToast(
                    count: appViewModel.lastDeletionCount,
                    isPhotos: appViewModel.lastDeletionWasPhotos,
                    onUndo: { appViewModel.undoLastBatch() }
                )
                .padding(.bottom, 20)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: isSidebarVisible)
        .animation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.82), value: smartViewModel.selectedFiles.isEmpty)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: appViewModel.showUndoToast)
        .sheet(isPresented: $appViewModel.showSkippedFilesSheet) {
            SkippedFilesSheetView(summary: appViewModel.lastScanSkippedSummary)
        }
        .confirmationDialog(
            confirmationTitle,
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Move to Trash", role: .destructive) {
                appViewModel.deleteSmartCleanupURLs(pendingDeleteURLs)
                pendingDeleteURLs.removeAll()
            }
            Button("Cancel", role: .cancel) {
                pendingDeleteURLs.removeAll()
            }
        } message: {
            Text(confirmationMessage)
        }
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 2) {
                        sidebarSectionHeader("Smart Cleanup")

                        SidebarRow(
                            title: "All Photos",
                            icon: "photo.on.rectangle.angled",
                            tint: FrostTheme.Colors.brand,
                            count: smartViewModel.bucketCount(for: nil),
                            isSelected: smartViewModel.activeBucket == nil
                        ) {
                            smartViewModel.selectBucket(nil)
                        }

                        ForEach(CleanupBucket.allCases) { bucket in
                            SidebarRow(
                                title: bucket.displayName,
                                icon: bucket.icon,
                                tint: bucketTint(for: bucket),
                                count: smartViewModel.bucketCount(for: bucket),
                                isSelected: smartViewModel.activeBucket == bucket
                            ) {
                                smartViewModel.selectBucket(bucket)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        sidebarSectionHeader("People")

                        ForEach(PeopleFilter.allCases) { filter in
                            SidebarRow(
                                title: filter.rawValue,
                                icon: filter.icon,
                                tint: FrostTheme.Colors.brandAlt,
                                count: smartViewModel.peopleCount(for: filter),
                                isSelected: smartViewModel.peopleFilter == filter
                            ) {
                                smartViewModel.peopleFilter = filter
                            }
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 14)
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                if appViewModel.lastScanSkippedCount > 0 {
                    Button {
                        appViewModel.showSkippedFilesSheet = true
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "info.circle.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(FrostTheme.Colors.warning)
                                .accessibilityHidden(true)
                            Text("Skipped Items")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.primary)
                            Spacer()
                            Text("\(appViewModel.lastScanSkippedCount)")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.secondary)
                                .monospacedDigit()
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(Color.primary.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                ThemeToggle()
                    .controlSize(.mini)
                    .frame(maxWidth: .infinity)
            }
            .padding(10)
        }
        .background(.ultraThinMaterial)
    }

    private func sidebarSectionHeader(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 10, weight: .semibold))
            .tracking(0.5)
            .foregroundColor(.secondary)
            .padding(.horizontal, 8)
            .padding(.bottom, 4)
    }

    private func bucketTint(for bucket: CleanupBucket) -> Color {
        switch bucket {
        case .screenshot: return FrostTheme.Colors.brand
        case .receiptDocument: return .teal
        case .handwrittenNote: return .indigo
        case .idPhoto: return FrostTheme.Colors.warning
        case .blurry: return FrostTheme.Colors.destructive
        case .largeFile: return FrostTheme.Colors.brandAlt
        }
    }

    // MARK: - Single Slim Toolbar

    private var toolbar: some View {
        let count = smartViewModel.filteredPhotos.count
        let sizeText = ByteCountFormatter.string(fromByteCount: smartViewModel.totalFilteredBytes, countStyle: .file)

        return HStack(spacing: 10) {
            Button {
                isSidebarVisible.toggle()
            } label: {
                Image(systemName: "sidebar.leading")
                    .font(.system(size: 14, weight: .medium))
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundColor(.secondary)
            .help(isSidebarVisible ? "Hide Sidebar" : "Show Sidebar")
            .accessibilityLabel(isSidebarVisible ? "Hide Sidebar" : "Show Sidebar")

            VStack(alignment: .leading, spacing: 1) {
                Text(smartViewModel.activeTitle)
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(1)

                HStack(spacing: 4) {
                    Text("\(count) \(count == 1 ? "photo" : "photos") · \(sizeText)")
                        .monospacedDigit()
                    if smartViewModel.peopleFilter != .all {
                        Text("· \(smartViewModel.peopleFilter.rawValue)")
                    }
                }
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .lineLimit(1)
            }

            Spacer(minLength: 8)

            // Compact Search Field
            HStack(spacing: 5) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .accessibilityHidden(true)

                TextField("Search", text: $smartViewModel.searchQuery)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .frame(width: 115)
                    .focused($isSearchFocused)

                if !smartViewModel.searchQuery.isEmpty {
                    Button {
                        smartViewModel.searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear search")
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(Color.primary.opacity(colorScheme == .dark ? 0.10 : 0.06))
            .clipShape(Capsule())

            // Filter Popover (Date + Size + Reset)
            Button {
                showFilterPopover.toggle()
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: smartViewModel.filterCriteria.isActive
                          ? "line.3.horizontal.decrease.circle.fill"
                          : "line.3.horizontal.decrease.circle")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(smartViewModel.filterCriteria.isActive ? FrostTheme.Colors.brand : .primary)
                        .frame(width: 28, height: 28)
                }
            }
            .buttonStyle(.plain)
            .help("Filter by Date or Size")
            .accessibilityLabel("Filter by Date or Size")
            .popover(isPresented: $showFilterPopover, arrowEdge: .bottom) {
                DateSizeFilterPopoverContent(
                    criteria: $smartViewModel.filterCriteria,
                    hasAdditionalFilters: smartViewModel.hasActiveSecondaryFilters,
                    onReset: { smartViewModel.clearSecondaryFilters() }
                )
            }

            // Sort Menu
            Menu {
                ForEach(SmartSortOption.allCases) { option in
                    Button {
                        smartViewModel.sortOption = option
                    } label: {
                        if smartViewModel.sortOption == option {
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
            .help("Sort Photos")
            .accessibilityLabel("Sort Photos")

            // Select All / Deselect All
            Button(smartViewModel.areAllFilteredSelected ? "Deselect All" : "Select All") {
                smartViewModel.toggleSelectAllFiltered()
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .disabled(smartViewModel.filteredPhotos.isEmpty)

            // New Scan
            Button(AppConstants.Strings.newScan) {
                appViewModel.reset()
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.horizontal, 14)
        .frame(height: 54)
        .background(.ultraThinMaterial)
    }

    // MARK: - Main Grid & Calm Empty States

    @ViewBuilder
    private var mainContent: some View {
        if smartViewModel.index.photos.isEmpty {
            emptyLibraryView
        } else if smartViewModel.filteredPhotos.isEmpty {
            emptyBucketOrFilterView
        } else {
            photoGrid
        }
    }

    private var photoGrid: some View {
        let photos = smartViewModel.filteredPhotos
        let urls = photos.map(\.url)
        let showAllBadges = smartViewModel.activeBucket == nil

        return ScrollView {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 156, maximum: 220), spacing: 14)],
                spacing: 16
            ) {
                ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                    SmartPhotoCardView(
                        photo: photo,
                        isSelected: smartViewModel.selectedFiles.contains(photo.url),
                        showAllCategoryBadges: showAllBadges,
                        metadata: appViewModel.getFileMetadata(url: photo.url),
                        onToggleSelection: { smartViewModel.toggleSelection(for: photo.url) },
                        onPreview: { appViewModel.toggleQuickLook(for: urls, at: index) },
                        onDelete: { requestDelete([photo.url]) }
                    )
                }
            }
            .padding(20)
            .padding(.bottom, smartViewModel.selectedFiles.isEmpty && !appViewModel.showUndoToast ? 24 : 84)
        }
        .focusable()
        .onDeleteCommand {
            if !smartViewModel.selectedFiles.isEmpty {
                requestDelete(Array(smartViewModel.selectedFiles))
            }
        }
    }

    private var emptyLibraryView: some View {
        VStack(spacing: 14) {
            Image(systemName: "photo.badge.checkmark")
                .font(.system(size: 52, weight: .light))
                .foregroundStyle(FrostTheme.Colors.success)
                .accessibilityHidden(true)

            Text("No Photos Analyzed")
                .font(.system(size: 20, weight: .semibold))

            Text("Choose another folder or check Skipped Items in the sidebar.")
                .font(.system(size: 13))
                .foregroundColor(.secondary)

            Button {
                appViewModel.reset()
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

    private var emptyBucketOrFilterView: some View {
        let info = emptyStateCopy

        return VStack(spacing: 14) {
            Image(systemName: info.icon)
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(info.tint)
                .symbolRenderingMode(.hierarchical)
                .accessibilityHidden(true)

            Text(info.title)
                .font(.system(size: 20, weight: .semibold))

            Text(info.subtitle)
                .font(.system(size: 13))
                .foregroundColor(.secondary)

            if smartViewModel.hasActiveSecondaryFilters {
                Button {
                    smartViewModel.clearSecondaryFilters()
                } label: {
                    Text("Reset Filters")
                        .font(.system(size: 14, weight: .semibold))
                        .padding(.horizontal, 22)
                        .padding(.vertical, 9)
                }
                .buttonStyle(.frostPrimary)
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyStateCopy: (icon: String, tint: Color, title: String, subtitle: String) {
        if smartViewModel.hasActiveSecondaryFilters {
            return (
                "line.3.horizontal.decrease.circle",
                .secondary,
                "No Matching Photos",
                "Try adjusting the People, Date, Size, or Search filter."
            )
        }
        switch smartViewModel.activeBucket {
        case .blurry:
            return ("checkmark.circle.fill", FrostTheme.Colors.success, "No Blurry Photos", "Everything looks sharp.")
        case .idPhoto:
            return ("checkmark.shield.fill", FrostTheme.Colors.success, "No ID Cards Found", "No passports, licenses, or ID cards were detected.")
        case .screenshot:
            return ("camera.viewfinder", .secondary, "No Screenshots", "No screenshots were found in this scan.")
        case .receiptDocument:
            return ("doc.text.viewfinder", .secondary, "No Receipts or Docs", "No receipts or document scans were detected.")
        case .handwrittenNote:
            return ("pencil.and.outline", .secondary, "No Handwritten Notes", "No notes or whiteboards were detected.")
        case .largeFile:
            return ("checkmark.circle.fill", FrostTheme.Colors.success, "No Large Files", "Nothing exceeds 10 MB.")
        case .none:
            return ("photo", .secondary, "No Photos", "Try starting a new scan.")
        }
    }

    // MARK: - Keyboard Shortcuts & Confirmation

    private var keyboardShortcuts: some View {
        Group {
            Button("") {
                guard !(NSApplication.shared.keyWindow?.firstResponder is NSTextView) else { return }
                let previewTargets = smartViewModel.selectedFiles.isEmpty
                    ? smartViewModel.filteredPhotos.map(\.url)
                    : Array(smartViewModel.selectedFiles)
                if !previewTargets.isEmpty {
                    appViewModel.toggleQuickLook(for: previewTargets)
                }
            }
            .keyboardShortcut(.space, modifiers: [])

            Button("") {
                guard !(NSApplication.shared.keyWindow?.firstResponder is NSTextView) else { return }
                smartViewModel.toggleSelectAllFiltered()
            }
            .keyboardShortcut("a", modifiers: .command)

            Button("") {
                isSearchFocused = true
            }
            .keyboardShortcut("f", modifiers: .command)

            Button("") {
                if !smartViewModel.selectedFiles.isEmpty {
                    smartViewModel.clearSelection()
                }
            }
            .keyboardShortcut(.escape, modifiers: [])
        }
        .opacity(0)
        .frame(width: 0, height: 0)
        .accessibilityHidden(true)
    }

    private var confirmationTitle: String {
        let count = pendingDeleteURLs.count
        let idCount = pendingDeleteURLs.filter {
            smartViewModel.photo(for: $0)?.matches(bucket: .idPhoto) == true
        }.count
        if idCount > 0 {
            return "Delete \(count) \(count == 1 ? "photo" : "photos") (includes \(idCount) ID \(idCount == 1 ? "card" : "cards"))?"
        }
        return "Move \(count) photos to Trash?"
    }

    private var confirmationMessage: String {
        if case .photosLibrary = smartViewModel.index.source {
            return "Selected items will be moved to the 'Recently Deleted' album in Apple Photos."
        }
        return "Selected files will be moved to macOS Trash and can be restored with Undo (⌘Z)."
    }

    private func requestDelete(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        if smartViewModel.needsConfirmation(for: urls) {
            pendingDeleteURLs = urls
            showDeleteConfirmation = true
        } else {
            appViewModel.deleteSmartCleanupURLs(urls)
        }
    }
}

private struct SidebarRow: View {
    let title: String
    let icon: String
    let tint: Color
    let count: Int
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovering = false
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(isSelected ? .white : tint)
                    .frame(width: 18)
                    .accessibilityHidden(true)

                Text(title)
                    .font(.system(size: 12.5, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? .white : .primary)
                    .lineLimit(1)

                Spacer(minLength: 4)

                Text("\(count)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(isSelected ? .white.opacity(0.9) : .secondary)
                    .monospacedDigit()
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(
                Group {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(FrostTheme.accentGradient)
                    } else if isHovering {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.06))
                    } else {
                        Color.clear
                    }
                }
            )
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
