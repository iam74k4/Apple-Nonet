// 担当: ui-shell（クラス名・init・HUDPresenting への準拠は契約）
import AppKit
import NonetCore
import os
import SwiftUI

private let logger = Logger(subsystem: "com.iam74k4.Nonet", category: "ui-shell")

/// HUD・トースト・結果のパネル。前面アプリからフォーカスを奪わない、最前面のパネルに出す。
/// update はハイライトが変わるたびに呼ばれるので、パネルとホスティングビューは使い回し、中身のモデルだけを書き換える
@MainActor
public final class HUDWindowController: HUDPresenting {
    private let screens: () -> [HUDScreenGeometry]
    private let mouseLocation: () -> CGPoint
    /// システム設定の「コントラストを上げる」。HUD とトーストを出すたびに読み直す
    private let prefersIncreasedContrast: () -> Bool
    /// システム設定の「視差効果を減らす」。HUD を出すたびに読み直す
    private let prefersReducedMotion: () -> Bool
    /// システム設定の「透明度を下げる」。HUD とトーストを出すたびに読み直す（HUD は台を不透明に、トーストは面を不透明にする）
    private let prefersReducedTransparency: () -> Bool

    private let hudStore = HUDStore()
    private lazy var hudPanel: HUDOverlayPanel = {
        let panel = HUDOverlayPanel()
        panel.contentView = HUDOverlayPanel.hostingView(HUDRootView(store: hudStore))
        return panel
    }()
    private lazy var hudFader = HUDPanelFader(panel: hudPanel)
    /// 表示中の HUD の見た目の枠（影の余白を含まない）と、その画面
    private var hudFrame: CGRect?
    private var hudScreen: HUDScreenGeometry?
    /// 表示中の HUD の地図の枠（主画面の左上が原点、y が下向き）。デモがポインタを台本の指の位置へ動かすのに読む
    public private(set) var mapFrame: CGRect?

    private let toast = HUDToastPresenter()
    private let result = HUDResultPanelController()
    private let placementPreview = HUDPlacementPreviewController()
    /// 強く押し込んでから開くまでの輪（テストで確かめる）
    let pressProgress = HUDPressProgressController()
    /// 「最近のスクショ」のトレイ（テストで中を確かめる）
    let screenshotTray = HUDScreenshotTrayController()
    /// 撮ったスクショを右下に残すトレイ（設定の GlobalSettings.screenshotShelf）
    let screenshotShelf = HUDScreenshotShelfController()
    private var screenshotShelfObserver: ShellObserver<Bool>?

    public convenience init() {
        self.init(
            screens: { HUDScreenGeometry.current() },
            mouseLocation: { NSEvent.mouseLocation },
            prefersIncreasedContrast: { NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast },
            prefersReducedMotion: { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion },
            prefersReducedTransparency: { NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency }
        )
    }

    init(
        screens: @escaping () -> [HUDScreenGeometry],
        mouseLocation: @escaping () -> CGPoint,
        prefersIncreasedContrast: @escaping () -> Bool = { false },
        prefersReducedMotion: @escaping () -> Bool = { false },
        prefersReducedTransparency: @escaping () -> Bool = { false }
    ) {
        self.screens = screens
        self.mouseLocation = mouseLocation
        self.prefersIncreasedContrast = prefersIncreasedContrast
        self.prefersReducedMotion = prefersReducedMotion
        self.prefersReducedTransparency = prefersReducedTransparency
    }

    /// 帯を円の下に出すか（テスト用）
    var pillBelow: Bool { hudStore.pillBelow }
    /// 「透明度を下げる」を読んだ値（テスト用）
    var reduceTransparency: Bool { hudStore.reduceTransparency }
    /// ページか層を切り替えた直後の、出ていく輪と層の名前（テスト用）
    var turn: HUDTurn? { hudStore.turn }
    var layerName: HUDLayerName? { hudStore.layerName }

    /// HUD を表示中か（フェードアウト中は含まない）
    var isShowingHUD: Bool { hudFader.isShowing }

