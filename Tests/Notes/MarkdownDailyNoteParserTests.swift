import XCTest
@testable import PearlsUI

final class MarkdownDailyNoteParserTests: XCTestCase {
    private var parser: MarkdownDailyNoteParser!

    override func setUp() {
        super.setUp()
        parser = MarkdownDailyNoteParser()
    }

    func testParsesExistingTemplateFormat() {
        let input = """
        ## Planned Items
        - [ ] Plan sprint work
        - [x] Review PR

        ## Adhoc Handlers
        - Unblocked staging deploy

        ## Verdict
        Good day - Closed major tasks
        """

        let note = parser.parse(rawText: input, date: Date())

        XCTAssertEqual(note.plannedItems.count, 2)
        XCTAssertFalse(note.plannedItems[0].isDone)
        XCTAssertTrue(note.plannedItems[1].isDone)
        XCTAssertEqual(note.adhocItems, ["Unblocked staging deploy"])
        XCTAssertEqual(note.verdict, .good)
        XCTAssertEqual(note.verdictNote, "Closed major tasks")
    }

    func testMalformedPlannedBulletBecomesUncheckedItem() {
        let input = """
        ## Planned Items
        - Follow up with team

        ## Adhoc Handlers

        ## Verdict
        """

        let note = parser.parse(rawText: input, date: Date())

        XCTAssertEqual(note.plannedItems.count, 1)
        XCTAssertEqual(note.plannedItems[0].text, "Follow up with team")
        XCTAssertFalse(note.plannedItems[0].isDone)
    }

    func testSerializePreservesPrefixAndSuffixAndRequiredSectionOrder() {
        let input = """
        # Daily Context
        Notes before section.
        """

        let parsed = parser.parse(rawText: input, date: Date())
        var note = parsed
        note.plannedItems = [PlannedItem(text: "Ship item", isDone: true)]
        note.adhocItems = ["Handled urgent bug"]
        note.verdict = .bad
        note.verdictNote = "Too many interruptions"

        let output = parser.serialize(note: note)

        XCTAssertTrue(output.contains("# Daily Context"))
        XCTAssertTrue(output.contains("## Planned Items"))
        XCTAssertTrue(output.contains("## Adhoc Handlers"))
        XCTAssertTrue(output.contains("## Verdict"))

        let plannedRange = output.range(of: "## Planned Items")
        let adhocRange = output.range(of: "## Adhoc Handlers")
        let verdictRange = output.range(of: "## Verdict")

        XCTAssertNotNil(plannedRange)
        XCTAssertNotNil(adhocRange)
        XCTAssertNotNil(verdictRange)

        if let plannedRange, let adhocRange, let verdictRange {
            XCTAssertLessThan(plannedRange.lowerBound, adhocRange.lowerBound)
            XCTAssertLessThan(adhocRange.lowerBound, verdictRange.lowerBound)
        }

        XCTAssertTrue(output.contains("- [x] Ship item"))
        XCTAssertTrue(output.contains("- Handled urgent bug"))
        XCTAssertTrue(output.contains("Bad day - Too many interruptions"))
    }
}
