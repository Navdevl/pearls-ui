import Foundation

protocol AppSettingsStore {
    var vaultPath: String { get set }
    func resetVaultPath()
}

final class AppSettings: AppSettingsStore, ObservableObject, ReminderSettingsProvider {
    static let defaultVaultPath = "/Users/naveenhonestraj/Personal/pearls/10-Work/Glomopay"
    static let defaultMiddayReminderHour = 12
    static let defaultMiddayReminderMinute = 0
    static let defaultEveningReminderHour = 17
    static let defaultEveningReminderMinute = 0
    static let defaultMiddayReminderMessage = "Update planned items and capture adhoc work."
    static let defaultEveningReminderMessage = "Mark final progress and set today's verdict."

    private enum Keys {
        static let vaultPath = "vaultPath"
        static let middayReminderHour = "middayReminderHour"
        static let middayReminderMinute = "middayReminderMinute"
        static let eveningReminderHour = "eveningReminderHour"
        static let eveningReminderMinute = "eveningReminderMinute"
        static let middayReminderMessage = "middayReminderMessage"
        static let eveningReminderMessage = "eveningReminderMessage"
    }

    private let defaults: UserDefaults

    @Published var vaultPath: String {
        didSet {
            defaults.set(vaultPath, forKey: Keys.vaultPath)
        }
    }
    @Published var middayReminderHour: Int {
        didSet {
            defaults.set(middayReminderHour, forKey: Keys.middayReminderHour)
        }
    }
    @Published var middayReminderMinute: Int {
        didSet {
            defaults.set(middayReminderMinute, forKey: Keys.middayReminderMinute)
        }
    }
    @Published var eveningReminderHour: Int {
        didSet {
            defaults.set(eveningReminderHour, forKey: Keys.eveningReminderHour)
        }
    }
    @Published var eveningReminderMinute: Int {
        didSet {
            defaults.set(eveningReminderMinute, forKey: Keys.eveningReminderMinute)
        }
    }
    @Published var middayReminderMessage: String {
        didSet {
            defaults.set(middayReminderMessage, forKey: Keys.middayReminderMessage)
        }
    }
    @Published var eveningReminderMessage: String {
        didSet {
            defaults.set(eveningReminderMessage, forKey: Keys.eveningReminderMessage)
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.vaultPath = defaults.string(forKey: Keys.vaultPath) ?? Self.defaultVaultPath
        self.middayReminderHour = defaults.object(forKey: Keys.middayReminderHour) as? Int ?? Self.defaultMiddayReminderHour
        self.middayReminderMinute = defaults.object(forKey: Keys.middayReminderMinute) as? Int ?? Self.defaultMiddayReminderMinute
        self.eveningReminderHour = defaults.object(forKey: Keys.eveningReminderHour) as? Int ?? Self.defaultEveningReminderHour
        self.eveningReminderMinute = defaults.object(forKey: Keys.eveningReminderMinute) as? Int ?? Self.defaultEveningReminderMinute
        self.middayReminderMessage = defaults.string(forKey: Keys.middayReminderMessage) ?? Self.defaultMiddayReminderMessage
        self.eveningReminderMessage = defaults.string(forKey: Keys.eveningReminderMessage) ?? Self.defaultEveningReminderMessage
    }

    func resetVaultPath() {
        vaultPath = Self.defaultVaultPath
    }

    func resetReminderSettings() {
        middayReminderHour = Self.defaultMiddayReminderHour
        middayReminderMinute = Self.defaultMiddayReminderMinute
        eveningReminderHour = Self.defaultEveningReminderHour
        eveningReminderMinute = Self.defaultEveningReminderMinute
        middayReminderMessage = Self.defaultMiddayReminderMessage
        eveningReminderMessage = Self.defaultEveningReminderMessage
    }
}
