import Foundation

final class MarkdownDailyNoteParser {
    private enum Section: String, CaseIterable {
        case planned = "## Planned Items"
        case adhoc = "## Adhoc Handlers"
        case verdict = "## Verdict"
    }

    func template() -> String {
        let lines = [
            Section.planned.rawValue,
            "",
            Section.adhoc.rawValue,
            "",
            Section.verdict.rawValue,
            ""
        ]
        return lines.joined(separator: "\n")
    }

    func parse(rawText: String, date: Date) -> DailyNote {
        let normalized = rawText.replacingOccurrences(of: "\r\n", with: "\n")
        let lineEnding = rawText.contains("\r\n") ? "\r\n" : "\n"
        let lines = normalized.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)

        let sectionIndices = Section.allCases.reduce(into: [Section: Int]()) { acc, section in
            if let index = lines.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == section.rawValue }) {
                acc[section] = index
            }
        }

        let orderedPresent = Section.allCases
            .compactMap { section -> (Section, Int)? in
                guard let idx = sectionIndices[section] else { return nil }
                return (section, idx)
            }
            .sorted { $0.1 < $1.1 }

        let firstManagedIndex = orderedPresent.first?.1
        let lastManagedSection = orderedPresent.last

        let prefixLines: [String]
        let suffixLines: [String]

        if let firstManagedIndex {
            prefixLines = Array(lines.prefix(firstManagedIndex))
        } else {
            prefixLines = lines
        }

        if let lastManagedSection {
            let lastEnd = endIndex(for: lastManagedSection.0, sectionIndices: sectionIndices, lineCount: lines.count)
            suffixLines = Array(lines.suffix(lines.count - lastEnd))
        } else {
            suffixLines = []
        }

        let plannedSectionLines = linesFor(section: .planned, lines: lines, sectionIndices: sectionIndices)
        let adhocSectionLines = linesFor(section: .adhoc, lines: lines, sectionIndices: sectionIndices)
        let verdictSectionLines = linesFor(section: .verdict, lines: lines, sectionIndices: sectionIndices)

        let planned = parsePlannedItems(plannedSectionLines)
        let adhoc = parseAdhocItems(adhocSectionLines)
        let verdict = parseVerdict(verdictSectionLines)

        return DailyNote(
            date: date,
            plannedItems: planned.items,
            adhocItems: adhoc.items,
            verdict: verdict.verdict,
            verdictNote: verdict.note,
            rawText: rawText,
            lineEnding: lineEnding,
            prefixLines: prefixLines,
            suffixLines: suffixLines,
            plannedExtraLines: planned.extraLines,
            adhocExtraLines: adhoc.extraLines,
            verdictExtraLines: verdict.extraLines,
            rawVerdictText: verdict.rawText
        )
    }

    func serialize(note: DailyNote) -> String {
        var lines: [String] = []

        lines.append(contentsOf: note.prefixLines)
        if !lines.isEmpty && lines.last != "" {
            lines.append("")
        }

        lines.append(Section.planned.rawValue)
        lines.append(contentsOf: note.plannedItems.map { item in
            "- [\(item.isDone ? "x" : " ")] \(item.text)"
        })
        lines.append(contentsOf: note.plannedExtraLines)
        lines.append("")

        lines.append(Section.adhoc.rawValue)
        lines.append(contentsOf: note.adhocItems.map { "- \($0)" })
        lines.append(contentsOf: note.adhocExtraLines)
        lines.append("")

        lines.append(Section.verdict.rawValue)

        if let verdict = note.verdict {
            let cleanedNote = note.verdictNote?.trimmingCharacters(in: .whitespacesAndNewlines)
            if let cleanedNote, !cleanedNote.isEmpty {
                lines.append("\(verdict.title) - \(cleanedNote)")
            } else {
                lines.append(verdict.title)
            }
        } else if let rawVerdictText = note.rawVerdictText,
                  !rawVerdictText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append(rawVerdictText)
        }

        lines.append(contentsOf: note.verdictExtraLines)

        if !note.suffixLines.isEmpty {
            if lines.last != "" {
                lines.append("")
            }
            lines.append(contentsOf: note.suffixLines)
        }

        var output = lines.joined(separator: note.lineEnding)
        if !output.hasSuffix(note.lineEnding) {
            output += note.lineEnding
        }
        return output
    }

    private func linesFor(section: Section, lines: [String], sectionIndices: [Section: Int]) -> [String] {
        guard let start = sectionIndices[section] else { return [] }
        let from = start + 1
        let to = endIndex(for: section, sectionIndices: sectionIndices, lineCount: lines.count)
        guard from <= to, from < lines.count else { return [] }
        return Array(lines[from..<to])
    }

    private func endIndex(for section: Section, sectionIndices: [Section: Int], lineCount: Int) -> Int {
        guard let current = sectionIndices[section] else { return lineCount }

        let next = sectionIndices
            .values
            .filter { $0 > current }
            .min()

        return next ?? lineCount
    }

    private func parsePlannedItems(_ lines: [String]) -> (items: [PlannedItem], extraLines: [String]) {
        var items: [PlannedItem] = []
        var extras: [String] = []

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }

            if let parsed = parseCheckboxLine(trimmed) {
                items.append(PlannedItem(text: parsed.text, isDone: parsed.isDone))
                continue
            }

            if trimmed.hasPrefix("- ") {
                let value = String(trimmed.dropFirst(2))
                items.append(PlannedItem(text: value, isDone: false))
                continue
            }

            extras.append(line)
        }

        return (items, extras)
    }

    private func parseAdhocItems(_ lines: [String]) -> (items: [String], extraLines: [String]) {
        var items: [String] = []
        var extras: [String] = []

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }

            if trimmed.hasPrefix("- ") {
                items.append(String(trimmed.dropFirst(2)))
            } else {
                extras.append(line)
            }
        }

        return (items, extras)
    }

    private func parseVerdict(_ lines: [String]) -> (verdict: Verdict?, note: String?, rawText: String?, extraLines: [String]) {
        let nonEmptyLines = lines.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard let first = nonEmptyLines.first else {
            return (nil, nil, nil, [])
        }

        let remainder = Array(nonEmptyLines.dropFirst())
        let trimmedFirst = first.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmedFirst.lowercased().hasPrefix("good day") {
            let note = parseVerdictSuffix(trimmedFirst, base: "Good day")
            return (.good, note, nil, remainder)
        }

        if trimmedFirst.lowercased().hasPrefix("bad day") {
            let note = parseVerdictSuffix(trimmedFirst, base: "Bad day")
            return (.bad, note, nil, remainder)
        }

        return (nil, nil, first, remainder)
    }

    private func parseVerdictSuffix(_ raw: String, base: String) -> String? {
        guard raw.count > base.count else { return nil }
        let tail = raw.dropFirst(base.count).trimmingCharacters(in: .whitespaces)
        guard tail.hasPrefix("-") else { return nil }

        let note = tail.dropFirst().trimmingCharacters(in: .whitespaces)
        return note.isEmpty ? nil : note
    }

    private func parseCheckboxLine(_ line: String) -> (isDone: Bool, text: String)? {
        guard line.hasPrefix("- ["), line.count >= 7 else { return nil }

        let characters = Array(line)
        guard characters[4] == "]", characters[5] == " " else { return nil }

        let marker = characters[3]
        guard marker == " " || marker == "x" || marker == "X" else { return nil }

        let textStartIndex = line.index(line.startIndex, offsetBy: 6)
        let text = String(line[textStartIndex...])

        return (marker == "x" || marker == "X", text)
    }
}
