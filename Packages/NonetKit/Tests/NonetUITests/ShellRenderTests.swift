// 担当: ui-shell。見た目の確認用。NONET_RENDER_SHOTS=<フォルダ> のときだけ PNG を書き出す（普段の swift test では動かない）。
// 文言は実際の画面と同じところ（ControllerPresentation・プリセット・カタログ）から引く。日本語をそのまま書くと、英語で描いても日本語のまま出る
import AppKit
import Foundation
import NonetCore
@testable import NonetUI
import SwiftUI
import Testing

private let shotsDirectory = ProcessInfo.processInfo.environment["NONET_RENDER_SHOTS"]

@Suite("画面の書き出し（NONET_RENDER_SHOTS）", .enabled(if: shotsDirectory != nil))
@MainActor
struct ShellRenderTests {
    static let appearances: [(String, NSAppearance.Name)] = [("light", .aqua), ("dark", .darkAqua)]

    @Test("HUD")
    func hud() throws {
        // 初回の設定（Xcode のページの後ろに、グローバルの「画面に置く」「ランチャー」「ユーティリティ」）を、実際と同じ作り方でボードにする
        let xcode = try #require(PresetLibrary.preset(forBundleID: ShellFixtures.xcode))
        let configuration = NonetConfiguration.initial(
            appPresets: [xcode],
            installedBundleIDs: Set(PresetLibrary.launcherCandidates.map(\.bundleID))
        )
        let pages = configuration.resolvedPages(frontmostBundleID: ShellFixtures.xcode)
        let first = try #require(pages.first)
        let occupied = first.cells.indices.filter { first.cells[$0] != nil }
        // 指を置くボタン（真ん中に近いもの）と、確かめるボタン（Xcode のクリーン。無ければ最後のボタン）
        let target = occupied.contains(4) ? 4 : occupied.first ?? 0
        let confirm = first.cells.firstIndex { $0?.requiresHold == true } ?? occupied.last ?? 0

        func board(_ state: SessionHUDState, isPractice: Bool = false, banner: String? = nil, bannerStyle: HUDBannerStyle = .warning, scale: Double = 1) -> HUDModel {
            ControllerPresentation.hudModel(
                pages: pages,
                state: state,
                frontmostApp: AppReference(bundleID: ShellFixtures.xcode, name: "Xcode"),
                isPractice: isPractice,
                banner: banner,
                bannerStyle: bannerStyle,
                scale: scale
            )
        }
        func shot(_ name: String, _ model: HUDModel, increasedContrast: Bool = false, reduceTransparency: Bool = false, backdrop: Color = Color(white: 0.82)) throws {
            let size = HUDLayout.size(for: model)
            let margin = HUDMetrics(scale: model.scale).shadowMargin
            try Self.render(
                HUDView(model: model, increasedContrast: increasedContrast, reduceTransparency: reduceTransparency)
                    .padding(margin)
                    .background(backdrop),
                size: CGSize(width: size.width + margin * 2, height: size.height + margin * 2),
                appearance: .aqua,
                name: name
            )
        }

        // 開いたところ（指は触れていない）。パネルに置く根のビュー（影の余白つき）で描く
        let opened = board(SessionHUDState(page: 0))
        let store = HUDStore()
        store.model = opened
        let openedSize = HUDLayout.size(for: opened)
        let openedMargin = HUDMetrics(scale: opened.scale).shadowMargin
        try Self.render(
            HUDRootView(store: store).background(Color(white: 0.82)),
            size: CGSize(width: openedSize.width + openedMargin * 2, height: openedSize.height + openedMargin * 2),
            appearance: .aqua,
            name: "hud-xcode"
        )

        // ボードの状態: 押している（置いたまま動かしていない）・滑らせた・境目の線の上・確かめ待ち
        let pressed = board(SessionHUDState(page: 0, highlightedCell: target, isPressed: true))
        try shot("hud-state-pressed", pressed)
        try shot("hud-state-hovered", board(SessionHUDState(page: 0, highlightedCell: target)))
        try shot("hud-state-boundary", board(SessionHUDState(page: 0, highlightedCell: target, isOnBoundary: true)))
        let armed = board(SessionHUDState(page: 0, armedCell: confirm))
        try shot("hud-state-armed", armed)
        // 確かめ待ちのボタンに、もう一度指を置いた（離すと実行する）
        try shot("hud-state-armed-pressed", board(SessionHUDState(page: 0, highlightedCell: confirm, isPressed: true, armedCell: confirm)))

        // ページを送った: 2本指のスワイプで次のページへ（アプリのページの後ろに、グローバルのページ。「画面に置く」には何に対する操作かも出る）
        for index in pages.indices.dropFirst() {
            try shot("hud-turned-right-page-\(index + 1)", board(SessionHUDState(page: index, lastTurn: .right)))
        }
        // 最初のページから前へ送ると、最後のページ（全部のページが1つの輪）
        if pages.count > 1 {
            try shot("hud-turned-left", board(SessionHUDState(page: pages.count - 1, lastTurn: .left)))
        }

        // 練習中（題名の行の右に「練習中」）
        try shot("hud-practice", board(SessionHUDState(page: 0, highlightedCell: target, isPressed: true), isPractice: true))
        // 注意書き: 試用期間の終わり（注意）と、残り日数（知らせ）
        try shot("hud-banner-trial-ended", board(SessionHUDState(page: 0), banner: ControllerPresentation.trialEndedBanner))
        try shot("hud-banner-trial-reminder", board(SessionHUDState(page: 0), banner: ControllerPresentation.trialReminderBanner(daysLeft: 2), bannerStyle: .info))

        // 暗い下地と真っ白な下地: どちらでも同じ暗い面に白い文字
        try shot("hud-state-dark", pressed, backdrop: Color(white: 0.12))
        try shot("hud-state-white", pressed, backdrop: Color.white)
        // 「コントラストを上げる」・「透明度を下げる」・大きい HUD
        try shot("hud-state-contrast", pressed, increasedContrast: true)
        try shot("hud-state-contrast-armed", armed, increasedContrast: true)
        try shot("hud-state-reduce-transparency", pressed, reduceTransparency: true, backdrop: Color.white)
        try shot("hud-state-large", board(SessionHUDState(page: 0, highlightedCell: target, isPressed: true), scale: 1.5))

        // ボタンの数（4・6・8・12）: 升目の大きさは同じで、マスの大きさが変わる
        let buttons = first.cells.compactMap { $0 }
        for layout in PageLayout.allCases where layout != first.layout {
            let cells: [Cell?] = (0..<layout.slotCount).map { buttons.isEmpty ? nil : buttons[$0 % buttons.count] }
            let page = ResolvedPage(profileID: first.profileID, profileName: first.profileName, pageIndex: 0, cells: cells, layout: layout)
            try shot("hud-layout-\(layout.slotCount)", ControllerPresentation.hudModel(
                pages: [page],
                state: SessionHUDState(page: 0, highlightedCell: 0, isPressed: true),
                banner: nil
            ))
        }

        // 長い名前・空きマス（指が乗っている）・注意書き。ページが多くて見出しを並べきれないときは、いまのページだけ名前で、ほかは点
        try shot("hud-long-names-banner", HUDModel(
            title: "とても長い名前のアプリケーションのプロファイル（テスト用の長いタイトル）",
            pageIndex: 4,
            pageCount: 7,
            tabs: (1...7).map { HUDPageTab(title: "とても長い名前のページ \($0)", isGlobal: $0 > 4) },
            cells: [
                HUDCell(title: "選択範囲を要約してクリップボードへコピー", icon: .symbol("sparkles"), detail: "⌥⇧⌘⌃K → ⌘C → ⌘V"),
                nil, nil, nil, nil, nil, nil, nil,
                HUDCell(title: "T", icon: .text("あ"), detail: nil),
            ],
            highlightedIndex: 5,
            context: "とても長い名前のアプリケーション のウインドウ",
            banner: ControllerPresentation.trialEndedBanner
        ))
    }

