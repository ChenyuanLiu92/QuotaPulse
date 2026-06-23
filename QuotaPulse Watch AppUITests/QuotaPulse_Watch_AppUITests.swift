//
//  QuotaPulse_Watch_AppUITests.swift
//  QuotaPulse Watch AppUITests
//
//  Created by David Liu on 2026/6/18.
//

import XCTest

final class QuotaPulse_Watch_AppUITests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    @MainActor
    func testExample() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.otherElements["limit-codexFiveHour"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.otherElements["limit-codexWeekly"].exists)
        XCTAssertTrue(app.otherElements["limit-sparkWeekly"].exists)
        XCTAssertTrue(app.buttons["Refresh"].exists || app.buttons["Refreshing"].exists)
    }

    @MainActor
    func testLaunchPerformance() throws {
        // This measures how long it takes to launch your application.
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
