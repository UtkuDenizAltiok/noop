import XCTest
import UserNotifications
@testable import Strand

final class NotificationPermissionTests: XCTestCase {
    // The setup controls live in SwiftUI. Keep navigation independent of system permission callbacks.
    func testContinueNeverAsksForNotifications() throws {
        let wizard = try source("Onboarding/OnboardingWizard.swift")
        let navigation = try XCTUnwrap(wizard.range(of: "private func advance()"))
        let back = try XCTUnwrap(wizard.range(of: "private func back()"))
        XCTAssertLessThan(navigation.lowerBound, back.lowerBound)
        guard navigation.lowerBound < back.lowerBound else { return }
        let actions = wizard[navigation.lowerBound..<back.lowerBound]
        XCTAssertTrue(actions.contains("step = next"))
        XCTAssertFalse(actions.contains("UNUserNotificationCenter"))
        XCTAssertFalse(actions.contains("requestAuthorization"))
        XCTAssertTrue(wizard.contains("Button(\"Set up notifications\")"))
    }

    func testRearmingAnAlarmCannotPromptWithoutAnExplicitChoice() throws {
        let model = try source("App/AppModel.swift")
        let screen = try source("Screens/SmartAlarmView.swift")
        XCTAssertTrue(model.contains("applySmartAlarm(allowNotificationPrompt: Bool = false)"))
        XCTAssertTrue(model.contains("allowNotificationPrompt: allowNotificationPrompt"))
        XCTAssertTrue(model.contains("case .notDetermined where allowNotificationPrompt:"))
        XCTAssertTrue(screen.contains("model.applySmartAlarm(allowNotificationPrompt: true)"))
    }

    private func source(_ path: String) throws -> String {
        let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: repo.appendingPathComponent("Strand/" + path), encoding: .utf8)
    }
}
