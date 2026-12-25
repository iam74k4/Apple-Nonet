// 担当: ui-settings。ページの「ボタンの数」（4・6・8・9・12）
import CoreGraphics
import Foundation
import NonetCore
@testable import NonetUI
import Testing

@Suite @MainActor struct SettingsPageLayoutTests {
    private func harness() throws -> SettingsHarness {
        let h = try SettingsHarness()
        h.model.undoManager.groupsByEvent = false
        return h
    }

    @Test func changingTheCountKeepsTheButtonsAndCanBeUndone() throws {
        let h = try harness()
        let before = h.model.currentPage
        let titles = before.cells.compactMap { $0?.title }
        h.model.setPageLayout(.twelve)
        #expect(h.model.currentPage.layout == .twelve)
        #expect(h.model.currentPage.cells.count == 12)
        #expect(Set(h.model.currentPage.cells.compactMap { $0?.title }) == Set(titles))
        #expect(try h.saved()?.globalProfile.pages[0].layout == .twelve)
        #expect(h.model.undoManager.canUndo)
        h.model.undoManager.undo()
        #expect(h.model.currentPage == before)
    }

    private func fillCurrentPage(_ h: SettingsHarness) {
        for index in h.model.currentPage.cells.indices where h.model.currentPage.cells[index] == nil {
            let profileID = h.model.selectedProfile.id
            let page = h.model.pageIndex
            h.model.controller.update {
                $0.setCell(Cell(title: "x\(index)", icon: .text("x"), action: .keystroke(.key("x"))), at: CellAddress(page: page, index: index), profileID: profileID)
            }
        }
    }

    /// 入りきらない数にすると、入りきらない分をすぐ後ろの新しいページへ移す（ボタンを消さない）。元に戻せる
    @Test func theButtonsThatDoNotFitMoveToANewPage() throws {
        let h = try harness()
        fillCurrentPage(h)
        let before = h.model.selectedProfile.pages
        try #require(before.count < Profile.maxPages)
        let titles = Set(h.model.currentPage.cells.compactMap { $0?.title })
        #expect(h.model.canSetPageLayout(.six))
        #expect(h.model.pageLayoutMovesOverflow(.six))
        #expect(!h.model.pageLayoutMovesOverflow(.twelve))
        h.model.setPageLayout(.six)
        let pages = h.model.selectedProfile.pages
        #expect(pages.count == before.count + 1)
        #expect(pages[h.model.pageIndex].layout == .six)
        #expect(pages[h.model.pageIndex].filledCount == 6)
        #expect(pages[h.model.pageIndex + 1].filledCount == 3)
        let moved = Set(pages[h.model.pageIndex].cells.compactMap { $0?.title } + pages[h.model.pageIndex + 1].cells.compactMap { $0?.title })
        #expect(moved == titles)
        #expect(h.model.gridMessage == SettingsText.pageLayoutMovedOverflow(count: 3, toPage: h.model.pageIndex + 1))
        h.model.undoManager.undo()
        #expect(h.model.selectedProfile.pages == before)
    }

    /// ページが上限なら、入りきらない数は選べない
    @Test func aCountThatCannotHoldTheButtonsIsRefusedWhenThePagesAreFull() throws {
        let h = try harness()
        while h.model.selectedProfile.pages.count < Profile.maxPages {
            let profileID = h.model.selectedProfile.id
            h.model.controller.update { _ = $0.addPage(profileID: profileID) }
        }
        fillCurrentPage(h)
        #expect(!h.model.canSetPageLayout(.eight))
        h.model.setPageLayout(.eight)
        #expect(h.model.currentPage.layout == .nine)
        #expect(h.model.gridMessage != nil)
        #expect(h.model.canSetPageLayout(.twelve))
    }

    /// 選んでいたマスは、詰め直した後も同じものを選ぶ
    @Test func theSelectionFollowsTheButton() throws {
        let h = try harness()
        let index = try #require(h.model.currentPage.cells.indices.last { h.model.currentPage.cells[$0] != nil })
        let id = h.model.currentPage.cells[index]?.id
        h.model.selectCell(index)
        h.model.setPageLayout(.twelve)
        #expect(h.model.selectedCell?.id == id)
    }

