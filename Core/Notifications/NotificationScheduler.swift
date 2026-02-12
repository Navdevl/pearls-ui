import Foundation
import UserNotifications

protocol ReminderSettingsProvider {
    var middayReminderHour: Int { get }
    var middayReminderMinute: Int { get }
    var eveningReminderHour: Int { get }
    var eveningReminderMinute: Int { get }
    var middayReminderMessage: String { get }
    var eveningReminderMessage: String { get }
}

final class NotificationScheduler: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationScheduler()

    private enum IDs {
        static let midday = "daily.checkin.midday"
        static let evening = "daily.checkin.evening"
        static let testPrefix = "daily.checkin.test."
    }

    private let center = UNUserNotificationCenter.current()

    private override init() {
        super.init()
        center.delegate = self
    }

    func configureAndScheduleDailyCheckIns(using settingsProvider: ReminderSettingsProvider) {
        center.getNotificationSettings { [weak self] settings in
            guard let self else { return }

            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral:
                self.scheduleDailyCheckIns(using: settingsProvider)
            case .notDetermined:
                self.center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                    guard granted else { return }
                    self.scheduleDailyCheckIns(using: settingsProvider)
                }
            case .denied:
                return
            @unknown default:
                return
            }
        }
    }

    func sendImmediateTestNotification(title: String, body: String) {
        center.getNotificationSettings { [weak self] settings in
            guard let self else { return }

            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral:
                self.enqueueImmediateTestNotification(title: title, body: body)
            case .notDetermined:
                self.center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                    guard granted else { return }
                    self.enqueueImmediateTestNotification(title: title, body: body)
                }
            case .denied:
                return
            @unknown default:
                return
            }
        }
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        if notification.request.identifier.hasPrefix(IDs.testPrefix) {
            // Keep test notifications low-friction while app UI is open.
            completionHandler([.list, .sound])
            return
        }

        completionHandler([.banner, .sound, .list])
    }

    private func scheduleDailyCheckIns(using settingsProvider: ReminderSettingsProvider) {
        center.removePendingNotificationRequests(withIdentifiers: [IDs.midday, IDs.evening])

        let midday = makeRequest(
            id: IDs.midday,
            title: "Midday check-in",
            body: sanitizedMessage(
                settingsProvider.middayReminderMessage,
                defaultValue: AppSettings.defaultMiddayReminderMessage
            ),
            hour: settingsProvider.middayReminderHour,
            minute: settingsProvider.middayReminderMinute
        )

        let evening = makeRequest(
            id: IDs.evening,
            title: "Wrap-up check-in",
            body: sanitizedMessage(
                settingsProvider.eveningReminderMessage,
                defaultValue: AppSettings.defaultEveningReminderMessage
            ),
            hour: settingsProvider.eveningReminderHour,
            minute: settingsProvider.eveningReminderMinute
        )

        center.add(midday)
        center.add(evening)
    }

    private func makeRequest(
        id: String,
        title: String,
        body: String,
        hour: Int,
        minute: Int
    ) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let safeHour = min(max(hour, 0), 23)
        let safeMinute = min(max(minute, 0), 59)

        var dateComponents = DateComponents()
        dateComponents.hour = safeHour
        dateComponents.minute = safeMinute

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        return UNNotificationRequest(identifier: id, content: content, trigger: trigger)
    }

    private func sanitizedMessage(_ raw: String, defaultValue: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? defaultValue : trimmed
    }

    private func enqueueImmediateTestNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let id = "\(IDs.testPrefix)\(UUID().uuidString)"
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        center.add(request)
    }
}
