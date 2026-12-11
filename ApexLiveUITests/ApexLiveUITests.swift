import XCTest

final class ApexLiveUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["--ui-testing"]
        app.launch()
    }

    private func require(_ text: String, timeout: TimeInterval = 10) {
        let element = app.staticTexts[text].firstMatch
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "Missing text: \(text)")
    }

    private func capture(_ name: String) throws {
        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        let directory = URL(fileURLWithPath: "/tmp/apex-live-screenshots", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try screenshot.pngRepresentation.write(to: directory.appendingPathComponent("\(name).png"))
    }

    func testRaceResultsLayout() throws {
        require("阿布扎比大奖赛")
        require("马克斯·维斯塔潘")
        require("1:27:36.635")
        require("最快圈 1:27.335")
        XCTAssertFalse(app.staticTexts["冲刺赛"].exists)
        try capture("testRaceResultsLayout")
    }

    func testTimingGapsLayout() throws {
        app.staticTexts["实时计时"].firstMatch.tap()
        let leader = app.staticTexts.matching(NSPredicate(format: "label CONTAINS '头车差距 +1.672'")).firstMatch
        let ahead = app.staticTexts.matching(NSPredicate(format: "label CONTAINS '前车差距 +0.429'")).firstMatch
        XCTAssertTrue(leader.waitForExistence(timeout: 10))
        XCTAssertTrue(ahead.waitForExistence(timeout: 10))
        let lapped = app.staticTexts.matching(NSPredicate(format: "label CONTAINS '1 圈'")).firstMatch
        XCTAssertTrue(lapped.exists)
        try capture("testTimingGapsLayout")
    }

    func testChineseRaceControlLayout() throws {
        app.staticTexts["赛会消息"].firstMatch.tap()
        require("中文")
        require("63 号车（RUS）被处以 5 秒罚时。")
        app.staticTexts["对照"].firstMatch.tap()
        require("5 SECOND TIME PENALTY FOR CAR 63 (RUS) - CAUSING A COLLISION")
        try capture("testChineseRaceControlLayout")
    }

    func testCalendarLayout() throws {
        app.tabBars.buttons["赛程"].tap()
        require("12月")
        require("06")
        require("阿布扎比大奖赛")
        require("全部")
        require("未赛")
        require("已赛")
        try capture("testCalendarLayout")
    }

    func testStandingsLayout() throws {
        app.tabBars.buttons["积分"].tap()
        require("2026 排名")
        require("基米·安东内利")
        require("442")
        app.staticTexts["车队"].firstMatch.tap()
        require("梅赛德斯")
        require("736")
        try capture("testStandingsLayout")
    }
}
