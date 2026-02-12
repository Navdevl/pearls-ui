import XCTest
@testable import PearlsUI

final class LocalNoteRepositoryTests: XCTestCase {
    private var tempDirURL: URL!
    private var settings: TestSettings!
    private var repository: LocalNoteRepository!

    override func setUpWithError() throws {
        try super.setUpWithError()
        tempDirURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDirURL, withIntermediateDirectories: true)

        settings = TestSettings(vaultPath: tempDirURL.path)
        repository = LocalNoteRepository(settings: settings)
    }

    override func tearDownWithError() throws {
        if let tempDirURL {
            try? FileManager.default.removeItem(at: tempDirURL)
        }
        repository = nil
        settings = nil
        try super.tearDownWithError()
    }

    func testEnsureFileExistsCreatesDailyTemplateFile() throws {
        let date = Date()
        let fileURL = try repository.ensureFileExists(for: date)

        XCTAssertTrue(FileManager.default.fileExists(atPath: fileURL.path))

        let text = try String(contentsOf: fileURL, encoding: .utf8)
        XCTAssertTrue(text.contains("## Planned Items"))
        XCTAssertTrue(text.contains("## Adhoc Handlers"))
        XCTAssertTrue(text.contains("## Verdict"))
    }

    func testSaveAndLoadRoundTrip() throws {
        let date = Date()
        var note = DailyNote.empty(date: date)
        note.plannedItems = [
            PlannedItem(text: "Plan work", isDone: false),
            PlannedItem(text: "Review PR", isDone: true)
        ]
        note.adhocItems = ["Handled incident"]
        note.verdict = .good
        note.verdictNote = "Good focus"

        try repository.save(note: note)
        let loaded = try repository.load(date: date)

        XCTAssertEqual(loaded.plannedItems.map(\.text), ["Plan work", "Review PR"])
        XCTAssertEqual(loaded.plannedItems.map(\.isDone), [false, true])
        XCTAssertEqual(loaded.adhocItems, ["Handled incident"])
        XCTAssertEqual(loaded.verdict, .good)
        XCTAssertEqual(loaded.verdictNote, "Good focus")
    }

    func testFileWatcherReceivesExternalWrite() throws {
        let date = Date()
        let fileURL = try repository.ensureFileExists(for: date)

        let changed = expectation(description: "file changed")
        let token = try repository.watch(fileURL: fileURL) {
            changed.fulfill()
        }
        _ = token

        let update = """
        ## Planned Items
        - [x] Updated externally

        ## Adhoc Handlers

        ## Verdict
        Good day
        """
        try update.write(to: fileURL, atomically: true, encoding: .utf8)

        wait(for: [changed], timeout: 2.0)
    }
}

private final class TestSettings: AppSettingsStore {
    var vaultPath: String

    init(vaultPath: String) {
        self.vaultPath = vaultPath
    }

    func resetVaultPath() {
        vaultPath = AppSettings.defaultVaultPath
    }
}
