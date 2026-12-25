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
    /// 表示中のボードの見た目の枠（影の余白を含まない）と、その画面
    private var hudFrame: CGRect?
    private var hudScreen: HUDScreenGeometry?

    private let toast = HUDToastPresenter()
    private let result = HUDResultPanelController()
    private let placementPreview = HUDPlacementPreviewController()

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

    /// 「透明度を下げる」を読んだ値（テスト用）
    var reduceTransparency: Bool { hudStore.reduceTransparency }
    /// いま出している中身（テスト用）
    var currentModel: HUDModel? { hudStore.model }
    /// ボードの見た目の枠（AppKit の座標。テスト用）
    var boardFrame: CGRect? { hudFrame }

    /// HUD を表示中か（フェードアウト中は含まない）
    var isShowingHUD: Bool { hudFader.isShowing }

    /// ボードを、ポインタのある画面の中央に出す。表示中にもう一度呼ばれたら、中身だけ変える
    public func show(_ model: HUDModel) {
        if hudFader.isShowing, hudFrame != nil {
            update(model)
            return
        }
        guard let screen = HUDPlacement.screen(containing: mouseLocation(), in: screens()) else {
            logger.error("HUD を出す画面が見つからない")
            return
        }
        let model = HUDPlacement.fitted(model, in: screen)
        hudStore.model = model
        hudStore.increasedContrast = prefersIncreasedContrast()
        hudStore.reduceMotion = prefersReducedMotion()
        hudStore.reduceTransparency = prefersReducedTransparency()
        place(HUDPlacement.boardFrame(size: HUDLayout.size(for: model), screen: screen), screen: screen)
        hudFader.show()
        // フェードアウト中の前のボードがあっても、新しいボードとして最初から読む
        HUDAccessibility.announce(HUDAnnouncement.announcement(from: nil, to: model) ?? "")
    }

    /// 中身を変える。大きさが変わるときは、画面の中央に置き直す
    public func update(_ model: HUDModel) {
        guard hudFader.isShowing, let frame = hudFrame, let screen = hudScreen else { return }
        let model = HUDPlacement.fitted(model, in: screen)
        let previous = hudStore.model
        guard previous != model else { return }
        hudStore.model = model
        let size = HUDLayout.size(for: model)
        if size != frame.size {
            place(HUDPlacement.boardFrame(size: size, screen: screen), screen: screen)
        }
        if let announcement = HUDAnnouncement.announcement(from: previous, to: model) {
            HUDAccessibility.announce(announcement)
        }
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
        hudFader.hide { [weak self] in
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
        // ボードを出していた場所（閉じた後なら、ポインタの近く）に出す
        let anchor = hudFrame.map { CGPoint(x: $0.midX, y: $0.midY) } ?? cursor
        self.result.show(result, centeredAt: anchor, on: screen)
    }

    private func place(_ frame: CGRect, screen: HUDScreenGeometry) {
        hudFrame = frame
        hudScreen = screen
        // 余白は HUDRootView の padding と同じ（倍率に合わせる）
        let margin = HUDMetrics(scale: hudStore.model?.scale ?? 1).shadowMargin
        hudPanel.setFrame(frame.insetBy(dx: -margin, dy: -margin), display: true)
    }
}
