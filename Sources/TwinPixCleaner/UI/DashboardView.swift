import SwiftUI

struct DashboardView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var isTargeted = false

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 16) {
                    logoSection
                    aboutSection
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

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            FeatureBullet(text: "Find exact duplicates & visually similar photos with face-quality selection")
            FeatureBullet(text: "Smart Cleanup buckets: screenshots, receipts, notes, IDs, blurry & large files")
            FeatureBullet(text: "Filter by people, date, and size — safe deletion to Trash with Undo")
        }
        .padding(20)
        .frostCard(cornerRadius: 20)
    }

    private var actionCard: some View {
        VStack(spacing: 20) {
            scanModeSection

            Divider()
                .frame(width: 260)

            VStack(spacing: 12) {
                Button(action: selectFolder) {
                    Label(AppConstants.Strings.selectFolder, systemImage: AppConstants.Icons.folderPlus)
                        .font(.headline)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 16)
                        .frame(width: 280)
                }
                .buttonStyle(.frostPrimary)

                Button(action: {
                    viewModel.startPhotosScanning()
                }) {
                    Label("Scan Apple Photos", systemImage: AppConstants.Icons.photoCopies)
                        .font(.headline)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 16)
                        .frame(width: 280)
                }
                .buttonStyle(.frostPrimary)

                Text(AppConstants.Strings.dragDropPrompt)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.top, 4)
            }
        }
        .padding(.vertical, 20)
        .padding(.horizontal, 32)
        .frostCard(cornerRadius: 24)
    }

    private var scanModeSection: some View {
        VStack(spacing: 12) {
            Picker("Workflow", selection: $viewModel.scanKind) {
                Text("Duplicate Cleanup").tag(ScanKind.duplicates)
                Text("Smart Cleanup").tag(ScanKind.smartCleanup)
            }
            .pickerStyle(.segmented)
            .frame(width: 300)

            if viewModel.scanKind == .duplicates {
                Picker("Scan Mode", selection: $viewModel.scanMode) {
                    ForEach(ScanMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 300)
            }

            // Fixed-height helper text so the layout doesn't jump when switching workflows.
            HStack(spacing: 8) {
                Image(systemName: helperIconName)
                    .foregroundColor(helperIconColor)
                    .font(.system(size: 14))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    if viewModel.scanKind == .smartCleanup {
                        Text("Find screenshots, receipts, notes, IDs,")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("blurry shots, large files, and people.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else if viewModel.scanMode == .similar {
                        Text("Finds visually similar images using AI.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("Face quality picks the sharpest copy.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        Text("Finds identical files using fast hashing.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("100% accurate and reliable.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .frame(height: 32, alignment: .leading)
                .accessibilityElement(children: .combine)

                Spacer()
            }
            .padding(.horizontal, 16)
            .frame(width: 300)
        }
    }

    private var helperIconName: String {
        if viewModel.scanKind == .smartCleanup { return "sparkles.rectangle.stack" }
        return viewModel.scanMode == .similar ? "sparkles" : "bolt.fill"
    }

    private var helperIconColor: Color {
        if viewModel.scanKind == .smartCleanup { return FrostTheme.Colors.brandAlt }
        return viewModel.scanMode == .similar ? FrostTheme.Colors.brand : FrostTheme.Colors.success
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

/// A checkmark + text row, used by `aboutSection` to list app capabilities.
private struct FeatureBullet: View {
    let text: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(FrostTheme.Colors.success)
                .accessibilityHidden(true)
            Text(text)
                .font(.body)
        }
    }
}
