import Foundation

enum Verdict: String, Codable, CaseIterable {
    case good
    case bad

    var title: String {
        switch self {
        case .good: return "Good day"
        case .bad: return "Bad day"
        }
    }
}

struct PlannedItem: Identifiable, Equatable {
    let id: UUID
    var text: String
    var isDone: Bool

    init(id: UUID = UUID(), text: String, isDone: Bool) {
        self.id = id
        self.text = text
        self.isDone = isDone
    }
}

struct DailyNote: Equatable {
    var date: Date
    var plannedItems: [PlannedItem]
    var adhocItems: [String]
    var verdict: Verdict?
    var verdictNote: String?
    var rawText: String

    // Internal parse metadata for preserving unmanaged content.
    var lineEnding: String
    var prefixLines: [String]
    var suffixLines: [String]
    var plannedExtraLines: [String]
    var adhocExtraLines: [String]
    var verdictExtraLines: [String]
    var rawVerdictText: String?

    static func empty(date: Date, rawText: String = "") -> DailyNote {
        DailyNote(
            date: date,
            plannedItems: [],
            adhocItems: [],
            verdict: nil,
            verdictNote: nil,
            rawText: rawText,
            lineEnding: "\n",
            prefixLines: [],
            suffixLines: [],
            plannedExtraLines: [],
            adhocExtraLines: [],
            verdictExtraLines: [],
            rawVerdictText: nil
        )
    }
}
