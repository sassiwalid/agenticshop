import XCTest

/// The cart screen, from Documentation/Features/cart-screen.md. One test per requirement, named
/// after it. Amounts are compared by their digits, since the simulator's region decides whether
/// 28 euros prints as "€28.00" or "28,00 €".
final class CartUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(cart contents: String? = nil, open: Bool = false, product: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        if let contents { app.launchArguments += ["-cartContents", contents] }
        if open { app.launchArguments += ["-openCart", "YES"] }
        if let product { app.launchArguments += ["-openProduct", product] }
        app.launch()
        return app
    }

    private func digits(_ text: String) -> String {
        text.filter(\.isNumber)
    }

    @MainActor
    private func label(_ app: XCUIApplication, _ identifier: String) -> String {
        let element = app.staticTexts[identifier]
        XCTAssertTrue(element.waitForExistence(timeout: 10), "No element \(identifier)")
        return element.label
    }

    @MainActor
    func test_cui1_eachTapOnAddToCartAddsOneUnit() {
        let app = launch(product: "mug")
        let add = app.buttons["product.detail.add"]
        XCTAssertTrue(add.waitForExistence(timeout: 10))
        add.tap()
        add.tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let cart = app.buttons["cart.open"]
        XCTAssertTrue(cart.waitForExistence(timeout: 5))
        cart.tap()
        XCTAssertEqual(label(app, "cart.line.mug.quantity"), "2")
    }

    @MainActor
    func test_cui2_theCartButtonShowsTheUnitCountAndOpensTheCart() {
        let app = launch(cart: "mug,mug,press")
        let cart = app.buttons["cart.open"]
        XCTAssertTrue(cart.waitForExistence(timeout: 10))
        XCTAssertEqual(cart.value as? String, "3")
        cart.tap()
        XCTAssertTrue(app.descendants(matching: .any)["cart.line.press"].waitForExistence(timeout: 5))
    }

    @MainActor
    func test_cui3_oneRowPerLineInTheOrderAddedWithQuantityAndAmount() {
        let app = launch(cart: "press,mug,mug", open: true)
        let press = app.descendants(matching: .any)["cart.line.press"]
        let mug = app.descendants(matching: .any)["cart.line.mug"]
        XCTAssertTrue(press.waitForExistence(timeout: 10))
        XCTAssertTrue(mug.exists)
        XCTAssertLessThan(press.frame.minY, mug.frame.minY, "The press was added first, so its row comes first")
        XCTAssertEqual(label(app, "cart.line.mug.quantity"), "2")
        XCTAssertEqual(digits(label(app, "cart.line.mug.amount")), "2800")
        XCTAssertEqual(digits(label(app, "cart.line.press.amount")), "3900")
    }

    @MainActor
    func test_cui4_theStepperChangesTheQuantityAndASwipeRemovesTheLine() {
        let app = launch(cart: "mug,press", open: true)
        let stepper = app.steppers["cart.line.mug.stepper"]
        XCTAssertTrue(stepper.waitForExistence(timeout: 10))
        stepper.buttons.element(boundBy: 1).tap()
        XCTAssertEqual(label(app, "cart.line.mug.quantity"), "2")
        XCTAssertEqual(digits(label(app, "cart.line.mug.amount")), "2800")
        stepper.buttons.element(boundBy: 0).tap()
        stepper.buttons.element(boundBy: 0).tap()
        XCTAssertEqual(label(app, "cart.line.mug.quantity"), "1", "The quantity never goes below 1")

        let row = app.descendants(matching: .any)["cart.line.press"]
        row.swipeLeft()
        let remove = app.buttons["cart.line.press.remove"]
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        remove.tap()
        XCTAssertFalse(row.waitForExistence(timeout: 2), "The press line is still there")
        XCTAssertEqual(digits(label(app, "cart.subtotal")), "1400")
    }

    @MainActor
    func test_cui5_subtotalDiscountAndTotal() {
        let app = launch(cart: "mug,mug,press", open: true)
        XCTAssertEqual(digits(label(app, "cart.subtotal")), "6700")
        XCTAssertEqual(digits(label(app, "cart.total")), "6700")
        XCTAssertFalse(app.staticTexts["cart.discount"].exists, "No discount line without a discount")

        applyCode("WELCOME10", in: app)
        // 67.00 less 10 percent is 60.30, so the discount line says 10 percent and 6.70.
        XCTAssertEqual(digits(label(app, "cart.total")), "6030")
        let discount = label(app, "cart.discount")
        XCTAssertTrue(discount.contains("10"), "The discount line names its percent: \(discount)")
        XCTAssertTrue(digits(discount).contains("670"), "The discount line shows 6.70 off: \(discount)")
    }

    @MainActor
    func test_cui6_codesApplyReplaceAreRefusedAndAreRemoved() {
        let app = launch(cart: "press", open: true)
        applyCode("  team25 ", in: app)
        XCTAssertEqual(digits(label(app, "cart.total")), "2925", "39.00 less 25 percent")

        applyCode("WELCOME10", in: app)
        XCTAssertEqual(digits(label(app, "cart.total")), "3510", "A second code replaces the first")

        XCTAssertEqual(app.textFields["cart.code"].value as? String ?? "", app.textFields["cart.code"].placeholderValue ?? "",
                       "A valid code empties the field")
        applyCode("FREE", in: app)
        XCTAssertTrue(app.staticTexts["cart.code.error"].waitForExistence(timeout: 5))
        XCTAssertEqual(digits(label(app, "cart.total")), "3510", "An unknown code changes nothing")

        let remove = app.buttons["cart.discount.remove"]
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        remove.tap()
        XCTAssertEqual(digits(label(app, "cart.total")), "3900")
    }

    @MainActor
    func test_cui7_anEmptyCartSaysSoAndShowsNoTotals() {
        let app = launch(open: true)
        XCTAssertTrue(app.staticTexts["cart.empty"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["cart.total"].exists)
        XCTAssertFalse(app.textFields["cart.code"].exists)
    }

    @MainActor
    func test_cui8_launchArgumentsFillAndOpenTheCart() {
        let app = launch(cart: "notebook,tote,notebook", open: true)
        XCTAssertEqual(label(app, "cart.line.notebook.quantity"), "2")
        XCTAssertEqual(label(app, "cart.line.tote.quantity"), "1")
    }

    @MainActor
    private func applyCode(_ code: String, in app: XCUIApplication) {
        let field = app.textFields["cart.code"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(code)
        app.buttons["cart.code.apply"].tap()
    }
}
