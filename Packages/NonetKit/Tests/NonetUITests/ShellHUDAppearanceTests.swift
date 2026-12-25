// 担当: ui-shell。HUD の大きさ（設定の「HUD の大きさ」）・読みやすさ（コントラスト）・ページの点
import AppKit
import CoreGraphics
import NonetCore
import SwiftUI
@testable import NonetUI
import Testing

@Suite("HUD の大きさと見た目")
@MainActor
struct ShellHUDAppearanceTests {
    static func model(pageCount: Int = 1, banner: String? = nil, scale: Double = 1) -> HUDModel {
        HUDModel(
            title: "Xcode",
            pageIndex: 0,
            pageCount: pageCount,
            cells: Array(repeating: nil, count: 9),
            highlightedIndex: nil,
            banner: banner,
            scale: scale
        )
    }

    @Test("大きさの倍率は、寸法をそのまま大きくする")
    func scaledSize() {
        let base = HUDLayout.size(for: Self.model(scale: 1))
        #expect(HUDLayout.size(for: Self.model(scale: 1.25)) == CGSize(width: base.width * 1.25, height: base.height * 1.25))
        #expect(HUDLayout.size(for: Self.model(scale: 1.5)) == CGSize(width: base.width * 1.5, height: base.height * 1.5))
        // 注意書きの行も同じ倍率
        let banner = HUDLayout.size(for: Self.model(banner: "帯", scale: 1))
        #expect(HUDLayout.size(for: Self.model(banner: "帯", scale: 1.5)) == CGSize(width: banner.width * 1.5, height: banner.height * 1.5))
        // 壊れた倍率は 1
        #expect(HUDLayout.size(for: Self.model(scale: .nan)) == base)
        #expect(HUDLayout.size(for: Self.model(scale: 0)) == base)
        #expect(HUDLayout.size(for: Self.model(scale: -2)) == base)
        // 升目・マスの間・アイコン・名前の文字にも掛かる
        let large = HUDMetrics(scale: 1.5)
        #expect(large.gridSize == CGSize(width: HUDLayout.gridWidth * 1.5, height: HUDLayout.gridHeight * 1.5))
        #expect(large.cellGap == HUDLayout.cellGap * 1.5)
        for layout in PageLayout.allCases {
            #expect(large.iconSize(for: layout) == HUDMetrics(scale: 1).iconSize(for: layout) * 1.5)
            #expect(large.nameFontSize(for: layout) == HUDMetrics(scale: 1).nameFontSize(for: layout) * 1.5)
        }
        // 影の余白は倍率に合わせて広げるが、1 より小さい倍率（小さな画面に収めたとき）でも狭めない
        #expect(large.shadowMargin == HUDLayout.shadowMargin * 1.5)
        #expect(HUDMetrics(scale: 0.5).shadowMargin == HUDLayout.shadowMargin)
    }

    @Test("ボタンの少ないページほど、マスもアイコンも名前の文字も大きい")
    func fewerButtonsAreLarger() {
        let metrics = HUDMetrics(scale: 1)
        let layouts = PageLayout.allCases.sorted { $0.slotCount < $1.slotCount }
        for (fewer, more) in zip(layouts, layouts.dropFirst()) {
            let a = metrics.cellSize(for: fewer)
            let b = metrics.cellSize(for: more)
            #expect(a.width * a.height > b.width * b.height)
            #expect(metrics.iconSize(for: fewer) >= metrics.iconSize(for: more))
            #expect(metrics.nameFontSize(for: fewer) >= metrics.nameFontSize(for: more))
        }
        #expect(metrics.iconSize(for: .four) > metrics.iconSize(for: .twelve))
        #expect(metrics.nameFontSize(for: .four) > metrics.nameFontSize(for: .twelve))
    }