    @Test("トースト")
    func toasts() throws {
        let xcode = try #require(PresetLibrary.preset(forBundleID: ShellFixtures.xcode))
        let cells = xcode.pages[0].cells.compactMap { $0 }
        let build = try #require(cells.first { $0.title == L10n.core("ビルド") })
        let script = try #require(cells.first { $0.action.kind == .script })
        let toasts: [(String, ToastModel)] = [
            ("toast-success", ToastModel(title: build.title, detail: "⌘B", icon: build.icon, style: .success)),
            ("toast-info", ToastModel(title: L10n.ui("Nonet は無効です"), style: .info)),
            ("toast-app", ToastModel(title: "Safari", icon: .app(bundleID: ShellFixtures.safari), style: .success)),
            // スクリプトのエラー出力は zsh のまま（訳さない）
            ("toast-failure", ToastModel(
                title: script.title,
                detail: "zsh:1: command not found: claude\n" + NonetError.timedOut.localizedDescription,
                icon: script.icon,
                style: .failure
            )),
            // 試用期間が終わったあとにマスを押したとき（NonetController と同じ文言）
            ("toast-failure-license", ToastModel(
                title: build.title,
                detail: NonetError.licenseRequired.localizedDescription,
                icon: build.icon,
                style: .failure
            )),
            ("toast-failure-menu", ToastModel(
                title: build.title,
                detail: NonetError.menuItemNotFound("Product › Build").localizedDescription,
                icon: build.icon,
                style: .failure
            )),
        ]
        let measurer = NSHostingController(rootView: HUDToastView(toast: ToastModel(title: "")))
        for (name, toast) in toasts {
            measurer.rootView = HUDToastView(toast: toast)
            let fitting = measurer.sizeThatFits(in: CGSize(width: HUDToastLayout.maxWidth, height: 400))
            let margin = HUDToastLayout.shadowMargin
            let store = HUDToastStore()
            store.toast = toast
            try Self.render(
                HUDToastRootView(store: store).background(Color(white: 0.82)),
                size: CGSize(width: min(ceil(fitting.width), HUDToastLayout.maxWidth) + margin * 2, height: ceil(fitting.height) + margin * 2),
                appearance: .aqua,
                name: name
            )
        }
    }

