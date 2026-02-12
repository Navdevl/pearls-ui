import Combine
import Foundation

@MainActor
final class DailyJournalViewModel: ObservableObject {
    @Published private(set) var selectedDate: Date
    @Published private(set) var note: DailyNote
    @Published var plannedItemInput: String = ""
    @Published var adhocItemInput: String = ""
    @Published var verdictNoteInput: String = ""
    @Published var errorMessage: String?
    @Published var lastSyncedAt: Date?
    @Published var isSettingsPresented: Bool = false
    @Published var settingsDraftVaultPath: String
    @Published var settingsDraftMiddayTime: Date
    @Published var settingsDraftEveningTime: Date
    @Published var settingsDraftMiddayMessage: String
    @Published var settingsDraftEveningMessage: String

    private let settings: AppSettings
    private let repository: NoteRepository
    private let notificationScheduler: NotificationScheduler

    private var watchToken: Cancellable?
    private var pendingReload: DispatchWorkItem?
    private var watchedFileURL: URL?

    init(
        settings: AppSettings = AppSettings(),
        repository: NoteRepository? = nil,
        notificationScheduler: NotificationScheduler = .shared
    ) {
        self.settings = settings
        self.repository = repository ?? LocalNoteRepository(settings: settings)
        self.notificationScheduler = notificationScheduler

        let today = Calendar.current.startOfDay(for: Date())
        self.selectedDate = today
        self.note = DailyNote.empty(date: today)
        self.settingsDraftVaultPath = settings.vaultPath
        self.settingsDraftMiddayTime = Self.timeForToday(
            hour: settings.middayReminderHour,
            minute: settings.middayReminderMinute
        )
        self.settingsDraftEveningTime = Self.timeForToday(
            hour: settings.eveningReminderHour,
            minute: settings.eveningReminderMinute
        )
        self.settingsDraftMiddayMessage = settings.middayReminderMessage
        self.settingsDraftEveningMessage = settings.eveningReminderMessage

        notificationScheduler.configureAndScheduleDailyCheckIns(using: settings)
        loadCurrentDate(shouldBindWatcher: true)
    }

    var menuBarTitle: String {
        let total = note.plannedItems.count
        let done = note.plannedItems.filter(\.isDone).count
        return "\(done)/\(total)"
    }

    var menuBarTooltip: String {
        let total = note.plannedItems.count
        let done = note.plannedItems.filter(\.isDone).count
        let percentage = total == 0 ? 0 : Int((Double(done) / Double(total)) * 100)
        return "\(DateFormatter.noteFormatter.string(from: selectedDate)): \(done)/\(total) (\(percentage)%)"
    }

    func setSelectedDate(_ date: Date) {
        let normalized = Calendar.current.startOfDay(for: date)
        guard normalized != selectedDate else { return }

        selectedDate = normalized
        loadCurrentDate(shouldBindWatcher: true)
    }

    func shiftDate(days: Int) {
        guard let shifted = Calendar.current.date(byAdding: .day, value: days, to: selectedDate) else { return }
        setSelectedDate(shifted)
    }

    func togglePlannedItem(id: UUID) {
        guard let index = note.plannedItems.firstIndex(where: { $0.id == id }) else { return }
        note.plannedItems[index].isDone.toggle()
        persistCurrentNote()
    }

    func addPlannedItem() {
        let text = plannedItemInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        note.plannedItems.append(PlannedItem(text: text, isDone: false))
        plannedItemInput = ""
        persistCurrentNote()
    }

    func addAdhocItem() {
        let text = adhocItemInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        note.adhocItems.append(text)
        adhocItemInput = ""
        persistCurrentNote()
    }

    func setVerdict(_ verdict: Verdict?) {
        note.verdict = verdict

        if verdict == nil {
            let fallback = verdictNoteInput.trimmingCharacters(in: .whitespacesAndNewlines)
            note.verdictNote = nil
            note.rawVerdictText = fallback.isEmpty ? nil : fallback
        } else {
            note.rawVerdictText = nil
            let cleaned = verdictNoteInput.trimmingCharacters(in: .whitespacesAndNewlines)
            note.verdictNote = cleaned.isEmpty ? nil : cleaned
        }

        persistCurrentNote()
    }

    func saveVerdictNote() {
        let cleaned = verdictNoteInput.trimmingCharacters(in: .whitespacesAndNewlines)

        if note.verdict == nil {
            note.rawVerdictText = cleaned.isEmpty ? nil : cleaned
            note.verdictNote = nil
        } else {
            note.rawVerdictText = nil
            note.verdictNote = cleaned.isEmpty ? nil : cleaned
        }

        persistCurrentNote()
    }

    func openSettings() {
        settingsDraftVaultPath = settings.vaultPath
        settingsDraftMiddayTime = Self.timeForToday(
            hour: settings.middayReminderHour,
            minute: settings.middayReminderMinute
        )
        settingsDraftEveningTime = Self.timeForToday(
            hour: settings.eveningReminderHour,
            minute: settings.eveningReminderMinute
        )
        settingsDraftMiddayMessage = settings.middayReminderMessage
        settingsDraftEveningMessage = settings.eveningReminderMessage
        isSettingsPresented = true
    }

