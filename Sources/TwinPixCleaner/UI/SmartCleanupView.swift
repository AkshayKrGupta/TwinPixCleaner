import SwiftUI

struct SmartCleanupView: View {
    @ObservedObject var appViewModel: AppViewModel
    @ObservedObject var smartViewModel: SmartCleanupViewModel
    @State private var pendingDeleteURLs: [URL] = []
    @State private var showDeleteConfirmation = false

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                if appViewModel.lastScanSkippedCount > 0 {
                    skippedFilesBanner
                }

                headerBar

                if smartViewModel.index.photos.isEmpty {
                    emptyLibraryView
                } else if smartViewModel.filteredPhotos.isEmpty {
                    emptyFilterView
                } else {
                    photoGrid
                }

                footerBar
            }

            if appViewModel.showUndoToast {
                VStack {
                    Spacer()
                    undoToast
                        .padding(.bottom, 64)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.25), value: appViewModel.showUndoToast)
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

    private var confirmationTitle: String {
        let count = pendingDeleteURLs.count
        let idCount = pendingDeleteURLs.filter {
            smartViewModel.photo(for: $0)?.matches(bucket: .idPhoto) == true
        }.count
        if idCount > 0 {
            return "Delete \(count) \(count == 1 ? "photo" : "photos") (includes \(idCount) ID \(idCount == 1 ? "photo" : "photos"))?"
        }
        return "Move \(count) photos to Trash?"
    }

    private var confirmationMessage: String {
        if case .photosLibrary = smartViewModel.index.source {
            return "Selected items will be moved to the 'Recently Deleted' album in Apple Photos."
        }
        return "Selected files will be moved to macOS Trash and can be restored with Undo (⌘Z)."
    }

    // MARK: - Banners & Toast

    private var skippedFilesBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "info.circle.fill")
                .foregroundColor(FrostTheme.Colors.brand)
            Text("\(appViewModel.lastScanSkippedCount) \(appViewModel.lastScanSkippedCount == 1 ? "item" : "items") skipped during scan (iCloud / non-photo items)")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.secondary)
            Spacer()
            Button {
                appViewModel.showSkippedFilesSheet = true
            } label: {
                HStack(spacing: 4) {
                    Text("View Details")
                    Image(systemName: "arrow.up.right.square")
                }
                .font(.system(size: 11, weight: .semibold))
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }

    private var undoToast: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(FrostTheme.Colors.success)
            if appViewModel.lastDeletionWasPhotos {
                Text("Moved \(appViewModel.lastDeletionCount) \(appViewModel.lastDeletionCount == 1 ? "item" : "items") to Recently Deleted")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white)
            } else {
                Text("Moved \(appViewModel.lastDeletionCount) \(appViewModel.lastDeletionCount == 1 ? "file" : "files") to Trash")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white)
                Button("Undo") {
                    appViewModel.undoLastBatch()
                }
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
        .shadow(color: .black.opacity(0.3), radius: 8, y: 2)
    }

    // MARK: - Header & Filters

    private var headerBar: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                if let iconImage = loadAppIcon() {
                    Image(nsImage: iconImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 44, height: 44)
                        .shadow(radius: 2)
                } else {
                    Image(systemName: "sparkles.rectangle.stack")
                        .font(.system(size: 26, weight: .medium))
                        .foregroundStyle(FrostTheme.accentGradient)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(AppConstants.Strings.appName)
                        .font(.system(size: 22, weight: .semibold))
                    Text("Smart Cleanup")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }

                Spacer()

                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .accessibilityHidden(true)
                    TextField("Search filename…", text: $smartViewModel.searchQuery)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12))
                        .frame(width: 150)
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
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.primary.opacity(0.06))
                .cornerRadius(8)
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.white.opacity(0.2), lineWidth: 0.5))

                Picker("Sort", selection: $smartViewModel.sortOption) {
                    ForEach(SmartSortOption.allCases) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .pickerStyle(.menu)
                .frame(width: 140)

                if !smartViewModel.selectedFiles.isEmpty {
                    Button("Clear") {
                        smartViewModel.clearSelection()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)

                    Button {
                        requestDelete(Array(smartViewModel.selectedFiles))
                    } label: {
                        Label("\(AppConstants.Strings.deleteSelected) \(smartViewModel.selectedFiles.count)", systemImage: AppConstants.Icons.trash)
                            .font(.system(size: 13, weight: .medium))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                    }
                    .buttonStyle(.frostPrimary)
                }

                Button(AppConstants.Strings.newScan) {
                    appViewModel.reset()
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            Divider()

            bucketChipBar

            Divider()

            peopleChipBar

            Divider()

            DateAndSizeFilterBar(
                criteria: $smartViewModel.filterCriteria,
                summaryText: "\(smartViewModel.filteredPhotos.count) photos • \(ByteCountFormatter.string(fromByteCount: smartViewModel.totalFilteredBytes, countStyle: .file))"
            )

            Divider()

            summaryStrip

            Divider()
        }
        .background(.ultraThinMaterial)
    }

    private var bucketChipBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(
                    title: "All",
                    icon: "square.grid.2x2",
                    count: smartViewModel.index.photos.count,
                    isSelected: smartViewModel.selectedBuckets.isEmpty
                ) {
                    smartViewModel.selectedBuckets.removeAll()
                }

                ForEach(CleanupBucket.allCases) { bucket in
                    FilterChip(
                        title: bucket.displayName,
                        icon: bucket.icon,
                        count: smartViewModel.bucketCount(for: bucket),
                        isSelected: smartViewModel.selectedBuckets.contains(bucket)
                    ) {
                        smartViewModel.toggleBucket(bucket)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 9)
        }
    }

    private var peopleChipBar: some View {
        HStack(spacing: 8) {
            Text("People")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.secondary)

            ForEach(PeopleFilter.allCases) { filter in
                FilterChip(
                    title: filter.rawValue,
                    icon: filter.icon,
                    count: smartViewModel.peopleCount(for: filter),
                    isSelected: smartViewModel.peopleFilter == filter
                ) {
                    smartViewModel.peopleFilter = filter
                }
            }

            Spacer()

            if smartViewModel.hasActiveFilters {
                Button("Reset All Filters") {
                    smartViewModel.clearAllFilters()
                }
                .buttonStyle(.borderless)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(FrostTheme.Colors.brand)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private var summaryStrip: some View {
        HStack(spacing: 24) {
            HStack(spacing: 6) {
                Image(systemName: "photo.on.rectangle")
                    .foregroundStyle(FrostTheme.Colors.brand)
                Text("\(smartViewModel.filteredPhotos.count) matching")
                    .font(.system(size: 12, weight: .medium))
            }

            if !smartViewModel.selectedFiles.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.down.circle.fill")
                        .foregroundStyle(FrostTheme.Colors.success)
                    Text("\(ByteCountFormatter.string(fromByteCount: smartViewModel.selectedBytes, countStyle: .file)) selected to free")
                        .font(.system(size: 12, weight: .medium))
                }
            }

            if smartViewModel.selectedIDPhotoCount > 0 {
                HStack(spacing: 5) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(FrostTheme.Colors.warning)
                    Text("\(smartViewModel.selectedIDPhotoCount) ID \(smartViewModel.selectedIDPhotoCount == 1 ? "photo" : "photos") selected")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(FrostTheme.Colors.warning)
                }
            }

            Spacer()

            Button {
                smartViewModel.selectAllFiltered()
            } label: {
                Label("Select All Filtered", systemImage: AppConstants.Icons.checkmarkCircle)
                    .font(.system(size: 12, weight: .medium))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
            }
            .buttonStyle(.frostPrimary)
            .disabled(smartViewModel.filteredPhotos.isEmpty)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    // MARK: - Grid & Empty States

    private var photoGrid: some View {
        let photos = smartViewModel.filteredPhotos
        let urls = photos.map(\.url)

        return ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), spacing: 12)], spacing: 12) {
                ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                    SmartPhotoCardView(
                        photo: photo,
                        isSelected: smartViewModel.selectedFiles.contains(photo.url),
                        metadata: appViewModel.getFileMetadata(url: photo.url),
                        onToggleSelection: { smartViewModel.toggleSelection(for: photo.url) },
                        onDelete: { requestDelete([photo.url]) },
                        onPreview: { appViewModel.toggleQuickLook(for: urls, at: index) }
                    )
                }
            }
            .padding(20)
            .padding(.bottom, 40)
        }
        .focusable()
        .onDeleteCommand {
            if !smartViewModel.selectedFiles.isEmpty {
                requestDelete(Array(smartViewModel.selectedFiles))
            }
        }
    }

    private var emptyLibraryView: some View {
        VStack(spacing: 16) {
            Image(systemName: "photo.badge.checkmark")
                .font(.system(size: 56, weight: .light))
                .foregroundStyle(FrostTheme.Colors.success)
                .accessibilityHidden(true)

            Text("No Photos Analyzed")
                .font(.system(size: 22, weight: .semibold))

            Text("Choose another folder or check skipped items above.")
                .font(.system(size: 13))
                .foregroundColor(.secondary)

            Button(AppConstants.Strings.newScan) {
                appViewModel.reset()
            }
            .buttonStyle(.frostPrimary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyFilterView: some View {
        VStack(spacing: 16) {
            Image(systemName: "line.3.horizontal.decrease.circle")
                .font(.system(size: 48, weight: .light))
                .foregroundColor(.secondary)
                .accessibilityHidden(true)

            Text("No photos match these filters")
                .font(.system(size: 20, weight: .semibold))

            Text("Try clearing a category, people, date, or size filter.")
                .font(.system(size: 13))
                .foregroundColor(.secondary)

            Button("Reset All Filters") {
                smartViewModel.clearAllFilters()
            }
            .buttonStyle(.frostPrimary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var footerBar: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 16) {
                Button("") {
                    // Don't hijack Spacebar while the user is typing in the search field.
                    guard !(NSApplication.shared.keyWindow?.firstResponder is NSTextView) else { return }
                    let previewTargets = smartViewModel.selectedFiles.isEmpty
                        ? smartViewModel.filteredPhotos.map(\.url)
                        : Array(smartViewModel.selectedFiles)
                    if !previewTargets.isEmpty {
                        appViewModel.toggleQuickLook(for: previewTargets)
                    }
                }
                .keyboardShortcut(.space, modifiers: [])
                .opacity(0)
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)

                ThemeToggle()
                    .controlSize(.mini)
                    .frame(width: 150)

                Spacer()

                if !smartViewModel.selectedFiles.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(FrostTheme.Colors.brand)
                        Text("\(smartViewModel.selectedFiles.count) selected")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial)
        }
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

private struct FilterChip: View {
    let title: String
    let icon: String
    let count: Int
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .medium))
                    .accessibilityHidden(true)
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                Text("\(count)")
                    .font(.system(size: 10, weight: .semibold))
                    .monospacedDigit()
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(isSelected ? Color.white.opacity(0.25) : Color.primary.opacity(0.08))
                    .clipShape(Capsule())
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 5)
            .foregroundColor(isSelected ? .white : .primary)
            .background(
                Group {
                    if isSelected {
                        FrostTheme.accentGradient
                    } else {
                        Color.primary.opacity(0.06)
                    }
                }
            )
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(isSelected ? .clear : .white.opacity(0.2), lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
