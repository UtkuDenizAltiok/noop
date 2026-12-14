import XCTest
import StrandAnalytics
@testable import Strand

/// Pins the nap questions' rules (`NapQuestions`): a nap already answered, or overlapping a recorded night or nap,
/// is never asked; of two overlapping candidates the longer is asked; only windows centred in the day and ended
/// at least 20 minutes ago are looked at.
final class NapQuestionsTests: XCTestCase {

    private func napQ(_ start: Int, _ end: Int) -> NapCandidate {
        NapCandidate(start: start, end: end, meanHr: 58, confidence: 0.6)
    }

    func testOnlyNewNonOverlappingNapsAreAsked() {
        let t = 1_800_000_000
        let answered = napQ(t, t + 1800)
        let duringNight = napQ(t + 10_000, t + 11_800)
        let short = napQ(t + 20_000, t + 21_500)
        let longer = napQ(t + 20_500, t + 23_000)
        let alone = napQ(t + 40_000, t + 41_800)
        let asked = NapQuestions.newQuestions([alone, longer, short, duringNight, answered],
                                              answered: [NapQuestions.id(answered)],
                                              recorded: [(start: t + 9_000, end: t + 12_000)])
        XCTAssertEqual(asked, [longer, alone])
    }

    func testOnlyDaytimeWindowsThatHaveSettledAreLookedAt() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let midnight = 1_800_000_000 - (1_800_000_000 % 86_400)
        let now = midnight + 18 * 3600                                  // 18:00
        let starts = NapQuestions.windowStarts(now: now, calendar: calendar)
        XCTAssertFalse(starts.isEmpty)
        for start in starts {
            let centreHour = ((start + NapQuestions.windowSeconds / 2) % 86_400) / 3600
            XCTAssertTrue((9..<21).contains(centreHour), "window centred at \(centreHour):00")
            XCTAssertLessThanOrEqual(start + NapQuestions.windowSeconds, now - NapQuestions.settleSeconds)
        }
    }

    func testOneRoundedQuestionPerLocalDayAndExplicitAnswers() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Europe/London"))
        let now = Date(timeIntervalSince1970: 1_800_000_000 + 10 * 3600)
        let t = Int(calendar.startOfDay(for: now).timeIntervalSince1970)
        let first = napQ(t + 36000, t + 37500)
        let next = napQ(t + 41000, t + 43000)
        XCTAssertEqual(NapQuestions.roundedMiddle(first), t + 36900)
        for answer: NapQuestions.Answer in [.yes, .no, .unsure] {
            let suite = UUID().uuidString
            let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
            defer { defaults.removePersistentDomain(forName: suite) }
            XCTAssertNil(NapQuestions.offer([napQ(t - 4000, t - 1000)], now: now, calendar: calendar, defaults: defaults))
            XCTAssertEqual(NapQuestions.offer([first], now: now, calendar: calendar, defaults: defaults), first)
            XCTAssertEqual(NapQuestions.offer([first, next], now: now, calendar: calendar, defaults: defaults), first)
            XCTAssertNil(NapQuestions.offer([next], now: now, calendar: calendar, defaults: defaults))
            NapQuestions.markAnswered(first, answer: answer, now: now, defaults: defaults)
            XCTAssertNil(NapQuestions.offer([first, next], now: now, calendar: calendar, defaults: defaults))
            XCTAssertEqual(NapQuestions.feedback(in: defaults).first?.answer, answer)
            XCTAssertEqual(NapQuestions.feedback(in: defaults).first?.candidate, first)
            let tomorrow = napQ(t + 86400 + 36000, t + 86400 + 37500)
            XCTAssertEqual(NapQuestions.offer([tomorrow], now: now.addingTimeInterval(86400),
                                               calendar: calendar, defaults: defaults), tomorrow)
        }
    }
}
