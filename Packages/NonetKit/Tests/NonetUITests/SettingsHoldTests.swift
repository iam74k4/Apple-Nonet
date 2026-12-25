// 担当: ui-settings。インスペクタの「もう一度タップして実行」（Cell.requiresHold）
import Foundation
import NonetCore
@testable import NonetUI
import Testing

@Suite @MainActor struct SettingsHUDOnlyTests {
    private func harness() throws -> SettingsHarness {
        let h = try SettingsHarness()
        h.model.undoManager.groupsByEvent = false
        return h
    }

    @Test func theCheckboxTurnsTheFlagOnAndOffAndIsSaved() throws {
        let h = try harness()
        let safari = try #require(h.model.selectedProfile.pages[0].cells[0])
        #expect(!safari.requiresHold)

        h.model.setRequiresHold(true, ofCell: safari.id)
        #expect(h.model.selectedProfile.pages[0].cells[0]?.requiresHold == true)
        #expect(try h.saved()?.globalProfile.pages[0].cells[0]?.requiresHold == true)
        // ほかの中身は変えない
        #expect(h.model.selectedProfile.pages[0].cells[0]?.action == safari.action)
        #expect(h.model.selectedProfile.pages[0].cells[0]?.title == safari.title)

        h.model.setRequiresHold(false, ofCell: safari.id)
        #expect(try h.saved()?.globalProfile.pages[0].cells[0]?.requiresHold == false)
    }

    @Test func turningTheFlagOnCanBeUndone() throws {
        let h = try harness()
        let safari = try #require(h.model.selectedProfile.pages[0].cells[0])
        h.model.setRequiresHold(true, ofCell: safari.id)
        h.model.closeEditGroup()
        #expect(h.model.undoManager.canUndo)
        h.model.undoManager.undo()
        #expect(h.model.selectedProfile.pages[0].cells[0]?.requiresHold == false)
    }

    /// 種類を切り替えても、アクションを差し替えても印は残る（マスの性質で、アクションの中身ではない）
    @Test func changingTheActionKeepsTheFlag() throws {
        let h = try harness()
        let safari = try #require(h.model.selectedProfile.pages[0].cells[0])
        h.model.setRequiresHold(true, ofCell: safari.id)
        h.model.changeKind(ofCell: safari.id, to: .openURL)
        #expect(h.model.selectedProfile.pages[0].cells[0]?.action.kind == .openURL)
        #expect(h.model.selectedProfile.pages[0].cells[0]?.requiresHold == true)
    }

    /// 覚えていた「ゴミ箱に入れる」に種類を切り替えて戻したら、選んだときと同じく、もう一度タップして実行にする（途中で外していても）
    @Test func switchingBackToTrashRequiresAHoldAgain() throws {
        let h = try harness()
        let safari = try #require(h.model.selectedProfile.pages[0].cells[0])
        h.model.changeKind(ofCell: safari.id, to: .file)
        h.model.chooseFileOperation(.trash, forCell: safari.id)
        #expect(h.model.selectedProfile.pages[0].cells[0]?.requiresHold == true)
        h.model.changeKind(ofCell: safari.id, to: .keystroke)
        h.model.setRequiresHold(false, ofCell: safari.id)
        h.model.changeKind(ofCell: safari.id, to: .file)
        #expect(FileAction.content(of: try #require(h.model.selectedProfile.pages[0].cells[0]).action)?.operation == .trash)
        #expect(h.model.selectedProfile.pages[0].cells[0]?.requiresHold == true)
    }

    /// 名前は「。」で終えない。説明はどの文も「。」で終える。2回タップすることを言い、「長押し」とは言わない
    @Test func theWording() {
        #expect(SettingsText.holdTitle == L10n.ui("もう一度タップして実行"))
        #expect(!SettingsText.holdTitle.hasSuffix("。"))
        #expect(SettingsText.holdDetail == L10n.ui("1回目のタップでは実行せず、ボタンの色が変わります。同じボタンをもう一度タップすると実行します。押し間違えると困るボタン（送信・ゴミ箱に入れるなど）に。"))
        // テストは英語でも走る（英語の訳は "." で終わる）
        #expect(SettingsText.holdDetail.hasSuffix("。") || SettingsText.holdDetail.hasSuffix("."))
        #expect(!SettingsText.holdDetail.contains("長押し"))
    }

    /// グリッドのマスと HUD のマスは、同じ値を VoiceOver で読む（設定のチェックボックスと同じ文言）。印の無いマスは何も読まない
    @Test func theBadgeIsReadAsAValue() {
        #expect(HoldMark.accessibilityValue(requiresHold: true) == L10n.ui("もう一度タップして実行"))
        #expect(HoldMark.accessibilityValue(requiresHold: true) == SettingsText.holdTitle)
        #expect(HoldMark.accessibilityValue(requiresHold: false).isEmpty)
    }

    /// 印は、2回押すことを表す記号
    @Test func theBadgeSymbol() {
        #expect(HoldMark.symbol == "2.circle.fill")
    }
}
