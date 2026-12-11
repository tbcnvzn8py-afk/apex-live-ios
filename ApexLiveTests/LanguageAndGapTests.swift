import XCTest
@testable import ApexLive

final class LanguageAndGapTests: XCTestCase {
    func testLeaderAndCarAheadGapFormatting() {
        XCTAssertEqual(TimingFormat.gap(nil, position: 1), "领跑者")
        XCTAssertEqual(TimingFormat.gap(NumberOrString(number: 2.345), position: 2), "+2.345")
        XCTAssertEqual(TimingFormat.intervalValue(NumberOrString(number: 0.429)), "+0.429")
        XCTAssertEqual(TimingFormat.intervalValue(NumberOrString(text: "1 LAP")), "1 圈")
        XCTAssertEqual(TimingFormat.intervalValue(nil), "—")
    }

    func testFullChineseTranslationForCommonRaceControlMessages() {
        XCTAssertEqual(
            F1Localization.raceControlTranslation("BLACK AND WHITE FLAG FOR CAR 63 (RUS) - TRACK LIMITS"),
            "63 号车（RUS）因超出赛道限制，被出示黑白旗警告。"
        )
        XCTAssertEqual(
            F1Localization.raceControlTranslation("CAR 87 (BEA) TIME 1:30.992 DELETED - TRACK LIMITS AT TURN 1 LAP 3 13:33:30"),
            "87 号车（BEA）的圈速 1:30.992 因在第 1 弯超出赛道限制被取消。"
        )
        XCTAssertEqual(
            F1Localization.raceControlTranslation("5 SECOND TIME PENALTY FOR CAR 63 (RUS) - CAUSING A COLLISION"),
            "63 号车（RUS）被处以 5 秒罚时。"
        )
        XCTAssertEqual(F1Localization.raceControlTranslation("DOUBLE YELLOW FLAG IN SECTOR 2"), "第 2 赛段双黄旗。")
        XCTAssertEqual(F1Localization.raceControlTranslation("SAFETY CAR IN THIS LAP"), "安全车将在本圈结束后返回维修区。")
        XCTAssertEqual(F1Localization.raceControlTranslation("RISK OF RAIN FOR F1 FREE PRACTICE 1 IS 0%"), "第一次练习赛降雨概率为 0%。")
    }

    func testMultipleCarIncidentAndUnknownMessageFallback() {
        let translated = F1Localization.raceControlTranslation("INCIDENT INVOLVING CARS 63 (RUS) AND 4 (NOR) UNDER INVESTIGATION")
        XCTAssertTrue(translated.contains("63 号车（RUS）、4 号车（NOR）"))
        XCTAssertTrue(translated.contains("赛会调查"))
        XCTAssertEqual(F1Localization.raceControlTranslation("A COMPLETELY NEW FIA MESSAGE"), "赛会通知。")
    }
}
