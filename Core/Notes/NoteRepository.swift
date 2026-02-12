import Combine
import Foundation

protocol NoteRepository {
    func load(date: Date) throws -> DailyNote
    func save(note: DailyNote) throws
    @discardableResult
    func ensureFileExists(for date: Date) throws -> URL
    func watch(fileURL: URL, onChange: @escaping () -> Void) throws -> Cancellable
}

enum NoteRepositoryError: LocalizedError {
    case invalidVaultPath(String)
    case unableToCreateDirectory(URL)
    case unableToCreateFile(URL)

    var errorDescription: String? {
        switch self {
        case .invalidVaultPath(let path):
            return "Vault path is invalid or inaccessible: \(path)"
        case .unableToCreateDirectory(let url):
            return "Unable to create directory: \(url.path)"
        case .unableToCreateFile(let url):
            return "Unable to create note file: \(url.path)"
        }
    }
}

final class LocalNoteRepository: NoteRepository {
    private let settings: AppSettingsStore
    private let parser: MarkdownDailyNoteParser
    private let fileManager: FileManager

    init(
        settings: AppSettingsStore,
        parser: MarkdownDailyNoteParser = MarkdownDailyNoteParser(),
        fileManager: FileManager = .default
    ) {
        self.settings = settings
        self.parser = parser
        self.fileManager = fileManager
    }

    func load(date: Date) throws -> DailyNote {
        let fileURL = try ensureFileExists(for: date)
        let text = try String(contentsOf: fileURL, encoding: .utf8)
        return parser.parse(rawText: text, date: date)
    }

    func save(note: DailyNote) throws {
        let fileURL = try ensureFileExists(for: note.date)
        let serialized = parser.serialize(note: note)
        try serialized.write(to: fileURL, atomically: true, encoding: .utf8)
    }

    @discardableResult
    func ensureFileExists(for date: Date) throws -> URL {
        let folderURL = try resolveVaultFolder()
        if !fileManager.fileExists(atPath: folderURL.path) {
            do {
                try fileManager.createDirectory(at: folderURL, withIntermediateDirectories: true)
            } catch {
                throw NoteRepositoryError.unableToCreateDirectory(folderURL)
            }
        }

        let fileURL = noteURL(for: date, vaultURL: folderURL)
        if !fileManager.fileExists(atPath: fileURL.path) {
            let content = parser.template()
            let created = fileManager.createFile(atPath: fileURL.path, contents: Data(content.utf8))
            if !created {
                throw NoteRepositoryError.unableToCreateFile(fileURL)
            }
        }

        return fileURL
    }

    func watch(fileURL: URL, onChange: @escaping () -> Void) throws -> Cancellable {
        try FileWatcher.watch(fileURL: fileURL, onChange: onChange)
    }

    private func resolveVaultFolder() throws -> URL {
        let rawPath = settings.vaultPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !rawPath.isEmpty else {
            throw NoteRepositoryError.invalidVaultPath(settings.vaultPath)
        }

        let expandedPath = NSString(string: rawPath).expandingTildeInPath
        let url = URL(fileURLWithPath: expandedPath, isDirectory: true)

        if fileManager.fileExists(atPath: url.path) {
            var isDirectory: ObjCBool = false
            fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory)
            if !isDirectory.boolValue {
                throw NoteRepositoryError.invalidVaultPath(rawPath)
            }
        }

        return url
    }

    private func noteURL(for date: Date, vaultURL: URL) -> URL {
        let formatter = DateFormatter.noteFormatter
        let fileName = formatter.string(from: date) + ".md"
        return vaultURL.appendingPathComponent(fileName)
    }
}

extension DateFormatter {
    static let noteFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}