    @Test("ボードの面: 下の画面が真っ白でも、白い名前との比が 7:1 以上、名前の下のキー（薄い白）も 4.5:1 以上。「コントラストを上げる」ではどちらも 7:1 以上")
    func boardKeepsWhiteTextReadable() {
        // 面は少し透ける。真っ白な下地に重ねた白の量（sRGB のまま混ぜる。画面の合成と同じ）
        let surface = HUDBoardPalette.surfaceWhite * HUDBoardPalette.surfaceOpacity + (1 - HUDBoardPalette.surfaceOpacity)
        #expect(HUDLuminance.contrastRatio(white: 1, white: surface) >= 7)
        // マスの面（面の上に薄い白）と、その上の名前・キー
        let cell = HUDBoardPalette.cellFill + (1 - HUDBoardPalette.cellFill) * surface
        #expect(HUDLuminance.contrastRatio(white: 1, white: cell) >= 7)
        let detail = HUDBoardPalette.detailOpacity + (1 - HUDBoardPalette.detailOpacity) * cell
        #expect(HUDLuminance.contrastRatio(white: detail, white: cell) >= 4.5)

        // 「コントラストを上げる」: 面は不透明、マスの面とキーの文字は濃い
        let opaqueCell = HUDBoardPalette.cellFillIncreased + (1 - HUDBoardPalette.cellFillIncreased) * HUDBoardPalette.surfaceWhite
        #expect(HUDLuminance.contrastRatio(white: 1, white: opaqueCell) >= 7)
        let strongDetail = HUDBoardPalette.detailOpacityIncreased + (1 - HUDBoardPalette.detailOpacityIncreased) * opaqueCell
        #expect(HUDLuminance.contrastRatio(white: strongDetail, white: opaqueCell) >= 7)
        #expect(HUDBoardPalette.emptyBorderIncreased > HUDBoardPalette.emptyBorder)
        // 「透明度を下げる」「コントラストを上げる」では面が透けない
        func opacity(_ color: Color) -> Double {
            Double(color.resolve(in: EnvironmentValues()).opacity)
        }
        #expect(opacity(HUDBoardPalette.surface(reduceTransparency: true, increasedContrast: false)) == 1)
        #expect(opacity(HUDBoardPalette.surface(reduceTransparency: false, increasedContrast: true)) == 1)
        #expect(abs(opacity(HUDBoardPalette.surface(reduceTransparency: false, increasedContrast: false)) - HUDBoardPalette.surfaceOpacity) < 0.001)
    }

    @Test("画面に収まらない大きさは、収まるところまで小さくする")
    func fittingOnScreen() {
        let main = ShellHUDPlacementTests.main
        #expect(HUDPlacement.fittedScale(for: Self.model(scale: 1.5), in: main) == 1.5)
        let small = HUDScreenGeometry(frame: CGRect(x: 0, y: 0, width: 800, height: 400), visibleFrame: CGRect(x: 0, y: 0, width: 800, height: 370))
        let fitted = HUDPlacement.fittedScale(for: Self.model(pageCount: 3, banner: "帯", scale: 1.5), in: small)
        #expect(fitted < 1.5)
        var model = Self.model(pageCount: 3, banner: "帯", scale: 1.5)
        model = HUDPlacement.fitted(model, in: small)
        let size = HUDLayout.size(for: model)
        let margin = HUDPlacement.edgeMargin + HUDLayout.shadowMargin
        #expect(size.height <= small.visibleFrame.height - 2 * margin + 1e-9)
        #expect(size.width <= small.visibleFrame.width - 2 * margin + 1e-9)
        // 大きな画面では、選んだ大きさのまま
        #expect(HUDPlacement.fittedScale(for: Self.model(scale: 1), in: main) == 1)
        #expect(HUDPlacement.fittedScale(for: Self.model(pageCount: 3, scale: 1.25), in: main) == 1.25)
    }

    @Test("トーストを出していなくても、消すのは何もしない")
    func toastCallsWithoutAToast() {
        let hud = HUDWindowController(screens: { [] }, mouseLocation: { .zero }, prefersIncreasedContrast: { true })
        hud.hideToast()
        #expect(!hud.isShowingHUD)
    }

    @Test("トーストの文字のコントラスト: 4.5:1 以上。「コントラストを上げる」ではさらに上げる")
    func contrast() {
        for colors in [HUDColors.standard, .increased] {
            #expect(HUDLuminance.contrastRatio(white: colors.foregroundWhite, white: HUDPalette.backgroundWhite) >= 4.5)
            #expect(HUDLuminance.contrastRatio(white: colors.secondaryTextWhite, white: HUDPalette.backgroundWhite) >= 4.5)
        }
        let standard = HUDColors.standard
        let increased = HUDColors.increased
        #expect(increased.foregroundWhite > standard.foregroundWhite)
        #expect(increased.secondaryTextWhite > standard.secondaryTextWhite)
        #expect(increased.borderOpacity >= 0.4)
        #expect(HUDPalette.colors(increasedContrast: true) == increased)
        #expect(HUDPalette.colors(increasedContrast: false) == standard)
        // 白と黒は 21:1（下地の測定と同じ式）
        #expect(abs(HUDLuminance.contrastRatio(white: 1, white: 0) - 21) < 1e-9)
    }

