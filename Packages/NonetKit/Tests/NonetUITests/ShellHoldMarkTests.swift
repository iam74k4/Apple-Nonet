// 担当: ui-shell。もう一度タップして確かめてから実行するマス（HUDCell.requiresHold）の印と読み上げ
import CoreGraphics
import NonetCore
@testable import NonetUI
import Testing

@Suite("HUD: 確かめてから実行するマスの印")
@MainActor
struct ShellHoldMarkTests {
    static func model(highlighted: Int?) -> HUDModel {
        let cells: [HUDCell?] = [
            HUDCell(title: "ミュート", icon: .symbol("mic.slash"), detail: "⇧⌘A"),
            nil, nil, nil, nil, nil, nil, nil,
            HUDCell(title: "録画", icon: .symbol("record.circle"), detail: "⇧⌘R", requiresHold: true),
        ]
        return HUDModel(title: "Zoom", pageIndex: 0, pageCount: 1, cells: cells, highlightedIndex: highlighted)
    }

    @Test func theFlagIsOffByDefault() {
        #expect(!HUDCell(title: "t", icon: .symbol("star")).requiresHold)
    }

    /// マスの VoiceOver の値: 確かめるマスだけ「もう一度タップして実行」。印の無いマスと空きマスは値を読まない
    @Test func theCellValueSaysToTapAgain() {
        let model = Self.model(highlighted: nil)
        #expect(HUDAnnouncement.cellValue(model.cells[8]) == L10n.ui("もう一度タップして実行"))
        #expect(HUDAnnouncement.cellValue(model.cells[0]).isEmpty)
        #expect(HUDAnnouncement.cellValue(nil).isEmpty)
    }

    /// 1回目のタップでは実行しないので、なぜ実行しなかったかが分かるように、指の下のマスの読み上げに添える
    @Test func theHighlightedConfirmCellSaysItNeedsASecondTap() {
        let record = L10n.ui("\("録画")、\("⇧⌘R")、\(L10n.ui("右下"))")
        #expect(HUDAnnouncement.highlighted(in: Self.model(highlighted: 8)) == L10n.ui("\(record)、\(L10n.ui("もう一度タップして実行"))"))
        // 印の無いマスはこれまでどおり
        #expect(HUDAnnouncement.highlighted(in: Self.model(highlighted: 0)) == L10n.ui("\("ミュート")、\("⇧⌘A")、\(L10n.ui("左上"))"))
        let moved = HUDAnnouncement.announcement(from: Self.model(highlighted: 0), to: Self.model(highlighted: 8))
        #expect(moved?.hasSuffix(L10n.ui("もう一度タップして実行")) == true)
    }

    /// 1回押して確かめ待ちになったマスは、色を変えて「もう一度タップ」と出す（HUDCellState.armed）
    @Test func theArmedCellWaitsForTheSecondTap() {
        var armed = Self.model(highlighted: nil)
        armed.armedIndex = 8
        #expect(HUDCellState(model: armed, index: 8) == .armed)
        #expect(HUDCellState(model: Self.model(highlighted: nil), index: 8) == .idle)
        #expect(HUDAnnouncement.announcement(from: Self.model(highlighted: nil), to: armed) == HUDAnnouncement.armedAnnouncement)
    }

    /// 印を付けても、確かめ待ちになっても HUD の大きさは変わらない。印は HUD の大きさの設定に合わせる
    @Test func theBadgeDoesNotChangeTheLayout() {
        #expect(HUDLayout.size(for: Self.model(highlighted: 8)) == HUDLayout.size(for: Self.model(highlighted: nil)))
        #expect(HUDLayout.size(for: Self.model(highlighted: 8)) == HUDLayout.size(for: ShellHUDTests.model()))
        var armed = Self.model(highlighted: nil)
        armed.armedIndex = 8
        #expect(HUDLayout.size(for: armed) == HUDLayout.size(for: Self.model(highlighted: nil)))
        #expect(HUDMetrics(scale: 1.5).badgeSize == HUDMetrics(scale: 1).badgeSize * 1.5)
    }
}
