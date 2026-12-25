// 担当: ui-shell
import CoreGraphics
import NonetCore
@testable import NonetUI
import Testing

@Suite("HUD の置き場所")
struct ShellHUDPlacementTests {
    /// 主画面（メニューバー 25pt・下に Dock 70pt）
    static let main = HUDScreenGeometry(
        frame: CGRect(x: 0, y: 0, width: 1440, height: 900),
        visibleFrame: CGRect(x: 0, y: 70, width: 1440, height: 805)
    )
    /// 右に並べた外部ディスプレイ（下にずれている）
    static let right = HUDScreenGeometry(
        frame: CGRect(x: 1440, y: -300, width: 1920, height: 1080),
        visibleFrame: CGRect(x: 1440, y: -300, width: 1920, height: 1055)
    )
    /// 左に並べた画面（座標が負）
    static let left = HUDScreenGeometry(
        frame: CGRect(x: -1280, y: 100, width: 1280, height: 800),
        visibleFrame: CGRect(x: -1280, y: 100, width: 1280, height: 775)
    )
    static let screens = [main, right, left]
    static let hudSize = HUDLayout.size(for: HUDModel(title: "", pageIndex: 0, pageCount: 1, cells: [], highlightedIndex: nil))

    @Test("カーソルのある画面を選ぶ", arguments: [
        (CGPoint(x: 700, y: 400), 0),
        (CGPoint(x: 2000, y: -100), 1),
        (CGPoint(x: -500, y: 500), 2),
    ])
    func screenContainingCursor(cursor: CGPoint, expected: Int) {
        #expect(HUDPlacement.screenIndex(containing: cursor, in: Self.screens) == expected)
    }

    @Test("画面の境目は右（上）の画面に含める。隣り合う2つの画面のどちらか1つだけを選ぶ")
    func screenEdges() {
        #expect(HUDPlacement.screenIndex(containing: CGPoint(x: 1440, y: 200), in: Self.screens) == 1)
        #expect(HUDPlacement.screenIndex(containing: CGPoint(x: 1439.5, y: 200), in: Self.screens) == 0)
        #expect(HUDPlacement.screenIndex(containing: CGPoint(x: 0, y: 500), in: Self.screens) == 0)
    }

    @Test("どの画面の外でも一番近い画面を選ぶ。画面が無ければ nil")
    func cursorOutsideScreens() {
        #expect(HUDPlacement.screenIndex(containing: CGPoint(x: 700, y: 2000), in: Self.screens) == 0)
        #expect(HUDPlacement.screenIndex(containing: CGPoint(x: 5000, y: 0), in: Self.screens) == 1)
        #expect(HUDPlacement.screenIndex(containing: .zero, in: []) == nil)
        #expect(HUDPlacement.screen(containing: .zero, in: []) == nil)
    }

    @Test("ボードは画面の使える範囲の中央（メニューバーと Dock を除いた範囲）。負の座標の画面でも同じ", arguments: [0, 1, 2])
    func boardAtTheCenter(index: Int) {
        let screen = Self.screens[index]
        let frame = HUDPlacement.boardFrame(size: Self.hudSize, screen: screen)
        #expect(frame.size == Self.hudSize)
        #expect(abs(frame.midX - screen.visibleFrame.midX) <= 0.5)
        #expect(abs(frame.midY - screen.visibleFrame.midY) <= 0.5)
        #expect(screen.visibleFrame.insetBy(dx: HUDPlacement.edgeMargin, dy: HUDPlacement.edgeMargin).contains(frame))
    }

    @Test("画面より大きいときも、使える範囲の中央にそろえる（片側だけにはみ出さない）")
    func largerThanScreen() {
        let tiny = HUDScreenGeometry(frame: CGRect(x: 0, y: 0, width: 200, height: 150), visibleFrame: CGRect(x: 0, y: 0, width: 200, height: 140))
        let frame = HUDPlacement.boardFrame(size: Self.hudSize, screen: tiny)
        #expect(frame.size == Self.hudSize)
        #expect(abs(frame.midX - tiny.visibleFrame.midX) <= 0.5)
        #expect(abs(frame.midY - tiny.visibleFrame.midY) <= 0.5)
    }