    @Test("macOS 26 以降は Dock と同じガラスの面、それより前は暗い不透明な面")
    func surface() {
        if #available(macOS 26, *) {
            #expect(HUDSurface.current == .glass)
        } else {
            #expect(HUDSurface.current == .solid)
        }
    }

    @Test("トーストの面: 不透明な面はモックの色、ガラスでは階層のスタイル")
    func themes() {
        let solid = HUDTheme(surface: .solid, colors: .standard)
        #expect(!solid.isGlass)
        #expect(HUDTheme(surface: .glass).isGlass)
        #expect(HUDColors.standard.secondaryText == Color(white: HUDColors.standard.secondaryTextWhite))
    }

    @Test("アプリのページとグローバルのページの点の間を空ける")
    func pageDotGap() {
        let metrics = HUDMetrics(scale: 1)
        #expect(HUDPageDots.leadingSpace(before: 0, globalPagesStart: 2, metrics: metrics) == 0)
        #expect(HUDPageDots.leadingSpace(before: 1, globalPagesStart: 2, metrics: metrics) == metrics.dotSpacing)
        #expect(HUDPageDots.leadingSpace(before: 2, globalPagesStart: 2, metrics: metrics) == metrics.dotSpacing + metrics.pageGroupGap)
        #expect(HUDPageDots.leadingSpace(before: 2, globalPagesStart: nil, metrics: metrics) == metrics.dotSpacing)
        #expect(HUDPageDots.leadingSpace(before: 2, globalPagesStart: 2, metrics: HUDMetrics(scale: 1.5)) == (6 + 6) * 1.5)
        // 最後に置くページ（早見表の「ユーティリティ」）の前も同じだけ空ける
        #expect(HUDPageDots.leadingSpace(before: 3, globalPagesStart: 1, belowPageStart: 3, metrics: metrics) == metrics.dotSpacing + metrics.pageGroupGap)
    }

    @Test("グローバルの最初の見出し: 前面のアプリのページと並んでいるときだけ")
    func globalTabStart() {
        let app = HUDPageTab(title: "Xcode")
        let global = HUDPageTab(title: "ランチャー", isGlobal: true)
        #expect(HUDPageDots.globalStart(of: [app, app, global, global]) == 2)
        #expect(HUDPageDots.globalStart(of: [app, global]) == 1)
        // グローバルのページだけ（アプリのプロファイルが無い）・アプリのページだけ・見出しが無い
        #expect(HUDPageDots.globalStart(of: [app, app]) == nil)
        #expect(HUDPageDots.globalStart(of: [global, global]) == nil)
        #expect(HUDPageDots.globalStart(of: []) == nil)
    }

    @Test("トーストの最大の幅は倍率に合わせ、画面より広くしない")
    func toastWidth() {
        #expect(HUDToastLayout.maxWidth(scale: 1, screenWidth: 1440) == HUDToastLayout.maxWidth)
        #expect(HUDToastLayout.maxWidth(scale: 1.5, screenWidth: 1440) == HUDToastLayout.maxWidth * 1.5)
        let narrow = HUDToastLayout.maxWidth(scale: 1.5, screenWidth: 600)
        #expect(narrow == 600 - 2 * HUDPlacement.edgeMargin - 2 * HUDToastLayout.shadowMargin)
    }

    @Test("大きいトーストは、測った大きさも大きい")
    func toastMeasuresLarger() {
        let measurer = NSHostingController(rootView: HUDToastView(toast: ToastModel(title: "")))
        func width(_ scale: Double) -> CGFloat {
            measurer.rootView = HUDToastView(toast: ToastModel(title: "ビルド", detail: "⌘B", style: .success, scale: scale))
            return measurer.sizeThatFits(in: CGSize(width: 2000, height: 1000)).width
        }
        #expect(width(1.5) > width(1) * 1.3)
    }
}