    /// 出す（ポインタを中心にした円）。円を囲む正方形の枠（主画面の左上が原点）を返す。表示中にもう一度呼ばれたら、位置を動かさずに中身だけ変える
    @discardableResult
    public func show(_ model: HUDModel) -> CGRect? {
        if hudFader.isShowing, hudFrame != nil {
            return update(model) ?? mapFrame
        }
        let cursor = mouseLocation()
        guard let screen = HUDPlacement.screen(containing: cursor, in: screens()) else {
            logger.error("HUD を出す画面が見つからない")
            return nil
        }
        let model = HUDPlacement.fitted(model, in: screen)
        hudStore.resetTurn()
        hudStore.model = model
        hudStore.increasedContrast = prefersIncreasedContrast()
        hudStore.reduceMotion = prefersReducedMotion()
        hudStore.reduceTransparency = prefersReducedTransparency()
        let frame = HUDPlacement.hudFrame(size: HUDLayout.size(for: model), metrics: HUDMetrics(scale: model.scale), cursor: cursor, screen: screen)
        place(frame, screen: screen)
        hudFader.show()
        // フェードアウト中の前の HUD があっても、新しい HUD として最初から読む
        HUDAccessibility.announce(HUDAnnouncement.announcement(from: nil, to: model) ?? "")
        return mapFrame
    }

    /// 中身を変える。大きさが変わるときは、円（ポインタが選ぶ場所）を動かさずに下へ伸び縮みさせ、新しい枠を返す
    @discardableResult
    public func update(_ model: HUDModel) -> CGRect? {
        guard hudFader.isShowing, let frame = hudFrame, let screen = hudScreen else { return nil }
        let model = HUDPlacement.fitted(model, in: screen)
        let previous = hudStore.model
        guard previous != model else { return nil }
        // ページか層が替わった: 前の輪を残して押し出す
        if let previous, HUDTurn.pageKey(previous) != HUDTurn.pageKey(model) {
            hudStore.beginTurn(from: previous, to: model)
        }
        hudStore.model = model
        let size = HUDLayout.size(for: model)
        var resized: CGRect?
        if size != frame.size {
            resized = HUDPlacement.resized(frame, to: size, in: screen)
            place(resized!, screen: screen)
        }
        if let announcement = HUDAnnouncement.announcement(from: previous, to: model) {
            HUDAccessibility.announce(announcement)
        }
        return resized == nil ? nil : mapFrame
    }

    public func showPlacementPreview(_ frame: CGRect) {
        placementPreview.show(frame, animated: !prefersReducedMotion())
    }

    public func hidePlacementPreview() {
        placementPreview.hide()
    }

    public func hide() {
        placementPreview.hide()
        guard hudFader.isShowing else { return }
        hudFrame = nil
        hudScreen = nil
        mapFrame = nil
        hudFader.hide { [weak self] in
            self?.hudStore.resetTurn()
            self?.hudStore.model = nil
        }
    }

    public func showToast(_ toast: ToastModel) {
        guard let screen = HUDPlacement.screen(containing: mouseLocation(), in: screens()) else {
            logger.error("トーストを出す画面が見つからない")
            return
        }
        self.toast.show(toast, on: screen, increasedContrast: prefersIncreasedContrast())
    }

    public func hideToast() {
        toast.hide()
    }

    public func showResult(_ result: ResultModel) {
        let cursor = mouseLocation()
        guard let screen = HUDPlacement.screen(containing: cursor, in: screens()) else {
            logger.error("結果のパネルを出す画面が見つからない")
            return
        }
        // HUD を出していた場所（ポインタの近く）に出す
        let anchor = hudFrame.map { CGPoint(x: $0.midX, y: $0.midY) } ?? cursor
        self.result.show(result, centeredAt: anchor, on: screen)
    }

    public func showPressProgress(duration: TimeInterval) {
        pressProgress.prefersReducedMotion = prefersReducedMotion
        pressProgress.show(at: mouseLocation(), duration: duration)
    }

    public func hidePressProgress() {
        pressProgress.hide()
    }