    @Test("結果のパネル")
    func result() throws {
        let text = """
        この記事は、MacBook のトラックパッドを 3×3 のボタンとして使うアイデアを紹介しています。

        ・トラックパッドを4本指でタップすると、画面の中央にボタンのボードが開く
        ・ボードはトラックパッドと同じ形で、押したいボタンと同じ場所をタップすると実行する
        ・前面のアプリに合わせてボタンが切り替わり、1つのアプリに最大3ページまで置ける

        設定は Mac の中だけに保存され、アカウントも要りません。
        """
        let screen = HUDScreenGeometry(frame: CGRect(x: 0, y: 0, width: 1440, height: 900), visibleFrame: CGRect(x: 0, y: 0, width: 1440, height: 875))
        for (suffix, appearance) in Self.appearances {
            for (name, body) in [("result", text), ("result-long", String(repeating: text + "\n\n", count: 6))] {
                let store = HUDResultStore()
                store.model = ResultModel(title: L10n.core("要約"), text: body, icon: .symbol("sparkles"))
                let size = HUDResultLayout.panelSize(textHeight: HUDResultLayout.textHeight(of: body), screen: screen)
                try Self.render(
                    HUDResultView(store: store, onCopy: {}, onClose: {})
                        .background(Color(nsColor: .windowBackgroundColor)),
                    size: size,
                    appearance: appearance,
                    name: "\(name)-\(suffix)"
                )
            }
        }
    }

    @Test("初回起動")
    func onboarding() throws {
        let allPresets = Set(PresetLibrary.apps.map(\.app.bundleID) + PresetLibrary.launcherCandidates.map(\.bundleID))
        for (suffix, appearance) in Self.appearances {
            // 1. 許可待ち・許可済み・起動したときの許可の案内（トラックパッドも無い）
            let waiting = Self.onboardingModel(installed: allPresets, granted: false)
            try Self.renderOnboarding(waiting.0, appearance: appearance, name: "onboarding-1-welcome-\(suffix)")
            let granted = Self.onboardingModel(installed: allPresets, granted: true)
            try Self.renderOnboarding(granted.0, appearance: appearance, name: "onboarding-1-granted-\(suffix)")
            let reminder = Self.onboardingModel(installed: allPresets, granted: false, trackpad: false)
            reminder.0.purpose = .permission(remindsAtLaunch: true)
            try Self.renderOnboarding(reminder.0, appearance: appearance, name: "onboarding-1-reminder-\(suffix)")

            // 2. 試してみる（開いてボタンをタップ・違うボタンを押した・閉じる課題・閉じずにボタンを押してしまった・成功・試せない）
            granted.0.next()
            try Self.renderOnboarding(granted.0, appearance: appearance, name: "onboarding-2-practice-\(suffix)")
            let page = try #require(granted.0.practicePage)
            let wrong = page.titles.indices.first { $0 != page.runTarget.index && page.titles[$0] != nil } ?? 0
            granted.0.handleExecution(ShellFixtures.record(index: wrong, date: Date().addingTimeInterval(60), title: page.titles[wrong] ?? ""))
            try Self.renderOnboarding(granted.0, appearance: appearance, name: "onboarding-2-wrong-\(suffix)")
            granted.0.handleExecution(ShellFixtures.record(index: page.runTarget.index, date: Date().addingTimeInterval(61)))
            try Self.renderOnboarding(granted.0, appearance: appearance, name: "onboarding-2-cancel-\(suffix)")
            granted.0.handleExecution(ShellFixtures.record(index: wrong, date: Date().addingTimeInterval(62), title: page.titles[wrong] ?? ""))
            try Self.renderOnboarding(granted.0, appearance: appearance, name: "onboarding-2-ran-\(suffix)")
            // キーで閉じた（できたことにしない。理由別の知らせ）→ 4本指のタップで閉じた（成功）
            granted.0.handleCancellation(ShellFixtures.cancellation(.interrupted, date: Date().addingTimeInterval(63)))
            try Self.renderOnboarding(granted.0, appearance: appearance, name: "onboarding-2-not-dismissed-\(suffix)")
            granted.0.handleCancellation(ShellFixtures.cancellation(date: Date().addingTimeInterval(64)))
            try Self.renderOnboarding(granted.0, appearance: appearance, name: "onboarding-2-success-\(suffix)")
            waiting.0.next()
            try Self.renderOnboarding(waiting.0, appearance: appearance, name: "onboarding-2-blocked-\(suffix)")
            // 無効で、しかも許可も無い: 先に「有効にする」を出す
            waiting.1.controller.update { $0.settings.isEnabled = false }
            try Self.renderOnboarding(waiting.0, appearance: appearance, name: "onboarding-2-blocked-disabled-\(suffix)")

            granted.0.close()
            waiting.0.close()
            reminder.0.close()
        }
    }

