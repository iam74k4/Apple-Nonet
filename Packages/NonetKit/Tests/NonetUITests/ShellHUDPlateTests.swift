// 担当: ui-shell。アイコンの下の暗い丸い台（HUDPlate。設定の画面とメニューバーの早見表で使う）: どの画面の上でも、アイコンを暗い台に白で載せる。
// ボードの面と色（HUDBoardPalette）は ShellHUDAppearanceTests
import CoreGraphics
import Foundation
import NonetCore
@testable import NonetUI
import SwiftUI
import Testing

@Suite("HUD の台")
@MainActor
struct ShellHUDPlateTests {
    @Test("相対輝度: 黒 0、白 1、sRGB のガンマを戻す")
    func luminance() {
        #expect(HUDLuminance.relative(red: 0, green: 0, blue: 0) == 0)
        #expect(abs(HUDLuminance.relative(red: 255, green: 255, blue: 255) - 1) < 1e-9)
        #expect(abs(HUDLuminance.relative(red: 0x80, green: 0x80, blue: 0x80) - 0.2158) < 0.001)
        // 緑がいちばん明るく見える
        #expect(HUDLuminance.relative(red: 0, green: 255, blue: 0) > HUDLuminance.relative(red: 255, green: 0, blue: 0))
        #expect(abs(HUDLuminance.contrastRatio(1, 0) - 21) < 1e-9)
    }

    /// 台を一色の下地に描いた画素。台の中心からの距離の範囲ごとに明るさ（0〜1）を見る
    private struct PlatePixels {
        let pixels: [UInt8]
        let width: Int
        let height: Int
        /// 1pt あたりの画素
        let scale: CGFloat

        @MainActor
        init(_ plate: HUDPlate, radius: CGFloat, on backdrop: Color) throws {
            let side = radius * 2 + 16
            let renderer = ImageRenderer(content: plate.frame(width: side, height: side).background(backdrop))
            renderer.scale = 2
            let image = try #require(renderer.cgImage)
            width = image.width
            height = image.height
            scale = CGFloat(width) / side
            var pixels = [UInt8](repeating: 0, count: width * height * 4)
            let context = try #require(CGContext(
                data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ))
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            self.pixels = pixels
        }

        /// 中心から distance（pt）の範囲にある画素の、いちばん明るい・いちばん暗い明るさ
        func range(_ distance: ClosedRange<CGFloat>) -> (brightest: Double, darkest: Double) {
            var brightest = 0.0
            var darkest = 1.0
            for y in 0..<height {
                for x in 0..<width {
                    let d = hypot(CGFloat(x) + 0.5 - CGFloat(width) / 2, CGFloat(y) + 0.5 - CGFloat(height) / 2) / scale
                    guard distance.contains(d) else { continue }
                    let offset = (y * width + x) * 4
                    let value = (Double(pixels[offset]) + Double(pixels[offset + 1]) + Double(pixels[offset + 2])) / (3 * 255)
                    brightest = max(brightest, value)
                    darkest = min(darkest, value)
                }
            }
            return (brightest, darkest)
        }
    }

    @Test("台: どの組み合わせ（ガラス・ガラスなし・コントラストを上げる・透明度を下げる・グローバルのページの紺）でも、真っ白な画面の上で白いアイコンとの比が 4.5:1 以上")
    func plateKeepsWhiteIconsReadableOnWhite() {
        var styles = [
            HUDPlateStyle(surface: .glass),
            HUDPlateStyle(surface: .solid),
            HUDPlateStyle(increasedContrast: true, surface: .glass),
            HUDPlateStyle(reduceTransparency: true, surface: .glass),
        ]
        styles += styles.map { var global = $0; global.isGlobalLayer = true; return global }
        for style in styles {
            #expect(HUDLuminance.contrastRatio(1, style.luminance(over: 1)) >= 4.5)
            // 黒い画面の上ではなおさら（台はほぼ黒）
            #expect(HUDLuminance.contrastRatio(1, style.luminance(over: 0)) > 10)
        }
        // 「コントラストを上げる」は 7:1 以上。ガラスで下をぼかせない macOS 14・15 は、ガラスのときより濃い
        #expect(HUDLuminance.contrastRatio(1, HUDPlateStyle(increasedContrast: true).luminance(over: 1)) >= 7)
        #expect(HUDPlateStyle(surface: .solid).opacity > HUDPlateStyle(surface: .glass).opacity)
        // グローバルのページの台は、アプリのページと色が違う（紺に寄せる。メニューバーの早見表）
        #expect(HUDPlateStyle(isGlobalLayer: true).color != HUDPlateStyle().color)
    }

    @Test("「透明度を下げる」では、台の下にガラスを敷かず、台を不透明にする（下の画面が透けない）")
    func reduceTransparencyMakesPlatesOpaque() {
        let reduced = HUDPlateStyle(reduceTransparency: true, surface: .glass)
        #expect(!reduced.usesGlass)
        #expect(reduced.opacity == 1)
        #expect(abs(reduced.luminance(over: 1) - HUDLuminance.relative(white: HUDKeyPalette.plateWhite)) < 1e-9)
        #expect(HUDPlateStyle(surface: .glass).usesGlass)
        #expect(!HUDPlateStyle(surface: .solid).usesGlass)
        // 設定の画面と早見表はガラスを敷かない（showsGlass: false）。濃さはガラスのときのまま
        let plain = HUDPlateStyle(showsGlass: false, surface: .glass)
        #expect(!plain.usesGlass)
        #expect(plain.opacity == HUDPlateStyle(surface: .glass).opacity)
    }

    static let main = HUDScreenGeometry(frame: CGRect(x: 0, y: 0, width: 1440, height: 900), visibleFrame: CGRect(x: 0, y: 70, width: 1440, height: 805))

    @Test("HUD を出すたびに「透明度を下げる」を読み直す")
    func reduceTransparencyIsReadOnShow() {
        var reduce = true
        let hud = HUDWindowController(screens: { [Self.main] }, mouseLocation: { CGPoint(x: 720, y: 450) }, prefersReducedTransparency: { reduce })
        let model = HUDModel(title: "Xcode", pageIndex: 0, pageCount: 1, cells: Array(repeating: nil, count: 9), highlightedIndex: nil)
        hud.show(model)
        #expect(hud.reduceTransparency)
        hud.hide()
        reduce = false
        hud.show(model)
        #expect(!hud.reduceTransparency)
        hud.hide()
    }

    @Test("台: 白い画面でも黒い画面でも、面は暗い（白いアイコンが載る）。グローバルのページの紺の台も")
    func platesStayDarkOnAnyBackdrop() throws {
        let radius: CGFloat = 22
        for style in [HUDPlateStyle(showsGlass: false), HUDPlateStyle(isGlobalLayer: true, showsGlass: false)] {
            for backdrop in [Color.white, Color.black] {
                let pixels = try PlatePixels(HUDPlate(radius: radius, scale: 1, style: style), radius: radius, on: backdrop)
                // 縁の明るい細い線の内側
                #expect(pixels.range(0...(radius - 2)).brightest < 0.5)
            }
        }
    }
}
