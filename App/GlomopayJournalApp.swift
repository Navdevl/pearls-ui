import SwiftUI

@main
struct GlomopayJournalApp: App {
    @StateObject private var viewModel = DailyJournalViewModel()

    var body: some Scene {
        MenuBarExtra {
            DailyJournalPopoverView(viewModel: viewModel)
        } label: {
            Text(viewModel.menuBarTitle)
                .help(viewModel.menuBarTooltip)
        }
        .menuBarExtraStyle(.window)
    }
}
