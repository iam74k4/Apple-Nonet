// 担当: engine。ボタンの数が 9 でないページ: ボードはその数の升目になり、トラックパッドの同じ場所をタップして実行する
import Foundation
@testable import NonetCore
import Testing

@MainActor
@Suite struct ControllerPageLayoutTests {
    static func cells(_ count: Int) -> [Cell] {
        (0..<count).map { Cell(title: "ボタン\($0)", icon: .text("\($0)"), action: .keystroke(.key("\($0 % 10)", [.command]))) }
    }

    /// グローバルが 12 のボタンのページ（全部に中身）と、6 のページ
    static func configuration() -> NonetConfiguration {
        let global = Profile(kind: .global, pages: [
            Page(cells: cells(12), layout: .twelve),
            Page(cells: cells(6), layout: .six),
        ])
        return NonetConfiguration(profiles: [global]).validated()
    }

    @Test("12 のページ: 4×3 の升目で、置いた場所のマスを光らせ、タップしたマスを実行する", arguments: [0, 3, 7, 11])
    func twelveButtons(cell: Int) async throws {
        let h = try ControllerHarness(configuration: Self.configuration(), frontmost: nil)
        h.start()
        h.open()
        #expect(h.hud.current?.layout == .twelve)
        #expect(h.hud.current?.cells.count == 12)
        let shape = PageLayout.twelve.gridShape
        h.touch(on: cell, in: shape)
        #expect(h.hud.current?.highlightedIndex == cell)
        h.advance(0.08)
        h.lift()
        await h.settle()
        #expect(h.performer.actions == [Self.cells(12)[cell].action])
    }

    @Test("ページを送ると、次のページのボタンの数の升目で押す")
    func pagingSwitchesTheLayout() async throws {
        let h = try ControllerHarness(configuration: Self.configuration(), frontmost: nil)
        h.start()
        h.open()
        h.nextPage()
        #expect(h.hud.current?.layout == .six)
        #expect(h.hud.current?.cells.count == 6)
        // 6 は 3×2。右下のマスは 5
        h.tap(5, in: PageLayout.six.gridShape)
        await h.settle()
        #expect(h.performer.actions == [Self.cells(6)[5].action])
    }
}
