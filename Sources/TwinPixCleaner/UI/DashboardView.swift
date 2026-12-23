import SwiftUI

struct DashboardView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var isTargeted = false

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 24) {
                    Spacer(minLength: 12)
                    logoSection
                    actionCard
                    Spacer(minLength: 16)
                    footerSection
                }
                .padding()
                // Fill viewport when tall (footer pinned to bottom); scroll when short.
                .frame(maxWidth: .infinity, minHeight: geo.size.height)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(isTargeted ? Color.accentColor.opacity(0.1) : Color.clear)
        .onDrop(of: [.fileURL], isTargeted: $isTargeted) { providers in
            guard let provider = providers.first else { return false }
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                guard let url = url else { return }
                DispatchQueue.main.async {
                    if url.hasDirectoryPath {
                        viewModel.startScanning(directory: url)
                    } else {
                        viewModel.appError = .notAFolder(url)
                    }
                }
            }
            return true
        }
    }

    private var logoSection: some View {
        VStack(spacing: 12) {
            if let iconImage = loadAppIcon() {
                Image(nsImage: iconImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 96, height: 96)
                    .shadow(radius: 8)
                    .accessibilityHidden(true)
            } else {
                Image(systemName: AppConstants.Icons.appIcon)
                    .font(.system(size: 72))
                    .foregroundStyle(FrostTheme.accentGradient)
                    .accessibilityHidden(true)
            }

            Text(AppConstants.Strings.appName)
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundStyle(FrostTheme.accentGradient)

            Text(AppConstants.Strings.aboutDescription)
                .font(.title3)
                .foregroundColor(.secondary)
        }
    }

    private enum DashboardMode: String, CaseIterable, Identifiable {
        case exact = "Exact Match"
        case similar = "Visual Similar"
        case smartCleanup = "Smart Cleanup"
        var id: String { rawValue }
    }

    private var selectedDashboardMode: Binding<DashboardMode> {
        Binding(
            get: {
                if viewModel.scanKind == .smartCleanup {
                    return .smartCleanup
                }
                return viewModel.scanMode == .similar ? .similar : .exact
            },
            set: { newValue in
                switch newValue {
                case .exact:
                    viewModel.scanKind = .duplicates
                    viewModel.scanMode = .exact
                case .similar:
                    viewModel.scanKind = .duplicates
                    viewModel.scanMode = .similar
                case .smartCleanup:
                    viewModel.scanKind = .smartCleanup
                }
            }
        )
    }

    private var actionCard: some View {
        VStack(spacing: 20) {
            scanModeSection

            Divider()
                .frame(maxWidth: 380)

            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    Button(action: selectFolder) {
                        Label("Select Folder", systemImage: AppConstants.Icons.folderPlus)
                            .font(.headline)
                            .padding(.vertical, 11)
                            .padding(.horizontal, 18)
                            .frame(minWidth: 185)
                    }
                    .buttonStyle(.frostPrimary)

                    Button(action: {
                        viewModel.startPhotosScanning()
                    }) {
                        Label("Apple Photos", systemImage: AppConstants.Icons.photoCopies)
                            .font(.headline)
                            .padding(.vertical, 11)
                            .padding(.horizontal, 18)
                            .frame(minWidth: 185)
                    }
                    .buttonStyle(.frostSecondary)
                }

                Text("or drag & drop a folder anywhere")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.top, 2)
            }
        }
        .padding(.vertical, 26)
        .padding(.horizontal, 36)
        .frostCard(cornerRadius: 24)
    }

    private var scanModeSection: some View {
        VStack(spacing: 12) {
            Picker("Scan Mode", selection: selectedDashboardMode) {
                ForEach(DashboardMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 390)

            // Fixed-height single-line description so the card never jumps when switching modes.
            HStack(spacing: 6) {
                Image(systemName: helperIconName)
                    .foregroundColor(helperIconColor)
                    .font(.system(size: 13, weight: .medium))
                    .accessibilityHidden(true)

                Text(helperDescription)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            .frame(height: 20)
            .accessibilityElement(children: .combine)
        }
    }

    private var helperDescription: String {
        switch selectedDashboardMode.wrappedValue {
        case .exact:
            return "Fast SHA-256 hashing for bit-for-bit identical files."
        case .similar:
            return "Finds visually similar shots & keeps the sharpest face."
        case .smartCleanup:
            return "Finds screenshots, receipts, notes, ID cards, blurry & large files."
        }
    }

    private var helperIconName: String {
        switch selectedDashboardMode.wrappedValue {
        case .exact: return "bolt.fill"
        case .similar: return "sparkles"
        case .smartCleanup: return "sparkles.rectangle.stack"
        }
    }

    private var helperIconColor: Color {
        switch selectedDashboardMode.wrappedValue {
        case .exact: return FrostTheme.Colors.success
        case .similar: return FrostTheme.Colors.brand
        case .smartCleanup: return FrostTheme.Colors.brandAlt
        }
    }

    private var footerSection: some View {
        VStack(spacing: 16) {
            HStack(spacing: 20) {
                ThemeToggle()
                    .frame(width: 120)
                    .controlSize(.small)

                Button(action: {
                    viewModel.showUserGuide = true
                }) {
                    Label(AppConstants.Strings.userGuide, systemImage: "book.fill")
                }
                .buttonStyle(.link)
                .controlSize(.small)
            }

            VStack(spacing: 4) {
                Text("© 2026 TwinPixCleaner v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? AppConstants.Strings.appVersion) • Made with ❤️ for macOS")
                    .font(.caption2)
                    .foregroundColor(.secondary)

                HStack(spacing: 4) {
                    Text("Developed by")
                        .font(.caption2)
                        .foregroundColor(.secondary)

                    Button(action: {
                        if let url = URL(string: AppConstants.Strings.websiteURL) {
                            NSWorkspace.shared.open(url)
                        }
                    }) {
                        Text(AppConstants.Strings.developerName)
                            .font(.caption2)
                            .foregroundColor(FrostTheme.Colors.brand)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(20)
        .frostCard(cornerRadius: 20)
    }

    func selectFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK {
            if let url = panel.url {
                viewModel.startScanning(directory: url)
            }
        }
    }
}
