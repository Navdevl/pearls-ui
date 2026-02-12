import SwiftUI

@main
struct DailyJournalApp: App {
    @StateObject private var viewModel = DailyJournalViewModel()

    init() {
        setApplicationIconIfAvailable()
    }

    var body: some Scene {
        MenuBarExtra {
            DailyJournalPopoverView(viewModel: viewModel)
        } label: {
            Text(viewModel.menuBarTitle)
                .help(viewModel.menuBarTooltip)
        }
        .menuBarExtraStyle(.window)
    }

    private func setApplicationIconIfAvailable() {
        #if canImport(AppKit)
        guard
            let iconURL = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
            let icon = NSImage(contentsOf: iconURL)
        else {
            return
        }
        NSApplication.shared.applicationIconImage = icon
        #endif
    }
}
