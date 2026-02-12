import SwiftUI

struct DailyJournalPopoverView: View {
    @ObservedObject var viewModel: DailyJournalViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header

            if viewModel.isSettingsPresented {
                settingsContent
            } else {
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(Color.red.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                VStack(alignment: .leading, spacing: 16) {
                    plannedSection
                    adhocSection
                    verdictSection
                }

                footer
            }
        }
        .padding(12)
        .frame(width: viewModel.isSettingsPresented ? 440 : 360)
        .help(viewModel.menuBarTooltip)
    }

    private var header: some View {
        if viewModel.isSettingsPresented {
            return AnyView(
                HStack {
                    Text("Settings")
                        .font(.headline)
                    Spacer()
                    Button("Close") {
                        viewModel.isSettingsPresented = false
                    }
                    .buttonStyle(.bordered)
                }
            )
        }

        return AnyView(
        HStack(spacing: 10) {
            Button {
                viewModel.shiftDate(days: -1)
            } label: {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(.borderless)

            DatePicker(
                "",
                selection: Binding(
                    get: { viewModel.selectedDate },
                    set: { viewModel.setSelectedDate($0) }
                ),
                displayedComponents: .date
            )
            .labelsHidden()

            Button {
                viewModel.shiftDate(days: 1)
            } label: {
                Image(systemName: "chevron.right")
            }
            .buttonStyle(.borderless)

            Spacer()

            Text(viewModel.menuBarTitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.secondary.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 6))

            Button {
                viewModel.openSettings()
            } label: {
                Image(systemName: "gearshape")
            }
            .buttonStyle(.borderless)
        }
        )
    }

    private var settingsContent: some View {
        SettingsSheetView(
            vaultPath: $viewModel.settingsDraftVaultPath,
            middayTime: $viewModel.settingsDraftMiddayTime,
            eveningTime: $viewModel.settingsDraftEveningTime,
            middayMessage: $viewModel.settingsDraftMiddayMessage,
            eveningMessage: $viewModel.settingsDraftEveningMessage,
            onBrowse: openFolderPicker,
            onReset: viewModel.resetSettingsDefaults,
            onSave: viewModel.applySettings,
            onCancel: { viewModel.isSettingsPresented = false },
            onTestMidday: viewModel.sendMiddayTestNotification,
            onTestEvening: viewModel.sendEveningTestNotification
        )
    }

    private var plannedSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Planned")
                .font(.headline)

            if viewModel.note.plannedItems.isEmpty {
                Text("No items yet")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(viewModel.note.plannedItems) { item in
                        Button {
                            viewModel.togglePlannedItem(id: item.id)
                        } label: {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: item.isDone ? "checkmark.square.fill" : "square")
                                    .foregroundStyle(item.isDone ? .green : .secondary)
                                Text(item.text)
                                    .strikethrough(item.isDone)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            HStack {
                TextField("Add planned item", text: $viewModel.plannedItemInput)
                    .textFieldStyle(.roundedBorder)

                Button {
                    viewModel.addPlannedItem()
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .help("Add planned item")
            }
        }
        .padding(10)
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var adhocSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Adhoc")
                .font(.headline)

            if viewModel.note.adhocItems.isEmpty {
                Text("No entries yet")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(viewModel.note.adhocItems.enumerated()), id: \.offset) { _, item in
                        Text("- \(item)")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }

            HStack {
                TextField("Add adhoc handler", text: $viewModel.adhocItemInput)
                    .textFieldStyle(.roundedBorder)

                Button("Add") {
                    viewModel.addAdhocItem()
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
            }
        }
        .padding(10)
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var verdictSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Verdict")
                .font(.headline)

            HStack {
                verdictButton(
                    title: "Good",
                    verdict: .good,
                    color: .green
                )

                verdictButton(
                    title: "Bad",
                    verdict: .bad,
                    color: .red
                )

                Button("Clear") {
                    viewModel.setVerdict(nil)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            HStack {
                TextField("Optional verdict note", text: $viewModel.verdictNoteInput)
                    .textFieldStyle(.roundedBorder)
                Button("Save note") {
                    viewModel.saveVerdictNote()
                }
            }
        }
        .padding(10)
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func verdictButton(
        title: String,
        verdict: Verdict,
        color: Color
    ) -> some View {
        let isSelected = viewModel.note.verdict == verdict

        return Button(title) {
            viewModel.setVerdict(verdict)
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(isSelected ? color : .primary)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(isSelected ? color.opacity(0.18) : Color.secondary.opacity(0.12))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isSelected ? color.opacity(0.5) : Color.secondary.opacity(0.18), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .buttonStyle(.plain)
        .help(isSelected ? "\(title) selected" : "Set verdict to \(title)")
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let lastSyncedAt = viewModel.lastSyncedAt {
                Text("Synced \(lastSyncedAt.formatted(date: .omitted, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func openFolderPicker() {
        #if canImport(AppKit)
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        panel.prompt = "Select"

        if panel.runModal() == .OK, let url = panel.url {
            viewModel.settingsDraftVaultPath = url.path
        }
        #endif
    }
}
