import XCTest

final class HeshbonUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["UITEST_RESET"] = "1"
        app.launch()
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func skipGuide() {
        let skip = app.buttons["skipGuide"]
        XCTAssertTrue(skip.waitForExistence(timeout: 20))
        skip.tap()
    }

    private func reach(_ e: XCUIElement) {
        for _ in 0..<8 where !(e.exists && e.isHittable) { app.swipeUp() }
        XCTAssertTrue(e.exists && e.isHittable, e.description)
    }

    private func type(_ e: XCUIElement, _ text: String) {
        reach(e)
        e.tap()
        e.typeText(text)
    }

    private func closeKeyboard() {
        let done = app.buttons["סיום"]
        if done.exists && done.isHittable { done.tap() }
    }

    private func has(_ text: String) -> Bool {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch.waitForExistence(timeout: 5)
    }

    private func addPeople(_ n: Int) {
        let add = app.buttons["addPerson"]
        reach(add)
        for _ in 0..<n { add.tap() }
    }

    func testGuide() {
        XCTAssertTrue(app.buttons["nextGuide"].waitForExistence(timeout: 20))
        shot("0-guide")
        for _ in 0..<3 { app.buttons["nextGuide"].tap() }
        XCTAssertTrue(app.buttons["help"].waitForExistence(timeout: 5))
        app.buttons["help"].tap()
        XCTAssertTrue(app.buttons["skipGuide"].waitForExistence(timeout: 5))
        app.buttons["skipGuide"].tap()
    }

    func testMealEqualWithTip() {
        skipGuide()
        addPeople(2)
        type(app.textFields["amount"], "100")
        closeKeyboard()
        shot("1-table")
        let tip = app.buttons["tip-10"]
        reach(tip)
        tip.tap()
        XCTAssertTrue(has("36.67"))
        reach(app.buttons["whatsapp"])
        XCTAssertTrue(has("36.66"))
        shot("2-receipt")
    }

    func testDishes() {
        skipGuide()
        addPeople(1)
        let byDishes = app.buttons["לפי מנות"]
        reach(byDishes)
        byDishes.tap()
        type(app.textFields["dishName"], "פיצה")
        type(app.textFields["dishPrice"], "60")
        closeKeyboard()
        let add = app.buttons["addDish"]
        reach(add)
        add.tap()
        XCTAssertTrue(has("60 ₪"))
        shot("3-dishes")
        reach(app.buttons["whatsapp"])
        XCTAssertTrue(has("30 ₪"))
    }

    func testTripAndHistory() {
        skipGuide()
        app.buttons["טיול"].tap()
        addPeople(2)
        let add = app.buttons["addExpense"]
        reach(add)
        add.tap()
        let title = app.textFields["expTitle"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        title.tap()
        title.typeText("דלק")
        app.textFields["expAmount"].tap()
        app.textFields["expAmount"].typeText("300")
        app.buttons["expSave"].tap()
        reach(app.buttons["whatsapp"])
        XCTAssertTrue(has("אל אני"))
        shot("4-trip")
        app.buttons["history"].tap()
        XCTAssertTrue(app.buttons["newBill"].waitForExistence(timeout: 5))
        shot("5-history")
        app.buttons["newBill"].tap()
        XCTAssertFalse(app.buttons["whatsapp"].waitForExistence(timeout: 2))
    }
}
