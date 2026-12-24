// 担当: engine。「画面に置く」のマスを光らせている間の置く枠のプレビューと、離したときの実行
import CoreGraphics
import Foundation
@testable import NonetCore
import Testing

@MainActor
@Suite struct ControllerPlaceWindowTests {
    typealias F = ControllerFixtures

    static let leftCell = Cell(title: "左半分", icon: .symbol(WindowRegion.left.symbol), action: .placeWindow(PlaceWindowAction(region: .left)))

    /// Safari のページの左上のマスを「左半分」にする
    private func harness() throws -> ControllerHarness {
        let h = try ControllerHarness()
        h.start()
        let safariID = try h.profileID(F.safari)
        h.controller.update { $0.setCell(Self.leftCell, at: CellAddress(page: 0, index: 0), profileID: safariID) }
        return h
    }

    @Test("光らせている間だけ置く枠を見せる。タップすると、そのアプリに向けて置く")
    func previewFollowsTheHighlightAndATapPlaces() async throws {
        let h = try harness()
        let visible = try #require(h.windowPlacer.visibleFrame)
        h.open()
        #expect(h.hud.placementPreview == nil)
        h.advance(0.05)
        h.touch(on: 0)
        #expect(h.hud.placementPreview == WindowRegion.left.frame(in: visible))
        // 滑らせてほかのマスへ移すと消え、戻すとまた出る。滑らせた指を離すと消える（置かない）
        h.touch(on: 1)
        #expect(h.hud.placementPreview == nil)
        h.touch(on: 0)
        #expect(h.hud.placementPreview != nil)
        h.lift()
        await h.settle()
        #expect(h.hud.placementPreview == nil)
        #expect(h.performer.calls.isEmpty)

        h.touch(on: 0)
        #expect(h.hud.placementPreview != nil)
        h.advance(0.2)
        h.lift()
        await h.settle()
        #expect(h.hud.placementPreview == nil)
        #expect(!h.hud.isVisible)
        #expect(h.performer.actions == [Self.leftCell.action])
        #expect(h.performer.calls.first?.frontmostApp == F.safariApp)
    }

    @Test("ウインドウが無ければ枠は出さないが、マスは光る")
    func noWindowNoPreview() throws {
        let h = try harness()
        h.windowPlacer.visibleFrame = nil
        h.open()
        h.advance(0.05)
        h.touch(on: 0)
        #expect(h.hud.current?.highlightedIndex == 0)
        #expect(h.hud.placementPreview == nil)
        h.closeIfOpen()
    }

    @Test("閉じるときは必ず枠を消す（キーで閉じたときも）")
    func closingHidesThePreview() throws {
        let h = try harness()
        h.open()
        h.advance(0.05)
        h.touch(on: 0)
        #expect(h.hud.placementPreview != nil)
        h.keyboard.pressKey()
        #expect(h.hud.placementPreview == nil)
        #expect(h.hud.placementPreviews.count == 2)
    }
}
