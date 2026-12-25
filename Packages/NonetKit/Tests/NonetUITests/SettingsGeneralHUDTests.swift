// 担当: ui-settings。一般の「使い方とボード」: ボードの大きさ・使い方の説明・説明の文
import AppKit
import NonetCore
@testable import NonetUI
import SwiftUI
import Testing

@Suite struct SettingsGeneralHUDTextTests {
    /// docs/user-guide.md の「設定（一般）」と同じ名前
    @Test func namesMatchTheUserGuide() {
        #expect(SettingsText.hudLargeTitle == L10n.ui("大きく表示"))
        #expect(SettingsText.hudLargeDetail == L10n.ui("ボードと画面の下の通知を 1.25 倍にします"))
        #expect(SettingsText.hapticsDetail == L10n.ui("開いたとき・ボタンに触れたとき・実行したときに、トラックパッドが軽く振動します（感圧タッチのトラックパッドだけ）"))
    }
}

@Suite(.serialized) @MainActor struct SettingsGeneralHUDTests {
    @Test func theHUDSizeIsSavedImmediately() throws {
        let h = try SettingsHarness()
        #expect(h.model.settings.hudScale == .standard)
        h.model.setSetting(\.hudScale, .extraLarge)
        #expect(h.controller.configuration.settings.hudScale == .extraLarge)
        #expect(try h.saved()?.settings.hudScale == .extraLarge)
    }

    /// 一般のタブは、スイッチだけ（開き方に選ぶものは無い）。選択・ポップアップ・スライダーは無い（iTerm2 が入っていなければ）
    @Test func theGeneralTabHasOnlySwitches() async throws {
        _ = NSApplication.shared
        let h = try SettingsHarness()
        let size = CGSize(width: 640, height: 1400)
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let hosting = NSHostingView(rootView: SettingsGeneralView(model: h.model).frame(width: size.width, height: size.height))
        hosting.frame = NSRect(origin: .zero, size: size)
        window.contentView = hosting
        defer {
            window.contentView = nil
            window.close()
        }
        hosting.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(80))
        hosting.layoutSubtreeIfNeeded()

        func walk(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(walk) }
        let segments = walk(hosting).compactMap { $0 as? NSSegmentedControl }.map { control in
            (0..<control.segmentCount).map { control.label(forSegment: $0) ?? "" }
        }
        // 開き方（4本指のタップ）とボードの場所（画面の中央）に、選ぶものは無い
        #expect(segments.isEmpty)
        #expect(!walk(hosting).contains { $0 is NSPopUpButton })
        #expect(!walk(hosting).contains { $0 is NSSlider })
    }
}

/// 「ターミナルで実行」のアプリ（GlobalSettings.terminalApp）。iTerm2 が入っているときだけ選べる
@Suite(.serialized) @MainActor struct SettingsGeneralTerminalAppTests {
    static let iTerm2 = AppReference(bundleID: TerminalApp.iTerm2.bundleID, name: "iTerm")

    @Test func iTerm2IsAChoiceOnlyWhenInstalledOrChosen() {
        #expect(SettingsText.terminalChoices(current: .terminal) { _ in false } == [.terminal])
        #expect(SettingsText.terminalChoices(current: .terminal) { $0 == TerminalApp.iTerm2.bundleID } == [.terminal, .iTerm2])
        // 選んだ後に消しても、選んだまま見せる
        #expect(SettingsText.terminalChoices(current: .iTerm2) { _ in false } == [.terminal, .iTerm2])
        #expect(TerminalApp.allCases.map(SettingsText.name) == [L10n.ui("ターミナル"), "iTerm2"])
    }

    @Test func theChoiceIsSavedImmediately() throws {
        let h = try SettingsHarness()
        h.model.setSetting(\.terminalApp, .iTerm2)
        #expect(h.controller.configuration.settings.terminalApp == .iTerm2)
        #expect(try h.saved()?.settings.terminalApp == .iTerm2)
    }

    /// iTerm2 が入っていれば、一般のタブに「ターミナル」「iTerm2」の選択が出る
    @Test func theRowAppearsWhenITerm2IsInstalled() async throws {
        _ = NSApplication.shared
        let h = try SettingsHarness()
        h.installed.apps.append(Self.iTerm2)
        let size = CGSize(width: 640, height: 1400)
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let hosting = NSHostingView(rootView: SettingsGeneralView(model: h.model).frame(width: size.width, height: size.height))
        hosting.frame = NSRect(origin: .zero, size: size)
        window.contentView = hosting
        defer {
            window.contentView = nil
            window.close()
        }
        hosting.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(80))
        hosting.layoutSubtreeIfNeeded()

        func walk(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(walk) }
        let segments = walk(hosting).compactMap { $0 as? NSSegmentedControl }.map { control in
            (0..<control.segmentCount).map { control.label(forSegment: $0) ?? "" }
        }
        #expect(segments.contains(TerminalApp.allCases.map(SettingsText.name)))
        #expect(!walk(hosting).contains { $0 is NSPopUpButton })
    }
}