    /// 「最近のスクショ」のトレイを、HUD を出していた場所（無ければポインタ）の近くに出す。コピーしたらトーストで知らせる
    public func showScreenshotTray(_ options: ScreenshotTrayAction) {
        let cursor = mouseLocation()
        guard let screen = HUDPlacement.screen(containing: cursor, in: screens()) else {
            logger.error("トレイを出す画面が見つからない")
            return
        }
        if screenshotTray.onCopied == nil {
            screenshotTray.onCopied = { [weak self] _ in
                self?.showToast(ToastModel(
                    title: String(localized: "スクリーンショットをコピーしました", bundle: .module),
                    detail: String(localized: "⌘V で貼り付けられます", bundle: .module),
                    icon: .symbol("photo.on.rectangle"),
                    style: .success
                ))
            }
        }
        if screenshotTray.onTrashFailed == nil {
            screenshotTray.onTrashFailed = { [weak self] item in
                self?.showToast(ToastModel(
                    title: String(localized: "ゴミ箱に入れられませんでした", bundle: .module),
                    detail: item.url.lastPathComponent,
                    style: .failure
                ))
            }
        }
        let anchor = hudFrame.map { CGPoint(x: $0.midX, y: $0.midY) } ?? cursor
        screenshotTray.show(options, centeredAt: anchor, on: screen)
    }

    /// 設定の「撮ったスクショを右下に残す」に合わせて、右下のトレイを動かす・止める（設定を変えたらすぐに）
    public func followScreenshotShelfSetting(of controller: NonetController) {
        screenshotShelf.screens = screens
        screenshotShelf.mouseLocation = mouseLocation
        screenshotShelf.onCopied = { [weak self] _ in
            self?.showToast(ToastModel(
                title: String(localized: "スクリーンショットをコピーしました", bundle: .module),
                detail: String(localized: "⌘V で貼り付けられます", bundle: .module),
                icon: .symbol("photo.on.rectangle"),
                style: .success
            ))
        }
        screenshotShelf.onTrashFailed = { [weak self] item in
            self?.showToast(ToastModel(
                title: String(localized: "ゴミ箱に入れられませんでした", bundle: .module),
                detail: item.url.lastPathComponent,
                style: .failure
            ))
        }
        screenshotShelf.onTurnOff = { [weak controller] in
            controller?.update { $0.settings.screenshotShelf = false }
        }
        let thumbnail = ScreenshotThumbnailSetting.live()
        screenshotShelf.systemThumbnail = thumbnail
        // 前に切ったまま終わった（落ちた）: トレイがオフなら戻す（オンなら、すぐ下でまた切る）
        if controller.configuration.settings.screenshotShelf == false {
            thumbnail?.restore()
        }
        screenshotShelfObserver = ShellObserver({ [weak controller] in
            controller?.configuration.settings.screenshotShelf ?? false
        }, onChange: { [weak self] enabled in
            self?.screenshotShelf.setEnabled(enabled)
        })
    }

    /// 終了するとき: 右下のトレイのために切った macOS のサムネイルを戻す（次に起動したら、トレイがオンならまた切る）
    public func restoreSystemScreenshotThumbnail() {
        screenshotShelf.systemThumbnail?.restore()
    }

    #if DEBUG
    /// 見た目の確認用: folder を保存先として右下のトレイを動かす（設定は書き換えない）
    public func previewScreenshotShelf(folder: URL) {
        // 見本では、この Mac の macOS のサムネイルの設定に触らない
        screenshotShelf.systemThumbnail = nil
        screenshotShelf.location = { folder }
        screenshotShelf.setEnabled(true)
    }

    /// 見た目の確認用: ポインタを乗せたときのように広げる・束に戻す
    public func previewScreenshotShelfSpread(_ spread: Bool) {
        screenshotShelf.setExpanded(spread)
    }

    /// 見た目の確認用: いちばん新しい1枚にポインタを乗せたように見せる（false で外す）
    public func previewScreenshotShelfHoverNewest(_ hover: Bool) {
        screenshotShelf.previewHoverNewest(hover)
    }
    #endif

    private func place(_ frame: CGRect, screen: HUDScreenGeometry) {
        hudFrame = frame
        hudScreen = screen
        if let model = hudStore.model, let primary = screens().first?.frame {
            let metrics = HUDMetrics(scale: model.scale)
            mapFrame = HUDPlacement.mapFrame(hudFrame: frame, metrics: metrics, primaryScreen: primary)
            hudStore.pillBelow = HUDPlacement.pillFitsBelow(hudFrame: frame, metrics: metrics, screen: screen)
        }
        // 余白は HUDRootView の padding と同じ（倍率に合わせる）
        let margin = HUDMetrics(scale: hudStore.model?.scale ?? 1).shadowMargin
        hudPanel.setFrame(frame.insetBy(dx: -margin, dy: -margin), display: true)
    }
}
