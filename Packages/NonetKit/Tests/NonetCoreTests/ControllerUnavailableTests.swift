// 担当: engine。開けないとき（アクセシビリティの許可なし・パスワードの入力中）の扱い
import Foundation
import Testing
@testable import NonetCore

@MainActor
@Suite struct ControllerUnavailableTests {
    typealias F = ControllerFixtures

    // MARK: アクセシビリティの許可なし

    /// 許可が無い間は開けない。呼ぶ合図（4本指のタップ）には、開けない理由とどこで直すかをトーストと触覚で知らせる。
    /// 同じ理由のトーストは refusalToastInterval に1回まで（触覚は毎回）。1本の指のタップには何もしない
    @Test func withoutAccessibilityASummonExplainsWhy() async throws {
        let h = try ControllerHarness()
        h.permissions.isAccessibilityGranted = false
        h.start()
        h.tap(2)
        #expect(h.hud.toasts.isEmpty)
        #expect(h.haptics.plays.isEmpty)

        h.summon()
        h.tap(2)
        await h.settle()
        #expect(h.hud.shown.isEmpty)
        #expect(h.keyboard.suppressionChanges.isEmpty)
        #expect(h.performer.calls.isEmpty)
        #expect(h.controller.lastExecution == nil)
        #expect(h.haptics.events == [.rejected])
        #expect(h.hud.toasts == [ControllerPresentation.accessibilityNeededToast(isMenuBarIconVisible: true)])

        h.summon()
        #expect(h.haptics.events == [.rejected, .rejected])
        #expect(h.hud.toasts.count == 1)
        h.advance(NonetController.refusalToastInterval)
        h.summon()
        #expect(h.hud.toasts.count == 2)
    }

    /// 許可されたら、そのまま開ける（知らせは出さない）
    @Test func grantingAccessibilityLetsTheNextSummonOpen() async throws {
        let h = try ControllerHarness()
        h.permissions.isAccessibilityGranted = false
        h.start()
        h.permissions.isAccessibilityGranted = true
        h.advance(NonetController.pollInterval)
        #expect(h.controller.status == .running)
        h.run(2)
        await h.settle()
        #expect(h.performer.actions == [F.closeTab.action])
        #expect(h.hud.toasts.isEmpty)
    }

    // MARK: パスワードの入力中

    @Test func secureInputExplainsWhyNothingOpens() throws {
        let h = try ControllerHarness()
        h.permissions.isSecureInputActive = true
        h.start()
        h.summon()
        #expect(h.hud.shown.isEmpty)
        #expect(h.haptics.events == [.rejected])
        #expect(h.hud.toasts == [ControllerPresentation.secureInputToast])

        // パスワード欄から離れたら、すぐに開ける
        h.permissions.isSecureInputActive = false
        h.summon()
        #expect(h.hud.shown.count == 1)
        h.closeIfOpen()
    }

    /// キーを記録している間（設定）は開かず、何も知らせない
    @Test func recordingKeysSaysNothing() throws {
        let h = try ControllerHarness()
        h.permissions.isSecureInputActive = true
        h.start()
        h.controller.isRecordingKeys = true
        h.summon()
        #expect(h.hud.toasts.isEmpty)
        #expect(h.haptics.plays.isEmpty)
    }
}
