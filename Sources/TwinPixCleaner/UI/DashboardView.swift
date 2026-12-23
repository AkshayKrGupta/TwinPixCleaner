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
                .frame(maxWidth: 400)

            VStack(spacing: 12) {
                HStack(spacing: 14) {
                    SourceTileButton(
                        title: "Folder",
                        subtitle: "Choose a folder or drive",
                        icon: AppConstants.Icons.folderPlus,
                        tint: FrostTheme.Colors.brand,
                        accessibilityHint: "Opens a folder picker to start scanning",
                        action: selectFolder
                    )

                    SourceTileButton(
                        title: "Apple Photos",
                        subtitle: "Scan your Photos library",
                        icon: AppConstants.Icons.photoCopies,
                        tint: FrostTheme.Colors.brandAlt,
                        accessibilityHint: "Starts scanning your Apple Photos library",
                        action: {
                            viewModel.startPhotosScanning()
                        }
                    )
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
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(
                    isTargeted ? FrostTheme.Colors.brand.opacity(0.75) : .clear,
                    style: StrokeStyle(lineWidth: 2, dash: [6, 4])
                )
        )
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

/// Equal-weight, Apple-inspired interactive source tile with clear resting contrast,
/// tinted SF Symbol badge, hover lift/accent ring, and tactile press feedback.
private struct SourceTileButton: View {
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color
    let accessibilityHint: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [tint.opacity(0.22), tint.opacity(0.10)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 44, height: 44)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(tint.opacity(0.25), lineWidth: 0.75)
                        )

                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(tint)
                        .symbolRenderingMode(.hierarchical)
                        .accessibilityHidden(true)
                }

                VStack(spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.primary)

                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(width: 192, height: 118)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(SourceTileButtonStyle(tint: tint))
        .accessibilityLabel(title)
        .accessibilityHint(accessibilityHint)
    }
}

private struct SourceTileButtonStyle: ButtonStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        SourceTileButtonBody(configuration: configuration, tint: tint)
    }
}

private struct SourceTileButtonBody: View {
    let configuration: ButtonStyle.Configuration
    let tint: Color
    @State private var isHovering = false
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var surfaceFill: Color {
        if configuration.isPressed {
            return tint.opacity(colorScheme == .dark ? 0.20 : 0.14)
        }
        if isHovering {
            return tint.opacity(colorScheme == .dark ? 0.14 : 0.09)
        }
        return colorScheme == .dark ? Color.white.opacity(0.06) : Color.white.opacity(0.68)
    }

    private var borderColor: Color {
        if configuration.isPressed {
            return tint.opacity(0.85)
        }
        if isHovering {
            return tint.opacity(0.60)
        }
        return colorScheme == .dark ? Color.white.opacity(0.14) : Color.black.opacity(0.08)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        configuration.label
            .background(shape.fill(surfaceFill))
            .overlay(
                shape.strokeBorder(borderColor, lineWidth: isHovering || configuration.isPressed ? 1.5 : 1)
            )
            .shadow(
                color: (isHovering || configuration.isPressed)
                    ? tint.opacity(colorScheme == .dark ? 0.28 : 0.18)
                    : Color.black.opacity(colorScheme == .dark ? 0.25 : 0.06),
                radius: configuration.isPressed ? 4 : (isHovering ? 12 : 5),
                y: configuration.isPressed ? 1 : (isHovering ? 5 : 2)
            )
            .offset(y: reduceMotion ? 0 : (isHovering && !configuration.isPressed ? -1.5 : 0))
            .scaleEffect(reduceMotion ? 1.0 : (configuration.isPressed ? 0.97 : 1.0))
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: isHovering)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
            .onHover { isHovering = $0 }
    }
}
