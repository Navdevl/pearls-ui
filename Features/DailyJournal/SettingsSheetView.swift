import SwiftUI

struct SettingsSheetView: View {
    @Binding var vaultPath: String
    @Binding var middayTime: Date
    @Binding var eveningTime: Date
    @Binding var middayMessage: String
    @Binding var eveningMessage: String

    let onBrowse: () -> Void
    let onReset: () -> Void
    let onSave: () -> Void
    let onCancel: () -> Void
    let onTestMidday: () -> Void
    let onTestEvening: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Vault folder path")
                .font(.subheadline)

            HStack(spacing: 8) {
                TextField("Vault Path", text: $vaultPath)
                    .textFieldStyle(.roundedBorder)

                Button("Browse...", action: onBrowse)
            }

            Text("Daily reminders")
                .font(.subheadline)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Midday time")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    DatePicker(
                        "",
                        selection: $middayTime,
                        displayedComponents: .hourAndMinute
                    )
                    .labelsHidden()
                    .datePickerStyle(.compact)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Evening time")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    DatePicker(
                        "",
                        selection: $eveningTime,
                        displayedComponents: .hourAndMinute
                    )
                    .labelsHidden()
                    .datePickerStyle(.compact)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Midday reminder text")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField("Midday message", text: $middayMessage)
                    .textFieldStyle(.roundedBorder)
                HStack {
                    Spacer()
                    Button("Test Midday Notification", action: onTestMidday)
                        .buttonStyle(.bordered)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Evening reminder text")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField("Evening message", text: $eveningMessage)
                    .textFieldStyle(.roundedBorder)
                HStack {
                    Spacer()
                    Button("Test Evening Notification", action: onTestEvening)
                        .buttonStyle(.bordered)
                }
            }

            HStack {
                Button("Reset defaults", action: onReset)
                Spacer()
                Button("Cancel", action: onCancel)
                Button("Save", action: onSave)
            }
        }
    }
}
