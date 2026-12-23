import SwiftUI

struct MenuCommands: Commands {
    @ObservedObject var viewModel: AppViewModel
    
    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button(AppConstants.Strings.newScan) {
                viewModel.reset()
            }
            .keyboardShortcut("n", modifiers: .command)
            .disabled(viewModel.isScanning)
        }

        CommandGroup(replacing: .undoRedo) {
            Button(AppConstants.Strings.undoDelete) {
                viewModel.undoLastDeletion()
            }
            .keyboardShortcut("z", modifiers: .command)
            .disabled(!viewModel.canUndo)
        }

        CommandGroup(replacing: .help) {
            Button("TwinPixCleaner Help") {
                viewModel.showUserGuide = true
            }
            .keyboardShortcut("?", modifiers: .command)

            Divider()

            Button("Clear Similarity Cache") {
                FeaturePrintEngine.clearCache()
            }

            Button("Clear Smart Cleanup Cache") {
                SmartIndexCache.clearCache()
            }
        }

        CommandGroup(replacing: .appInfo) {
            Button("About TwinPixCleaner") {
                let info = Bundle.main.infoDictionary
                let version = info?["CFBundleShortVersionString"] as? String ?? AppConstants.Strings.appVersion
                let build = info?["CFBundleVersion"] as? String ?? AppConstants.Strings.appBuild
                NSApplication.shared.orderFrontStandardAboutPanel(
                    options: [
                        .applicationName: AppConstants.Strings.appName,
                        .applicationVersion: version,
                        .version: "Build \(build)",
                        .credits: NSAttributedString(string: "Developed by \(AppConstants.Strings.developerName)\n\(AppConstants.Strings.aboutDescription)")
                    ]
                )
            }
        }
    }
}