    @Test("原点は整数の座標（文字がにじまない）")
    func integralOrigin() {
        // 主画面の使える範囲の中央は y が 472.5
        let frame = HUDPlacement.boardFrame(size: Self.hudSize, screen: Self.main)
        #expect(frame.minX == frame.minX.rounded())
        #expect(frame.minY == frame.minY.rounded())
        let odd = HUDPlacement.boardFrame(size: CGSize(width: 471, height: 383), screen: Self.main)
        #expect(odd.minX == odd.minX.rounded())
        #expect(odd.minY == odd.minY.rounded())
    }

    @Test("設定の「HUD の大きさ」で画面からはみ出すなら、収まるところまで倍率を下げる。収まるなら選んだ倍率のまま")
    func fittedScale() {
        func model(scale: Double, banner: String? = nil) -> HUDModel {
            HUDModel(title: "", pageIndex: 0, pageCount: 1, cells: [], highlightedIndex: nil, banner: banner, scale: scale)
        }
        #expect(HUDPlacement.fittedScale(for: model(scale: 1), in: Self.main) == 1)
        #expect(HUDPlacement.fittedScale(for: model(scale: 1.5), in: Self.main) == 1.5)
        // 低い画面: 端の余白と影の余白を除いた高さに、ボードの高さを合わせる
        let low = HUDScreenGeometry(frame: CGRect(x: 0, y: 0, width: 1440, height: 400), visibleFrame: CGRect(x: 0, y: 0, width: 1440, height: 370))
        let margin = HUDPlacement.edgeMargin + HUDLayout.shadowMargin
        let fitted = HUDPlacement.fitted(model(scale: 1.5), in: low)
        #expect(fitted.scale < 1)
        #expect(abs(HUDLayout.size(for: fitted).height - (low.visibleFrame.height - 2 * margin)) < 1e-6)
        // 注意書きがあると高い分、さらに小さくなる
        #expect(HUDPlacement.fittedScale(for: model(scale: 1.5, banner: "帯"), in: low) < fitted.scale)
        // 選んだ倍率より大きくはしない
        #expect(HUDPlacement.fittedScale(for: model(scale: 0.5), in: Self.main) == 0.5)
    }

    @Test("結果のパネルは渡した点を中心に置き、画面の端では使える範囲（余白つき）に収める", arguments: [
        CGPoint(x: 700, y: 450),
        CGPoint(x: 0, y: 899),
        CGPoint(x: 1439, y: 0),
        CGPoint(x: 5, y: 75),
        CGPoint(x: 1435, y: 870),
    ])
    func centeredOnAPoint(center: CGPoint) {
        let size = CGSize(width: 480, height: 300)
        let frame = HUDPlacement.frame(size: size, centeredAt: center, in: Self.main)
        let bounds = Self.main.visibleFrame.insetBy(dx: HUDPlacement.edgeMargin, dy: HUDPlacement.edgeMargin)
        #expect(bounds.contains(frame))
        #expect(frame.size == size)
        // 収まるところでは、渡した点が中心
        if center == CGPoint(x: 700, y: 450) {
            #expect(abs(frame.midX - 700) <= 0.5)
            #expect(abs(frame.midY - 450) <= 0.5)
        }
    }

    @Test("トーストは使える範囲の下の中央（Dock の上）")
    func toast() {
        let size = CGSize(width: 220, height: 44)
        let frame = HUDPlacement.toastFrame(size: size, screen: Self.main)
        #expect(frame.midX == Self.main.visibleFrame.midX)
        #expect(frame.minY == Self.main.visibleFrame.minY + HUDPlacement.toastBottomInset)
        let wide = HUDPlacement.toastFrame(size: CGSize(width: 2000, height: 44), screen: Self.main)
        #expect(wide.midX == Self.main.visibleFrame.midX)
    }

    @Test("clamp は収まるものを動かさない")
    func clampKeepsInside() {
        let rect = CGRect(x: 100, y: 100, width: 50, height: 50)
        #expect(HUDPlacement.clamp(rect, into: CGRect(x: 0, y: 0, width: 500, height: 500)) == rect)
    }

    @Test("clamp は、はみ出したものを端まで戻し、bounds より大きい向きは中央にそろえる")
    func clampMovesInside() {
        let bounds = CGRect(x: 0, y: 0, width: 500, height: 500)
        #expect(HUDPlacement.clamp(CGRect(x: 480, y: -20, width: 50, height: 50), into: bounds) == CGRect(x: 450, y: 0, width: 50, height: 50))
        #expect(HUDPlacement.clamp(CGRect(x: 0, y: 100, width: 600, height: 50), into: bounds) == CGRect(x: -50, y: 100, width: 600, height: 50))
    }
}
