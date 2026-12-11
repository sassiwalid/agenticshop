import XCTest

/// UI tests drive the app the way a person would, on a simulator. Swift Testing doesn't run
/// UI tests yet, so these use XCTest.
final class CatalogUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testTheCatalogListsEveryProduct() {
        let app = XCUIApplication()
        app.launch()
        for id in ["mug", "poster", "press", "notebook", "tote"] {
            XCTAssertTrue(
                app.buttons["product.row.\(id)"].waitForExistence(timeout: 10), "No row for \(id)")
        }
    }

    @MainActor
    func testAProductOpensOnItsDetail() {
        let app = XCUIApplication()
        app.launch()
        let row = app.buttons["product.row.mug"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        let name = app.staticTexts["product.detail.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        XCTAssertEqual(name.label, "Enamel Mug")
        XCTAssertTrue(app.staticTexts["product.detail.price"].label.contains("14"))
    }
}
