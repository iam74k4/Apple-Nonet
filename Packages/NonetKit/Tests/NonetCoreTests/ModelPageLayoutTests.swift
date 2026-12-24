// 担当: core-model。ページのボタンの数（4・6・8・9・12）: 書式・数を変えたときの並べ直し・升目
import Foundation
import Testing
@testable import NonetCore

@Suite struct ModelPageLayoutTests {
    private func cell(_ title: String) -> Cell {
        Cell(title: title, icon: .text(String(title.prefix(1))), action: .keystroke(.key("a")))
    }

    @Test func aPageHasAsManyCellsAsItsLayout() {
        for layout in PageLayout.allCases {
            #expect(Page(layout: layout).cells.count == layout.slotCount)
        }
        #expect(Page().layout == .nine)
        #expect(Page(cells: Array(repeating: cell("a"), count: 20), layout: .twelve).cells.count == 12)
        #expect(PageLayout.allCases.map(\.gridShape.cellCount) == PageLayout.allCases.map(\.slotCount))
    }

    /// 9 のページは前と同じ書式（buttons を書かない）。ほかは buttons を書き、読めない数は近い数
    @Test func theLayoutRoundTripsAndNineIsNotWritten() throws {
        let nine = Page(cells: [cell("a")])
        let nineJSON = String(decoding: try JSONEncoder().encode(nine), as: UTF8.self)
        #expect(!nineJSON.contains("buttons"))
        let twelve = Page(cells: [cell("a"), nil, cell("c")], name: "多い", layout: .twelve)
        let data = try JSONEncoder().encode(twelve)
        #expect(String(decoding: data, as: UTF8.self).contains(#""buttons":12"#))
        #expect(try JSONDecoder().decode(Page.self, from: data) == twelve)
        let odd = try JSONDecoder().decode(Page.self, from: Data(#"{"cells":[],"buttons":7}"#.utf8))
        #expect(odd.layout == .eight)
        #expect(odd.cells.count == 8)
        let broken = try JSONDecoder().decode(Page.self, from: Data(#"{"cells":[],"buttons":"many"}"#.utf8))
        #expect(broken.layout == .nine)
        #expect(PageLayout(nearest: 5) == .six)
        #expect(PageLayout(nearest: 100) == .twelve)
        #expect(PageLayout(nearest: 0) == .four)
    }

    /// ボードの升目: 4 は 2×2、6 は 3×2、8 は 4×2、9 は 3×3、12 は 4×3（トラックパッドと同じ横長）
    @Test func theGridShapes() {
        #expect(PageLayout.four.gridShape == GridShape(columns: 2, rows: 2))
        #expect(PageLayout.six.gridShape == GridShape(columns: 3, rows: 2))
        #expect(PageLayout.eight.gridShape == GridShape(columns: 4, rows: 2))
        #expect(PageLayout.nine.gridShape == GridShape(columns: 3, rows: 3))
        #expect(PageLayout.twelve.gridShape == GridShape(columns: 4, rows: 3))
    }

    /// 数を変えても、ボードの上の場所（行と列）をできるだけ保つ。入らないマスは、空いている場所へ番号の順に入れる
    @Test func resizingKeepsThePlacesOnTheBoard() {
        // 9（3×3）: 上の真ん中（1）に a、右の真ん中（5）に b、左上（0）に c、真ん中（4）に d
        var cells: [Cell?] = Array(repeating: nil, count: 9)
        cells[1] = cell("a")
        cells[5] = cell("b")
        cells[0] = cell("c")
        cells[4] = cell("d")
        let nine = Page(cells: cells, name: "p")
        let twelve = nine.resized(to: .twelve)
        #expect(twelve.layout == .twelve)
        #expect(twelve.name == "p")
        // 12（4×3）でも同じ行と列: 左上・上の左から2つ目・2行目の左から2つ目と3つ目
        #expect(twelve.cells.map { $0?.title } == ["c", "a", nil, nil, nil, "d", "b", nil, nil, nil, nil, nil])
        // 戻すと元どおり
        #expect(twelve.resized(to: .nine) == nine)
        // 4（2×2）には中身が4つなので入る。左上の 2×2 にあった c・a・d はそのまま、入らない b は空いている場所へ
        #expect(nine.canResize(to: .four))
        #expect(nine.resized(to: .four).cells.map { $0?.title } == ["c", "a", "b", "d"])
        // 中身が多すぎる数にはできない
        let full = Page(cells: (0..<9).map { cell("\($0)") })
        #expect(!full.canResize(to: .eight))
        #expect(full.canResize(to: .twelve))
        #expect(nine.resized(to: .nine) == nine)
        // 9 → 12 は、どのマスも同じ行と列に残る
        #expect(full.resized(to: .twelve).cells.map { $0?.title } == ["0", "1", "2", nil, "3", "4", "5", nil, "6", "7", "8", nil])
    }

    /// 入りきらない分は、番号の順（左上から右へ、上の行から）の後ろから、今の数のページへ
    @Test func splittingMovesTheRestToAnotherPage() {
        let full = Page(cells: (0..<9).map { cell("\($0)") }, name: "p")
        let (kept, overflow) = full.split(to: .four)
        #expect(kept.layout == .four && kept.name == "p")
        #expect(kept.cells.map { $0?.title } == ["0", "1", "2", "3"])
        #expect(overflow?.layout == .nine)
        #expect(overflow?.name == nil)
        #expect(overflow?.cells.compactMap { $0?.title } == ["4", "5", "6", "7", "8"])
        // 入りきるなら移さない
        #expect(full.split(to: .twelve).overflow == nil)
        var configuration = NonetConfiguration(profiles: [Profile(kind: .global, pages: [full])]).validated()
        let id = configuration.globalProfile.id
        #expect(!configuration.canSetPageLayout(.four, at: 0, profileID: id))
        #expect(configuration.canSetPageLayout(.four, at: 0, profileID: id, movingOverflow: true))
        let moved = configuration.setPageLayout(.four, at: 0, profileID: id, movingOverflow: true)
        #expect(moved)
        #expect(configuration.globalProfile.pages.count == 2)
        #expect(configuration.globalProfile.pages.map(\.filledCount) == [4, 5])
    }

    @Test func theConfigurationChangesTheLayoutOnlyWhenEverythingFits() throws {
        let profile = Profile(kind: .global, pages: [Page(cells: (0..<9).map { cell("\($0)") })])
        var configuration = NonetConfiguration(profiles: [profile]).validated()
        let id = configuration.globalProfile.id
        let tooFew = configuration.setPageLayout(.six, at: 0, profileID: id)
        #expect(!tooFew)
        #expect(configuration.globalProfile.pages[0].layout == .nine)
        let twelve = configuration.setPageLayout(.twelve, at: 0, profileID: id)
        #expect(twelve)
        #expect(configuration.globalProfile.pages[0].layout == .twelve)
        // HUD に渡すページにもボタンの数が付く
        #expect(configuration.resolvedPages(frontmostBundleID: nil).first?.layout == .twelve)
        // 保存して読み直しても同じ
        let data = try JSONEncoder().encode(configuration)
        let decoded = try JSONDecoder().decode(NonetConfiguration.self, from: data)
        #expect(decoded.globalProfile.pages[0].layout == .twelve)
        // 12 にしても、番号の順（左上から右へ、上の行から）は変わらない
        #expect(decoded.globalProfile.pages[0].cells.compactMap { $0?.title } == (0..<9).map { "\($0)" })
    }

    /// どの数のページでも、エンジンの升目はボードと同じ並び（マスの中央は、そのマス）
    @Test func theEngineGridMatchesTheBoard() {
        for layout in PageLayout.allCases {
            let shape = layout.gridShape
            let grid = SessionConfiguration(pageShapes: [shape]).grid(forPage: 0)
            for index in 0..<layout.slotCount {
                let x = (Double(index % shape.columns) + 0.5) / Double(shape.columns)
                let y = 1 - (Double(index / shape.columns) + 0.5) / Double(shape.rows)
                #expect(grid.cell(x: x, y: y) == index, "\(layout) \(index)")
                #expect(!grid.isInBoundaryBand(x: x, y: y))
            }
        }
    }
}