    @Test("メニューバーのアイコン")
    func menuBarIcons() throws {
        for (suffix, background, tint) in [("light", NSColor(white: 0.93, alpha: 1), NSColor.black), ("dark", NSColor(white: 0.16, alpha: 1), NSColor.white)] {
            let scale: CGFloat = 8
            let canvas = MenuBarIconGeometry.canvas
            let states = MenuBarIconState.allCases
            let size = CGSize(width: (canvas.width * scale + 24) * CGFloat(states.count) + 24, height: canvas.height * scale + 48)
            let image = NSImage(size: size, flipped: false) { rect in
                background.setFill()
                rect.fill()
                for (index, state) in states.enumerated() {
                    let icon = MenuBarIconRenderer.image(for: state)
                    let tinted = NSImage(size: icon.size, flipped: false) { iconRect in
                        icon.draw(in: iconRect)
                        tint.set()
                        iconRect.fill(using: .sourceAtop)
                        return true
                    }
                    let alpha: CGFloat = state == .disabled ? 0.5 : 1
                    tinted.draw(
                        in: CGRect(x: 24 + CGFloat(index) * (canvas.width * scale + 24), y: 24, width: canvas.width * scale, height: canvas.height * scale),
                        from: .zero,
                        operation: .sourceOver,
                        fraction: alpha
                    )
                }
                return true
            }
            try Self.write(image, name: "menubar-icons-\(suffix)")
        }
    }

    // MARK: - 部品

    /// 前面のアプリは Xcode（練習の図に Xcode のボタンが並ぶ）
    static func onboardingModel(installed: Set<String>, granted: Bool, trackpad: Bool = true) -> (OnboardingModel, ShellControllerHarness) {
        let harness = ShellControllerHarness(installed: installed, accessibilityGranted: granted)
        harness.frontmost.current = ShellFixtures.running(ShellFixtures.xcode, name: "Xcode")
        harness.touchSource.isAvailable = trackpad
        harness.controller.start()
        let model = OnboardingModel(
            controller: harness.controller,
            license: harness.license,
            permissions: harness.permissions,
            frontmostApp: harness.frontmost,
            touchSource: harness.touchSource
        )
        model.announce = { _ in }
        model.scheduleAfter = { _, _ in }
        return (model, harness)
    }

    static func renderOnboarding(_ model: OnboardingModel, appearance: NSAppearance.Name, name: String) throws {
        try render(
            OnboardingView(model: model, onOpenSettings: {}, onFinish: {})
                .background(Color(nsColor: .windowBackgroundColor)),
            size: OnboardingLayout.windowSize,
            appearance: appearance,
            name: name
        )
    }

    /// 画面に出さないウィンドウに置いて、本物の AppKit の部品で描く
    static func render<V: View>(_ view: V, size: CGSize, appearance: NSAppearance.Name, name: String) throws {
        let hosting = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
        hosting.frame = CGRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: hosting.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: appearance)
        window.contentView = hosting
        hosting.layoutSubtreeIfNeeded()
        // SwiftUI の更新（画像の読み込みなど）を流す
        RunLoop.main.run(until: Date().addingTimeInterval(0.15))
        hosting.layoutSubtreeIfNeeded()
        let rep = try #require(hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds))
        hosting.cacheDisplay(in: hosting.bounds, to: rep)
        let data = try #require(rep.representation(using: .png, properties: [:]))
        try data.write(to: try url(name))
    }

    static func write(_ image: NSImage, name: String) throws {
        let tiff = try #require(image.tiffRepresentation)
        let rep = try #require(NSBitmapImageRep(data: tiff))
        let data = try #require(rep.representation(using: .png, properties: [:]))
        try data.write(to: try url(name))
    }

    static func url(_ name: String) throws -> URL {
        let directory = URL(fileURLWithPath: try #require(shotsDirectory), isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent("\(name).png")
    }
}