    /// 矢印キーは、どのボタンの数でも升目（PageLayout.gridShape）の隣へ移る。端では止まる
    @Test func arrowKeysMoveOnTheGrid() {
        // 4（横2 × 縦2）: 上の段が 0・1、下の段が 2・3
        #expect(SettingsGrid.neighbor(of: 0, .right, layout: .four) == 1)
        #expect(SettingsGrid.neighbor(of: 0, .down, layout: .four) == 2)
        #expect(SettingsGrid.neighbor(of: 1, .left, layout: .four) == 0)
        #expect(SettingsGrid.neighbor(of: 3, .up, layout: .four) == 1)
        #expect(SettingsGrid.neighbor(of: 0, .up, layout: .four) == 0)
        #expect(SettingsGrid.neighbor(of: 1, .right, layout: .four) == 1)
        // 6（横3 × 縦2）と 8（横4 × 縦2）
        #expect(SettingsGrid.neighbor(of: 2, .down, layout: .six) == 5)
        #expect(SettingsGrid.neighbor(of: 3, .left, layout: .six) == 3)
        #expect(SettingsGrid.neighbor(of: 4, .right, layout: .eight) == 5)
        #expect(SettingsGrid.neighbor(of: 7, .up, layout: .eight) == 3)
        // 12（横4 × 縦3）: 上の段の右端（3）は右へ行かず、下は 7。下の段（9）は下へ行かない
        #expect(SettingsGrid.neighbor(of: 3, .right, layout: .twelve) == 3)
        #expect(SettingsGrid.neighbor(of: 3, .down, layout: .twelve) == 7)
        #expect(SettingsGrid.neighbor(of: 5, .up, layout: .twelve) == 1)
        #expect(SettingsGrid.neighbor(of: 9, .down, layout: .twelve) == 9)
        // 9 は 3×3
        #expect(SettingsGrid.neighbor(of: 4, .left) == 3)
    }

    /// どのボタンの数でも: 右と左は同じ段の中だけ、上と下は同じ列の中だけを動く
    @Test(arguments: PageLayout.allCases)
    func theNeighborStaysOnTheRowOrTheColumn(layout: PageLayout) {
        let shape = layout.gridShape
        for index in 0..<layout.slotCount {
            let row = index / shape.columns
            let column = index % shape.columns
            #expect(SettingsGrid.neighbor(of: index, .left, layout: layout) == (column == 0 ? index : index - 1), "\(layout) \(index)")
            #expect(SettingsGrid.neighbor(of: index, .right, layout: layout) == (column == shape.columns - 1 ? index : index + 1), "\(layout) \(index)")
            #expect(SettingsGrid.neighbor(of: index, .up, layout: layout) == (row == 0 ? index : index - shape.columns), "\(layout) \(index)")
            #expect(SettingsGrid.neighbor(of: index, .down, layout: layout) == (row == shape.rows - 1 ? index : index + shape.columns), "\(layout) \(index)")
        }
    }

    /// 9 以外のページでも、矢印キーと、隣のマスとの入れ替えは、升目の向きに動く（8 は横4 × 縦2）
    @Test func theSelectionAndTheSwapFollowTheGrid() throws {
        let h = try harness()
        h.model.setPageLayout(.eight)
        // 上の段の右端（3）: 右へは行かず、下は 7
        h.model.selectCell(3)
        h.model.moveSelection(.right)
        #expect(h.model.selectedIndex == 3)
        h.model.moveSelection(.down)
        #expect(h.model.selectedIndex == 7)
        h.model.moveSelection(.down)
        #expect(h.model.selectedIndex == 7)
        h.model.moveSelection(.left)
        #expect(h.model.selectedIndex == 6)
        h.model.moveSelection(.up)
        #expect(h.model.selectedIndex == 2)
        // 範囲の外は、最後のマス
        h.model.selectCell(42)
        #expect(h.model.selectedIndex == 7)

        #expect(!h.model.canSwapCell(at: 3, .right))
        #expect(h.model.canSwapCell(at: 3, .down))
        #expect(!h.model.canSwapCell(at: 4, .left))
        #expect(h.model.canSwapCell(at: 4, .up))
        #expect(!h.model.canSwapCell(at: 7, .down))
        // ターミナル（上の段の左から3番目）を下へ: 同じ列の下の段（6）へ移り、移した先を選ぶ
        let terminal = try #require(h.model.currentPage.cells[2])
        h.model.swapCell(at: 2, .down)
        #expect(h.model.currentPage.cells[6] == terminal)
        #expect(h.model.currentPage.cells[2] == nil)
        #expect(h.model.selectedIndex == 6)
        #expect(h.model.undoManager.undoActionName == L10n.ui("マスの移動"))
        // 下の段からは、下へ動かない
        h.model.swapCell(at: 6, .down)
        #expect(h.model.currentPage.cells[6] == terminal)
    }