    func applySettings() {
        let cleaned = settingsDraftVaultPath.trimmingCharacters(in: .whitespacesAndNewlines)
        settings.vaultPath = cleaned.isEmpty ? AppSettings.defaultVaultPath : cleaned

        let middayComponents = Self.hourMinute(from: settingsDraftMiddayTime)
        settings.middayReminderHour = middayComponents.hour
        settings.middayReminderMinute = middayComponents.minute

        let eveningComponents = Self.hourMinute(from: settingsDraftEveningTime)
        settings.eveningReminderHour = eveningComponents.hour
        settings.eveningReminderMinute = eveningComponents.minute

        let middayMessage = settingsDraftMiddayMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        settings.middayReminderMessage = middayMessage.isEmpty ? AppSettings.defaultMiddayReminderMessage : middayMessage

        let eveningMessage = settingsDraftEveningMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        settings.eveningReminderMessage = eveningMessage.isEmpty ? AppSettings.defaultEveningReminderMessage : eveningMessage

        settingsDraftVaultPath = settings.vaultPath
        settingsDraftMiddayTime = Self.timeForToday(
            hour: settings.middayReminderHour,
            minute: settings.middayReminderMinute
        )
        settingsDraftEveningTime = Self.timeForToday(
            hour: settings.eveningReminderHour,
            minute: settings.eveningReminderMinute
        )
        settingsDraftMiddayMessage = settings.middayReminderMessage
        settingsDraftEveningMessage = settings.eveningReminderMessage

        notificationScheduler.configureAndScheduleDailyCheckIns(using: settings)
        isSettingsPresented = false
        loadCurrentDate(shouldBindWatcher: true)
    }

    func resetSettingsDefaults() {
        settingsDraftVaultPath = AppSettings.defaultVaultPath
        settingsDraftMiddayTime = Self.timeForToday(
            hour: AppSettings.defaultMiddayReminderHour,
            minute: AppSettings.defaultMiddayReminderMinute
        )
        settingsDraftEveningTime = Self.timeForToday(
            hour: AppSettings.defaultEveningReminderHour,
            minute: AppSettings.defaultEveningReminderMinute
        )
        settingsDraftMiddayMessage = AppSettings.defaultMiddayReminderMessage
        settingsDraftEveningMessage = AppSettings.defaultEveningReminderMessage
    }

    func sendMiddayTestNotification() {
        let body = Self.sanitizedMessage(
            settingsDraftMiddayMessage,
            defaultValue: AppSettings.defaultMiddayReminderMessage
        )
        notificationScheduler.sendImmediateTestNotification(
            title: "Midday check-in (test)",
            body: body
        )
    }

    func sendEveningTestNotification() {
        let body = Self.sanitizedMessage(
            settingsDraftEveningMessage,
            defaultValue: AppSettings.defaultEveningReminderMessage
        )
        notificationScheduler.sendImmediateTestNotification(
            title: "Wrap-up check-in (test)",
            body: body
        )
    }

    private func persistCurrentNote() {
        note.date = selectedDate

        do {
            try repository.save(note: note)
            errorMessage = nil
            lastSyncedAt = Date()
            loadCurrentDate(shouldBindWatcher: true)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func loadCurrentDate(shouldBindWatcher: Bool) {
        do {
            let fileURL = try repository.ensureFileExists(for: selectedDate)
            let loaded = try repository.load(date: selectedDate)

            note = loaded
            note.date = selectedDate
            verdictNoteInput = loaded.verdictNote ?? loaded.rawVerdictText ?? ""
            errorMessage = nil
            lastSyncedAt = Date()

            if shouldBindWatcher {
                bindWatcher(for: fileURL)
            }
        } catch {
            errorMessage = error.localizedDescription
            note = DailyNote.empty(date: selectedDate)
        }
    }

    private func bindWatcher(for fileURL: URL) {
        if watchedFileURL == fileURL, watchToken != nil {
            return
        }

        watchToken = nil
        watchedFileURL = fileURL

        do {
            watchToken = try repository.watch(fileURL: fileURL) { [weak self] in
                Task { @MainActor in
                    self?.scheduleReloadFromDisk()
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func scheduleReloadFromDisk() {
        pendingReload?.cancel()

        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            Task { @MainActor in
                self.loadCurrentDate(shouldBindWatcher: true)
            }
        }

        pendingReload = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: work)
    }

    private static func timeForToday(hour: Int, minute: Int) -> Date {
        var components = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        components.hour = min(max(hour, 0), 23)
        components.minute = min(max(minute, 0), 59)
        return Calendar.current.date(from: components) ?? Date()
    }

    private static func hourMinute(from date: Date) -> (hour: Int, minute: Int) {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (components.hour ?? 0, components.minute ?? 0)
    }

    private static func sanitizedMessage(_ raw: String, defaultValue: String) -> String {
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? defaultValue : cleaned
    }
}
