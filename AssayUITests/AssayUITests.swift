import XCTest

final class AssayUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()
        return app
    }

    func testAddCoinFromMainList() throws {
        let app = launchApp()

        let addButton = app.buttons["addCoinButton"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 5))
        addButton.tap()

        let denomField = app.textFields["coinDenominationField"]
        XCTAssertTrue(denomField.waitForExistence(timeout: 5), "Add Coin sheet did not appear")
        denomField.tap()
        denomField.typeText("Buffalo Nickel")

        let saveButton = app.buttons["coinSaveButton"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5))
        XCTAssertTrue(saveButton.isEnabled)
        saveButton.tap()

        XCTAssertTrue(app.staticTexts["Buffalo Nickel"].waitForExistence(timeout: 5), "New coin did not appear on the list")
    }

    func testTapCoinCardFlipsToRevealDetail() throws {
        let app = launchApp()

        // Seed data includes "Morgan Dollar" (1889). Tap its card to flip it.
        let card = app.otherElements["coinCard_1889 Morgan Dollar (CC)"]
        XCTAssertTrue(card.waitForExistence(timeout: 5), "Seeded coin card not found")
        card.tap()

        // After flipping, the reverse face's grade badge text should appear.
        XCTAssertTrue(app.staticTexts["EF-40"].waitForExistence(timeout: 5), "Reverse face grade label did not appear after flip")
    }

    func testTotalValueTickerUpdatesAfterAddingCoin() throws {
        let app = launchApp()

        let ticker = app.staticTexts["totalValueTicker"]
        XCTAssertTrue(ticker.waitForExistence(timeout: 5))
        let initialValue = ticker.label

        let addButton = app.buttons["addCoinButton"]
        addButton.tap()
        let denomField = app.textFields["coinDenominationField"]
        XCTAssertTrue(denomField.waitForExistence(timeout: 5))
        denomField.tap()
        denomField.typeText("Peace Dollar")

        let estimatedField = app.textFields["coinEstimatedValueField"]
        estimatedField.tap()
        estimatedField.typeText("999")

        app.buttons["coinSaveButton"].tap()

        XCTAssertTrue(app.staticTexts["Peace Dollar"].waitForExistence(timeout: 5))

        // Poll for the ticker label to change from its initial value, since the
        // display animates via contentTransition rather than jumping instantly.
        let predicate = NSPredicate { _, _ in
            ticker.label != initialValue
        }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        let result = XCTWaiter().wait(for: [expectation], timeout: 5)
        XCTAssertEqual(result, .completed, "Total value ticker did not update after adding a coin")
    }

    func testEditCoinFromSettings() throws {
        let app = launchApp()
        app.tabBars.buttons["Settings"].tap()

        let editButton = app.buttons.matching(identifier: "editCoin_1889 Morgan Dollar (CC)").firstMatch
        XCTAssertTrue(editButton.waitForExistence(timeout: 5))
        editButton.tap()

        let denomField = app.textFields["coinDenominationField"]
        XCTAssertTrue(denomField.waitForExistence(timeout: 5))
        denomField.tap()
        let stringValue = denomField.value as? String ?? ""
        let deleteString = String(repeating: XCUIKeyboardKey.delete.rawValue, count: stringValue.count)
        denomField.typeText(deleteString)
        denomField.typeText("Morgan Silver Dollar")

        app.buttons["coinSaveButton"].tap()

        XCTAssertTrue(app.staticTexts["1889 Morgan Silver Dollar (CC)"].waitForExistence(timeout: 5), "Coin rename did not apply")
    }

    func testDeleteCoinViaSwipeInSettings() throws {
        let app = launchApp()
        app.tabBars.buttons["Settings"].tap()

        app.buttons["settingsAddCoinButton"].tap()
        let denomField = app.textFields["coinDenominationField"]
        XCTAssertTrue(denomField.waitForExistence(timeout: 5))
        denomField.tap()
        denomField.typeText("Disposable Coin")
        app.buttons["coinSaveButton"].tap()
        XCTAssertTrue(app.staticTexts["Disposable Coin"].waitForExistence(timeout: 5))

        let currentYear = Calendar.current.component(.year, from: Date())
        let rowLabel = "\(currentYear) Disposable Coin"
        app.staticTexts[rowLabel].swipeLeft()

        let deleteButton = app.buttons["deleteCoinSwipe_\(rowLabel)"]
        XCTAssertTrue(deleteButton.waitForExistence(timeout: 5), "Swipe-to-delete action did not appear")
        deleteButton.tap()

        XCTAssertFalse(app.staticTexts[rowLabel].waitForExistence(timeout: 3), "Coin was not deleted")
    }

    func testKeyboardDismissesOnTapOutsideInAddSheet() throws {
        let app = launchApp()

        let addButton = app.buttons["addCoinButton"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 5))
        addButton.tap()

        let denomField = app.textFields["coinDenominationField"]
        XCTAssertTrue(denomField.waitForExistence(timeout: 5))
        denomField.tap()
        XCTAssertTrue(app.keyboards.element.waitForExistence(timeout: 5), "Keyboard did not appear")

        // Tap a real Form section label (Notes header), not nav bar chrome.
        let notesLabel = app.staticTexts["Notes"]
        XCTAssertTrue(notesLabel.waitForExistence(timeout: 5))
        notesLabel.tap()

        let keyboardGoneExpectation = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in !app.keyboards.element.exists },
            object: nil
        )
        let result = XCTWaiter().wait(for: [keyboardGoneExpectation], timeout: 5)
        XCTAssertEqual(result, .completed, "Keyboard did not dismiss after tapping outside the text field")
    }
}