    /// 位置の呼び方（HUD の読み上げと同じ）: 9 は「左上」「中央」など、4 は四隅、6・8・12 は段と左からの番号
    @Test func positionsAreNamedByTheGrid() {
        #expect((0..<9).map { SettingsGrid.positionName($0, layout: .nine) } == [
            L10n.ui("左上"), L10n.ui("上"), L10n.ui("右上"),
            L10n.ui("左"), L10n.ui("中央"), L10n.ui("右"),
            L10n.ui("左下"), L10n.ui("下"), L10n.ui("右下"),
        ])
        #expect((0..<4).map { SettingsGrid.positionName($0, layout: .four) } == [L10n.ui("左上"), L10n.ui("右上"), L10n.ui("左下"), L10n.ui("右下")])
        // 6（横3 × 縦2）
        #expect(SettingsGrid.positionName(0, layout: .six) == L10n.ui("\(L10n.ui("上の段"))の左から \(1) 番目"))
        #expect(SettingsGrid.positionName(4, layout: .six) == L10n.ui("\(L10n.ui("下の段"))の左から \(2) 番目"))
        // 8（横4 × 縦2）
        #expect(SettingsGrid.positionName(3, layout: .eight) == L10n.ui("\(L10n.ui("上の段"))の左から \(4) 番目"))
        #expect(SettingsGrid.positionName(4, layout: .eight) == L10n.ui("\(L10n.ui("下の段"))の左から \(1) 番目"))
        // 12（横4 × 縦3）は、間に「中の段」
        #expect(SettingsGrid.positionName(5, layout: .twelve) == L10n.ui("\(L10n.ui("中の段"))の左から \(2) 番目"))
        #expect(SettingsGrid.positionName(11, layout: .twelve) == L10n.ui("\(L10n.ui("下の段"))の左から \(4) 番目"))
        // 設定のグリッドと HUD で同じ呼び方
        for layout in PageLayout.allCases {
            for index in 0..<layout.slotCount {
                #expect(SettingsGrid.positionName(index, layout: layout) == HUDAnnouncement.positionName(index, layout: layout), "\(layout) \(index)")
                #expect(!SettingsGrid.positionName(index, layout: layout).isEmpty, "\(layout) \(index)")
            }
        }
        // ページに無い番号は、呼び方が無い
        #expect(SettingsGrid.positionName(4, layout: .four).isEmpty)
        #expect(SettingsGrid.positionName(12, layout: .twelve).isEmpty)
        #expect(SettingsGrid.positionName(-1, layout: .six).isEmpty)
    }

    /// マスの名前と VoiceOver の読み上げも、そのページの呼び方で言う
    @Test func cellNamesFollowTheLayout() {
        let topRight = L10n.ui("右上")
        #expect(SettingsGrid.cellName(1, layout: .four) == L10n.ui("マス \(2)（\(topRight)）"))
        let middle = L10n.ui("\(L10n.ui("中の段"))の左から \(3) 番目")
        #expect(SettingsGrid.cellName(6, layout: .twelve) == L10n.ui("マス \(7)（\(middle)）"))
        let position = L10n.ui("\(7)番目のマス（\(middle)）")
        #expect(SettingsGrid.accessibilityLabel(index: 6, cell: nil, layout: .twelve) == L10n.ui("\(position)：空き"))
        let cell = SettingsFixtures.key("ビルド", .key("b", .command))
        #expect(SettingsGrid.accessibilityLabel(index: 6, cell: cell, layout: .twelve) == L10n.ui("\(position)：\("ビルド")、\("⌘B")"))
    }

    /// ボタンの数のメニュー: 題名は「ボタン 9」、項目は数と升目（横 × 縦）。入りきらない分を移すときは、そう添える
    @Test func theLayoutMenuNamesTheGrid() {
        #expect(SettingsText.pageLayoutTitle(.nine) == L10n.ui("ボタン \(9)"))
        #expect(SettingsText.pageLayoutChoice(.four) == L10n.ui("\(4)（横\(2) × 縦\(2)）"))
        #expect(SettingsText.pageLayoutChoice(.nine) == L10n.ui("\(9)（横\(3) × 縦\(3)）"))
        #expect(SettingsText.pageLayoutChoice(.twelve) == L10n.ui("\(12)（横\(4) × 縦\(3)）"))
        #expect(SettingsText.pageLayoutChoiceMovingOverflow(.six) == L10n.ui("\(SettingsText.pageLayoutChoice(.six))、残りは新しいページへ"))
    }

    /// 初回の案内の練習: どのボタンの数でも、ボードの真ん中に近いボタンから選んでもらい（同じ近さなら番号の若いほう）、位置はそのページの呼び方で言う
    @Test func thePracticeFollowsTheLayout() throws {
        // 4 はどれも同じ近さ、12 は中の段の内側の2つ、9 は中央から
        #expect(OnboardingPracticePage.runPreference(for: .four) == [0, 1, 2, 3])
        #expect(Array(OnboardingPracticePage.runPreference(for: .twelve).prefix(2)) == [5, 6])
        #expect(OnboardingPracticePage.runPreference(for: .nine) == [4, 1, 3, 5, 7, 0, 2, 6, 8])
        let cells = (0..<4).map { Cell(title: "b\($0)", icon: .text("b"), action: .keystroke(.key("b"))) }
        let page = ResolvedPage(profileID: UUID(), profileName: "グローバル", pageIndex: 0, cells: cells, layout: .four)
        let practice = try #require(OnboardingPracticePage(page))
        #expect(practice.titles.count == 4)
        #expect(practice.runTarget.index == 0)
        #expect(practice.runTarget.positionName == L10n.ui("左上"))
    }

    /// ボードの枠の中のマス: どのボタンの数でも枠に収まり、隣と重ならず、左上から右へ・上の段から並ぶ
    @Test(arguments: PageLayout.allCases)
    func theCellsFillTheBoardInGridOrder(layout: PageLayout) {
        let size = CGSize(width: 616, height: 361)
        let bounds = CGRect(origin: .zero, size: size).insetBy(dx: -0.5, dy: -0.5)
        let spacing = SettingsBoardLayout.spacing
        let columns = layout.gridShape.columns
        let cell = SettingsBoardLayout.cellSize(for: layout, in: size)
        #expect(cell.width > 0 && cell.height > 0)
        let frames = (0..<layout.slotCount).map { SettingsBoardLayout.cellFrame($0, layout: layout, in: size) }
        for (index, frame) in frames.enumerated() {
            #expect(frame.size == cell, "\(index)")
            #expect(bounds.contains(frame), "\(index)")
            for other in frames[(index + 1)...] {
                #expect(!frame.intersects(other), "\(index)")
            }
            guard index > 0 else { continue }
            let previous = frames[index - 1]
            if index % columns == 0 {
                // 段の最初のマスは左端に戻り、前の段のすぐ下（間は spacing）
                #expect(frame.minX == 0, "\(index)")
                #expect(abs(frame.minY - (previous.maxY + spacing)) < 0.5, "\(index)")
            } else {
                // 同じ段では、前のマスのすぐ右
                #expect(frame.minY == previous.minY, "\(index)")
                #expect(abs(frame.minX - (previous.maxX + spacing)) < 0.5, "\(index)")
            }
        }
        // 最初のマスは枠の左上、最後のマスは右下の角まで
        #expect(frames[0].origin == CGPoint.zero)
        let last = frames[frames.count - 1]
        #expect(abs(last.maxX - size.width) < 0.5 && abs(last.maxY - size.height) < 0.5)
    }
}
