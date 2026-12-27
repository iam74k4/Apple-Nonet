// 担当: ui-shell
// 右下のスクショのトレイ（設定の「撮ったスクショを右下に残す」。GlobalSettings.screenshotShelf）。
// スクリーンショットの保存先を見張り、新しく撮ったスクリーンショットと画面の収録を、画面の右下に新しい順に積む。
// ✕ か「すべて消す」で外すまで出したまま。クリックでコピー、ドラッグでそのまま添付する。
// 前面のアプリを替えない（キーにならない）パネル。ファイルは消さない（右クリックの「ゴミ箱に入れる」だけが消す）
import AppKit
import Darwin
import NonetCore
import Observation
import SwiftUI

/// トレイの寸法と置き場所。NSScreen に触れない純粋な計算。
/// ふだんは1枚分の「束」（新しい1枚の後ろに古いものが少しのぞく）。ポインタを乗せると、上へ広げて1枚ずつ浮かせて並べる
enum HUDScreenshotShelfLayout {
    static let thumbnailSize = CGSize(width: 184, height: 115)
    static let spacing: CGFloat = 8
    static let padding: CGFloat = 10
    /// 影を描くための、パネルの外側の透明な余白
    static let outer: CGFloat = 12
    /// 読めないときの知らせの見出しの行
    static let headerHeight: CGFloat = 22
    /// 広げたときの、いちばん上の「すべて消す」の高さ
    static let clearButtonHeight: CGFloat = 24
    /// 広げたときに、画像の下に出す時刻の札の高さ
    static let captionHeight: CGFloat = 18
    /// 画像と時刻の札の間
    static let captionGap: CGFloat = 4
    /// 広げたときの1枚分（画像と時刻の札）の高さ
    static var itemHeight: CGFloat { thumbnailSize.height + captionGap + captionHeight }
    /// 広げたときの、1枚分どうしの間
    static let itemSpacing: CGFloat = 10
    /// 束で、後ろの1枚が上にのぞく高さ
    static let peek: CGFloat = 7
    /// 束で後ろにのぞかせる枚数
    static let peekingCount = 2
    /// 読めないときの知らせの高さ
    static let messageHeight: CGFloat = 112
    /// 画面の使える範囲の右下の角から、見える面までの間（macOS のサムネイルと同じくらい）
    static let margin: CGFloat = 16
    /// 積む数の上限（古いものからトレイを外れる。ファイルはそのまま）
    static let maxItems = 5
    /// サムネイルの長い辺の画素数（Retina で 184pt を描ける大きさ）
    static let thumbnailPixels = 420

    /// 広げたときに、画面の高さに収まる枚数（小さな画面では、上限より少なく見せる）
    static func visibleCount(_ count: Int, screenHeight: CGFloat) -> Int {
        let room = screenHeight - margin * 2 - padding * 2 - clearButtonHeight
        let fits = Int((room / (itemHeight + itemSpacing)).rounded(.down))
        return min(count, maxItems, max(fits, 1))
    }

    /// 束の大きさ（後ろにのぞく枚数の分だけ高い）
    static func pileSize(count: Int) -> CGSize {
        let peeking = CGFloat(min(max(count - 1, 0), peekingCount))
        return CGSize(
            width: outer * 2 + padding * 2 + thumbnailSize.width,
            height: outer * 2 + padding * 2 + thumbnailSize.height + peek * peeking
        )
    }

    /// 広げて visible 枚を並べる（message なら知らせ）ときの大きさ
    static func listSize(visible: Int, message: Bool) -> CGSize {
        var height = outer * 2 + padding * 2
        if message {
            height += headerHeight + spacing + messageHeight
        } else {
            height += clearButtonHeight + CGFloat(visible) * (itemSpacing + itemHeight)
        }
        return CGSize(width: outer * 2 + padding * 2 + thumbnailSize.width, height: height)
    }

    /// 使える範囲（メニューバーと Dock を除く）の右下の角に置く。大きさが変わっても下の端は動かさず、上へ伸び縮みする。
    /// 透明な余白（outer）の分だけ角に寄せ、見える面と角の間を margin にする
    static func frame(size: CGSize, in screen: HUDScreenGeometry) -> CGRect {
        let visible = screen.visibleFrame
        let inset = margin - outer
        let rect = CGRect(
            x: visible.maxX - inset - size.width,
            y: visible.minY + inset,
            width: size.width,
            height: min(size.height, visible.height - inset * 2)
        )
        return rect.integral
    }
}

@MainActor
@Observable
final class HUDScreenshotShelfStore {
    /// 新しい順
    var items: [ScreenshotItem] = []
    var thumbnails: [URL: NSImage] = [:]
    /// ポインタを乗せて広げている（乗せていないときは束）
    var isExpanded = false
    /// いつも広げておく（VoiceOver を使っているとき。束の後ろのものにも届くように）
    var staysExpanded = false
    /// 並べる枚数（画面の高さに収まる数）
    var visibleCount = HUDScreenshotShelfLayout.maxItems
    /// 保存先を読めない（notPermitted・missingFolder）。読めているときは nil
    var problem: ScreenshotListing?
    /// 表示の基準の時刻（「3分前」）
    var now = Date()
    /// トレイの上のポインタの位置（左上が原点。外にあれば nil）。乗せた1枚を目立たせるのに使う
    var pointer: CGPoint?

    /// 並べて見せる（広げている・いつも広げる・知らせがある）
    var showsList: Bool { isExpanded || staysExpanded || problem != nil }
}

/// 前面のアプリを替えず、キーにもならないパネル。すべての操作スペースとフルスクリーンのアプリの上に出したままにする。
/// 影は中身（束のカード・広げたときの面）が描く
final class HUDScreenshotShelfPanel: NSPanel {
    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 228, height: 160),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        animationBehavior = .utilityWindow
        title = String(localized: "スクリーンショットのトレイ", bundle: .module)
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Nonet が前面でなくても、1回目のクリックでボタンを押せる・ドラッグを始められるホスティングビュー。
/// ポインタが入った・出た・動いたを知らせる（前面でないアプリのパネルでも届くように、自分で見張る）
final class HUDShelfHostingView<Content: View>: NSHostingView<Content> {
    var onPointerInside: ((Bool) -> Void)?
    /// ポインタの位置（左上が原点）。出たら nil
    var onPointerMoved: ((CGPoint?) -> Void)?
    private var pointerArea: NSTrackingArea?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let pointerArea { removeTrackingArea(pointerArea) }
        let area = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .mouseMoved, .activeAlways, .inVisibleRect], owner: self, userInfo: nil)
        addTrackingArea(area)
        pointerArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        if event.trackingArea === pointerArea {
            onPointerInside?(true)
            onPointerMoved?(topLeftPoint(of: event))
        }
    }

    override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        onPointerMoved?(topLeftPoint(of: event))
    }

    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        if event.trackingArea === pointerArea {
            onPointerInside?(false)
            onPointerMoved?(nil)
        }
    }

    private func topLeftPoint(of event: NSEvent) -> CGPoint {
        let point = convert(event.locationInWindow, from: nil)
        return isFlipped ? point : CGPoint(x: point.x, y: bounds.height - point.y)
    }
}

/// フォルダの中身が変わったら知らせる（kqueue。ファイルの中身は読まない）。続けて変わったら、落ち着いてから1回だけ知らせる
@MainActor
final class ScreenshotFolderWatcher {
    /// 中身が変わった
    var onChange: (() -> Void)?
    /// フォルダそのものが消えた・名前が変わった（見張り直す）
    var onFolderGone: (() -> Void)?
    private var source: DispatchSourceFileSystemObject?
    private var pending: DispatchWorkItem?
    static let settleDelay: TimeInterval = 0.3

    var isWatching: Bool { source != nil }

    /// 見張り始める。開けなければ false
    @discardableResult
    func watch(_ folder: URL) -> Bool {
        stop()
        let descriptor = open(folder.path(percentEncoded: false), O_EVTONLY)
        guard descriptor >= 0 else { return false }
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: descriptor, eventMask: [.write, .delete, .rename, .revoke], queue: .main)
        source.setEventHandler { [weak self] in
            MainActor.assumeIsolated {
                guard let self, let source = self.source else { return }
                if !source.data.isDisjoint(with: [.delete, .rename, .revoke]) {
                    self.stop()
                    self.onFolderGone?()
                } else {
                    self.scheduleChange()
                }
            }
        }
        source.setCancelHandler { close(descriptor) }
        self.source = source
        source.resume()
        return true
    }

    func stop() {
        pending?.cancel()
        pending = nil
        source?.cancel()
        source = nil
    }

    private func scheduleChange() {
        pending?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated { self?.onChange?() }
        }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.settleDelay, execute: work)
    }
}

@MainActor
final class HUDScreenshotShelfController {
    typealias Layout = HUDScreenshotShelfLayout

    private let store = HUDScreenshotShelfStore()
    private var panel: HUDScreenshotShelfPanel?
    private let watcher = ScreenshotFolderWatcher()
    private var arrivals: ScreenshotArrivals?
    /// 見張っている保存先
    private(set) var folder: URL?
    private(set) var isEnabled = false
    /// オンにするたび・見張り直すたびに増やす（前に頼んだ探し物の結果を、新しい見張りに混ぜない）
    private var generation = 0
    private var startTask: Task<Void, Never>?
    private var scanTask: Task<Void, Never>?
    /// 探している
    private var isScanning = false
    /// 探している間に、また変わった（探し終えたらもう1回探す）
    private var rescanPending = false
    private var thumbnailTasks: [URL: Task<Void, Never>] = [:]
    /// 保存先の設定が変わったか・読めるようになったかを確かめ、「何分前」を更新する
    private var refreshTimer: Timer?
    private var screenObserver: NSObjectProtocol?
    /// 出している画面（出している間は動かさない）
    private var screen: HUDScreenGeometry?
    /// ポインタが入った・出たあと、少し待ってから広げる・束に戻す
    private var hoverTimer: Timer?
    /// 束に戻す動きを見せ終えてから、パネルを小さくする
    private var shrinkWork: DispatchWorkItem?

    static let refreshInterval: TimeInterval = 15
    /// 束に戻す動きの長さ（見せ終えてからパネルを小さくする）
    static let collapseAnimation: TimeInterval = 0.22
    /// 一度に読む保存先の一覧の数（新しい順）
    nonisolated static let scanLimit = 30

    // 差し替えられるもの（テスト）
    var screens: () -> [HUDScreenGeometry] = { HUDScreenGeometry.current() }
    var mouseLocation: () -> CGPoint = { NSEvent.mouseLocation }
    var now: () -> Date = { Date() }
    /// スクリーンショットの保存先（⇧⌘5 の「オプション」。読むたびに設定を読み直す）
    var location: @Sendable () -> URL = {
        ScreenshotFolder.location(defaults: UserDefaults(suiteName: ScreenshotFolder.defaultsDomain))
    }
    /// 保存先のスクリーンショットと収録を新しい順に探す（初めては macOS がフォルダを読む許可を確かめるので、メインスレッドでは呼ばない）
    var list: @Sendable (URL) -> ScreenshotListing = { folder in
        ScreenshotFolder.recent(
            in: folder,
            limit: HUDScreenshotShelfController.scanLimit,
            includesVideos: true,
            namePrefixes: ScreenshotFolder.namePrefixes(defaults: UserDefaults(suiteName: ScreenshotFolder.defaultsDomain))
        )
    }
    /// フォルダを見張る（テストではファイルを開かないように false にし、receive を直に呼ぶ）
    var watchesFolder = true
    var fileExists: (URL) -> Bool = { FileManager.default.fileExists(atPath: $0.path(percentEncoded: false)) }
    var writeToPasteboard: (ScreenshotItem) -> Bool = { HUDScreenshotTrayController.write($0, to: .general) }
    var revealInFinder: (URL) -> Void = { NSWorkspace.shared.activateFileViewerSelecting([$0]) }
    var openURL: (URL) -> Void = { NSWorkspace.shared.open($0) }
    var moveToTrash: (URL) async throws -> Void = { url in
        _ = try await NSWorkspace.shared.recycle([url])
    }
    /// サムネイルを読む（テストでは読まない）
    var loadsThumbnails = true
    /// ポインタが入ってから広げるまで（通りすがりに広げない）。0 ならすぐ
    var expandDelay: TimeInterval = 0.12
    /// ポインタが出てから束に戻すまで。0 ならすぐ
    var collapseDelay: TimeInterval = 0.45
    /// ボタンを押している（ドラッグしている間は束に戻さない）
    var isMouseDown: () -> Bool = { NSEvent.pressedMouseButtons != 0 }
    /// VoiceOver を使っている（いつも広げておく）
    var isVoiceOverOn: () -> Bool = { NSWorkspace.shared.isVoiceOverEnabled }
    /// コピーした（トーストで知らせる）
    var onCopied: ((ScreenshotItem) -> Void)?
    var onTrashFailed: ((ScreenshotItem) -> Void)?
    /// 読めないときの「オフにする」（設定を書き換える）
    var onTurnOff: (() -> Void)?
    /// macOS のフローティングサムネール。オンの間は切り、オフにしたら戻す（nil なら触らない。テストと見本の表示）
    var systemThumbnail: ScreenshotThumbnailSetting?

    var items: [ScreenshotItem] { store.items }
    var isVisible: Bool { panel?.isVisible == true }
    /// 広げている（束でない）
    var isExpanded: Bool { store.showsList }
    var problem: ScreenshotListing? { store.problem }
    /// 出している枠（テスト用）
    var panelFrame: CGRect? { panel?.frame }

    /// 設定のオン・オフ。オンにしたら保存先を見張り始め、オフにしたらトレイを空にして隠す
    func setEnabled(_ enabled: Bool) {
        guard enabled != isEnabled else { return }
        isEnabled = enabled
        if enabled {
            systemThumbnail?.hide()
            startWatching()
            startRefreshing()
        } else {
            systemThumbnail?.restore()
            stopWatching()
            refreshTimer?.invalidate()
            refreshTimer = nil
            if let screenObserver {
                NotificationCenter.default.removeObserver(screenObserver)
                self.screenObserver = nil
            }
            clearAll()
            store.problem = nil
            layOut()
        }
    }

    /// 見張り始めの一覧を読み終えるまで待つ（テスト用）。
    /// 待っている間に見張り直したら（15 秒ごとの確認が重なったときなど）、新しいほうも待つ
    func waitUntilStarted() async {
        var waited: Int
        repeat {
            waited = generation
            await startTask?.value
        } while waited != generation
    }

    /// 探し終えるまで待つ（テスト用）
    func waitForScan() async {
        await scanTask?.value
    }

    /// 保存先の今の一覧を読み、そこにあるものを「もう見たもの」として見張り始める。トレイに積んだものはそのまま
    private func startWatching() {
        generation += 1
        let current = generation
        watcher.stop()
        scanTask?.cancel()
        isScanning = false
        rescanPending = false
        arrivals = nil
        let since = now()
        let folder = location()
        self.folder = folder
        let list = self.list
        startTask = Task { [weak self] in
            let listing = await Task.detached(priority: .utility) { list(folder) }.value
            guard let self, self.isEnabled, self.generation == current else { return }
            self.begin(with: listing, folder: folder, since: since)
        }
    }

    private func begin(with listing: ScreenshotListing, folder: URL, since: Date) {
        switch listing {
        case .found(let items, _):
            arrivals = ScreenshotArrivals(existing: items, since: since)
            store.problem = nil
            if watchesFolder {
                watcher.onChange = { [weak self] in self?.scan() }
                watcher.onFolderGone = { [weak self] in self?.startWatching() }
                if !watcher.watch(folder) {
                    store.problem = .notPermitted(folder: folder)
                }
            }
        case .notPermitted, .missingFolder:
            arrivals = nil
            store.problem = listing
        }
        pruneMissing()
        layOut()
    }

    private func stopWatching() {
        generation += 1
        startTask?.cancel()
        scanTask?.cancel()
        isScanning = false
        rescanPending = false
        watcher.stop()
        arrivals = nil
        folder = nil
    }

    /// 保存先が変わったので、もう一度読む（探している間に変わったら、探し終えてからもう1回）
    func scan() {
        guard isEnabled, let folder, arrivals != nil else { return }
        guard !isScanning else {
            rescanPending = true
            return
        }
        let current = generation
        let list = self.list
        isScanning = true
        scanTask = Task { [weak self] in
            let listing = await Task.detached(priority: .userInitiated) { list(folder) }.value
            guard let self else { return }
            self.isScanning = false
            guard self.isEnabled, self.generation == current else { return }
            self.receive(listing)
            if self.rescanPending {
                self.rescanPending = false
                self.scan()
            }
        }
    }

    /// 保存先の一覧を受け取り、新しく撮ったものを上に積む。トレイにあるもので、ファイルが無くなったもの（ゴミ箱に入れた・動かした）は外す
    func receive(_ listing: ScreenshotListing) {
        guard isEnabled, case .found(let items, _) = listing, var arrivals else { return }
        let arrived = arrivals.take(from: items)
        self.arrivals = arrivals
        let removed = pruneMissing()
        guard !arrived.isEmpty || removed else { return }
        if !arrived.isEmpty {
            store.items.insert(contentsOf: arrived.reversed(), at: 0)
            for dropped in store.items.dropFirst(Layout.maxItems) {
                forget(dropped.url)
            }
            store.items = Array(store.items.prefix(Layout.maxItems))
            store.now = now()
            loadThumbnails(for: arrived)
            HUDAccessibility.announce(Self.announcement(arrived: arrived.count))
        }
        layOut()
    }

    /// ファイルが無くなったものをトレイから外す。外したら true
    @discardableResult
    private func pruneMissing() -> Bool {
        let missing = store.items.filter { !fileExists($0.url) }
        guard !missing.isEmpty else { return false }
        for item in missing { forget(item.url) }
        store.items.removeAll { item in missing.contains(item) }
        return true
    }

    /// その1枚をクリップボードに入れる（画像と、ファイルとして貼り付けられる場所の両方）。トレイには残す
    func copy(_ item: ScreenshotItem) {
        guard writeToPasteboard(item) else { return }
        ShellClipboard.didWrite()
        onCopied?(item)
    }

    /// トレイから外す（ファイルはそのまま）
    func remove(_ item: ScreenshotItem) {
        guard store.items.contains(item) else { return }
        forget(item.url)
        store.items.removeAll { $0 == item }
        layOut()
    }

    /// すべてトレイから外して隠す（ファイルはそのまま）
    func clearAll() {
        for item in store.items { forget(item.url) }
        store.items = []
        layOut()
    }

    func reveal(_ item: ScreenshotItem) {
        revealInFinder(item.url)
    }

    /// その1枚をゴミ箱に入れ、トレイから外す
    func trash(_ item: ScreenshotItem) async {
        do {
            try await moveToTrash(item.url)
        } catch {
            onTrashFailed?(item)
            return
        }
        remove(item)
    }

    // MARK: - 束と、広げたところ

    /// ポインタが入った（少し待って広げる）・出た（少し待って束に戻す）
    func pointerInside(_ inside: Bool) {
        hoverTimer?.invalidate()
        hoverTimer = nil
        let delay = inside ? expandDelay : collapseDelay
        guard delay > 0 else {
            hoverSettled(inside)
            return
        }
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.hoverSettled(inside) }
        }
        // 右クリックのメニューを開いている間（.eventTracking）は束に戻さない
        RunLoop.main.add(timer, forMode: .default)
        hoverTimer = timer
    }

    private func hoverSettled(_ inside: Bool) {
        hoverTimer = nil
        // ドラッグしている間に戻すと、引き出したカードが消える。離してから確かめ直す
        if !inside, isMouseDown() {
            pointerInside(false)
            return
        }
        setExpanded(inside)
    }

    /// 広げる（先にパネルを大きくしてから並べる）・束に戻す（重ねる動きを見せてからパネルを小さくする）
    func setExpanded(_ expanded: Bool) {
        shrinkWork?.cancel()
        shrinkWork = nil
        guard expanded != store.isExpanded else {
            layOut()
            return
        }
        guard !store.items.isEmpty || !expanded else { return }
        if expanded {
            store.isExpanded = true
            layOut()
            return
        }
        withAnimation(.snappy(duration: Self.collapseAnimation)) {
            store.isExpanded = false
        }
        guard collapseDelay > 0 else {
            layOut()
            return
        }
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                self?.shrinkWork = nil
                self?.layOut()
            }
        }
        shrinkWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.collapseAnimation, execute: work)
    }

    #if DEBUG
    /// 見た目の確認用: 広げたときのいちばん新しい1枚（いちばん下）の真ん中にポインタがあることにする
    func previewHoverNewest(_ hover: Bool) {
        guard hover, let height = panel?.frame.height else {
            store.pointer = nil
            return
        }
        let bottom = Layout.outer + Layout.padding + Layout.captionHeight + Layout.captionGap
        store.pointer = CGPoint(
            x: Layout.outer + Layout.padding + Layout.thumbnailSize.width / 2,
            y: height - bottom - Layout.thumbnailSize.height / 2
        )
    }
    #endif

    private func forget(_ url: URL) {
        thumbnailTasks[url]?.cancel()
        thumbnailTasks[url] = nil
        store.thumbnails[url] = nil
    }

    // MARK: - 出す・隠す

    private func layOut() {
        let hasMessage = store.problem != nil
        guard isEnabled, !store.items.isEmpty || hasMessage else {
            panel?.orderOut(nil)
            screen = nil
            hoverTimer?.invalidate()
            hoverTimer = nil
            shrinkWork?.cancel()
            shrinkWork = nil
            store.isExpanded = false
            store.pointer = nil
            return
        }
        let panel = self.panel ?? makePanel()
        // 出すときに、ポインタのある画面を選ぶ（出している間は動かさない）
        if screen == nil || !panel.isVisible {
            screen = HUDPlacement.screen(containing: mouseLocation(), in: screens())
        }
        guard let screen else { return }
        store.visibleCount = Layout.visibleCount(store.items.count, screenHeight: screen.visibleFrame.height)
        store.staysExpanded = isVoiceOverOn()
        // 知らせがあれば、知らせを先に出す（積んだものは、読めるようになったらまた見せる）
        let size = store.showsList
            ? Layout.listSize(visible: hasMessage ? 0 : store.visibleCount, message: hasMessage)
            : Layout.pileSize(count: store.items.count)
        panel.setFrame(Layout.frame(size: size, in: screen), display: true)
        if !panel.isVisible {
            panel.orderFrontRegardless()
        }
    }

    private func makePanel() -> HUDScreenshotShelfPanel {
        let panel = HUDScreenshotShelfPanel()
        let view = HUDScreenshotShelfView(
            store: store,
            onCopy: { [weak self] in self?.copy($0) },
            onRemove: { [weak self] in self?.remove($0) },
            onReveal: { [weak self] in self?.reveal($0) },
            onTrash: { [weak self] item in Task { await self?.trash(item) } },
            onClearAll: { [weak self] in self?.clearAll() },
            onOpenPrivacySettings: { [weak self] in self?.openURL(HUDScreenshotTrayView.privacySettingsURL) },
            onTurnOff: { [weak self] in self?.onTurnOff?() }
        )
        let hosting = HUDShelfHostingView(rootView: view)
        hosting.sizingOptions = []
        hosting.onPointerInside = { [weak self] inside in self?.pointerInside(inside) }
        hosting.onPointerMoved = { [weak self] point in
            guard self?.store.pointer != point else { return }
            self?.store.pointer = point
        }
        panel.contentView = hosting
        self.panel = panel
        return panel
    }

    /// 保存先の設定が変わった・読めるようになったら見張り直す。「何分前」を新しくする。画面の構成が変わったら置き直す
    private func startRefreshing() {
        refreshTimer?.invalidate()
        let timer = Timer(timeInterval: Self.refreshInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        RunLoop.main.add(timer, forMode: .common)
        refreshTimer = timer
        if screenObserver == nil {
            screenObserver = NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.screen = nil
                    self?.panel?.orderOut(nil)
                    self?.layOut()
                }
            }
        }
    }

    func refresh() {
        guard isEnabled else { return }
        store.now = now()
        // 見張り始めの一覧を読んでいる途中（許可の確認を待っているときなど）なら待つ
        guard arrivals != nil || store.problem != nil else { return }
        if location() != folder || store.problem != nil {
            startWatching()
        }
    }

    // MARK: - サムネイル

    private func loadThumbnails(for items: [ScreenshotItem]) {
        guard loadsThumbnails else { return }
        for item in items {
            let url = item.url
            let isVideo = item.isVideo
            thumbnailTasks[url] = Task { [weak self] in
                let box: ThumbnailBox
                if isVideo {
                    box = await HUDScreenshotTrayController.videoThumbnail(of: url)
                } else {
                    box = await Task.detached(priority: .userInitiated) {
                        ThumbnailBox(image: HUDScreenshotTrayController.thumbnail(of: url, maxPixels: Layout.thumbnailPixels))
                    }.value
                }
                guard let self, !Task.isCancelled else { return }
                self.thumbnailTasks[url] = nil
                if let image = box.image, self.store.items.contains(where: { $0.url == url }) {
                    self.store.thumbnails[url] = NSImage(cgImage: image, size: .zero)
                }
            }
        }
    }

    nonisolated static func announcement(arrived count: Int) -> String {
        count == 1
            ? String(localized: "スクリーンショットをトレイに置きました", bundle: .module)
            : String(localized: "スクリーンショット \(count) 枚をトレイに置きました", bundle: .module)
    }
}

// MARK: - 画面

struct HUDScreenshotShelfView: View {
    @Bindable var store: HUDScreenshotShelfStore
    let onCopy: (ScreenshotItem) -> Void
    let onRemove: (ScreenshotItem) -> Void
    let onReveal: (ScreenshotItem) -> Void
    let onTrash: (ScreenshotItem) -> Void
    let onClearAll: () -> Void
    let onOpenPrivacySettings: () -> Void
    let onTurnOff: () -> Void

    @Namespace private var cards
    /// 広げたときの、1枚ずつの画像の枠と「すべて消す」の枠（ポインタがどれに乗っているかを見る）
    @State private var frames: [AnyHashable: CGRect] = [:]

    typealias Layout = HUDScreenshotShelfLayout
    static let cornerRadius: CGFloat = 16
    static let cardRadius: CGFloat = 10
    static let space = "shelf"
    static let clearAllKey = "clearAll"
    /// 広げるときに、1枚ずつずらして出す間
    static let stagger: TimeInterval = 0.045
    /// 札（時刻・すべて消す）の地。デスクトップの上でも読めるように、暗く敷く
    static let chipFill = Color(white: 0.1).opacity(0.88)

    var body: some View {
        Group {
            if store.problem != nil {
                problemBox
            } else if store.showsList {
                list
            } else {
                pile
            }
        }
        .padding(Layout.outer)
        // パネルは下の端を動かさずに上へ伸び縮みするので、下に寄せる
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .coordinateSpace(name: Self.space)
        .onPreferenceChange(HUDShelfFrames.self) { frames = $0 }
        .animation(.snappy(duration: 0.22), value: store.showsList)
        .animation(.snappy(duration: 0.22), value: store.items)
    }

    /// ポインタが乗っているもの（広げているときだけ。✕ にも届くように、少し広めに見る）
    private var hovered: AnyHashable? {
        guard store.showsList, let pointer = store.pointer else { return nil }
        return frames.first { $0.value.insetBy(dx: -8, dy: -8).contains(pointer) }?.key
    }

    // MARK: 束

    /// 新しい1枚の後ろに、古いものを少しずつずらして重ねる。2枚以上なら枚数を右上に出す
    private var pile: some View {
        let shown = Array(store.items.prefix(Layout.peekingCount + 1).enumerated())
        let peeking = CGFloat(max(shown.count - 1, 0))
        return ZStack(alignment: .bottom) {
            ForEach(shown.reversed(), id: \.element.id) { depth, item in
                Group {
                    if depth == 0 {
                        card(item, hovered: false)
                    } else {
                        thumbnail(item)
                            .accessibilityHidden(true)
                    }
                }
                .matchedGeometryEffect(id: item.id, in: cards)
                .scaleEffect(1 - 0.05 * CGFloat(depth), anchor: .top)
                .offset(y: -Layout.peek * CGFloat(depth))
                .shadow(color: .black.opacity(depth == 0 ? 0.32 : 0.18), radius: depth == 0 ? 6 : 3, y: depth == 0 ? 3 : 1)
            }
        }
        .overlay(alignment: .topTrailing) {
            if store.items.count > 1 {
                Text(verbatim: "\(store.items.count)")
                    .font(.system(size: 11, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .frame(minWidth: 20, minHeight: 20)
                    .padding(.horizontal, store.items.count > 9 ? 4 : 0)
                    .background(Color.accentColor, in: Capsule())
                    .overlay(Capsule().strokeBorder(.white.opacity(0.9), lineWidth: 1.5))
                    .offset(x: 7, y: -7)
                    .accessibilityHidden(true)
            }
        }
        .padding(.top, Layout.peek * peeking)
        .padding(Layout.padding)
    }

    // MARK: 広げたところ

    /// 面を敷かず、1枚ずつ浮かせて並べる。古いものを上・新しいものを下（束の1枚目の近く）に。いちばん上に「すべて消す」
    private var list: some View {
        let shown = Array(store.items.prefix(store.visibleCount))
        return VStack(alignment: .trailing, spacing: Layout.itemSpacing) {
            clearAllButton
            ForEach(Array(shown.enumerated()).reversed(), id: \.element.id) { index, item in
                VStack(spacing: Layout.captionGap) {
                    card(item, hovered: hovered == AnyHashable(item.id))
                        .matchedGeometryEffect(id: item.id, in: cards)
                        .shadow(color: .black.opacity(0.32), radius: 6, y: 3)
                    caption(item)
                        .transition(.opacity)
                }
                // 新しい1枚から順に、少しずつずらして出す
                .animation(.snappy(duration: 0.3, extraBounce: 0.12).delay(store.isExpanded ? Double(index) * Self.stagger : 0), value: store.showsList)
            }
        }
        .padding(Layout.padding)
    }

    /// トレイを空にする（ファイルは消さない）。暗い地の札のボタン
    private var clearAllButton: some View {
        let isHovered = hovered == AnyHashable(Self.clearAllKey)
        return Button(action: onClearAll) {
            HStack(spacing: 5) {
                Image(systemName: "xmark")
                    .font(.system(size: 8.5, weight: .bold))
                Text("すべて消す", bundle: .module)
                    .font(.system(size: 11, weight: .medium))
            }
            .padding(.horizontal, 11)
            .frame(height: Layout.clearButtonHeight)
        }
        .buttonStyle(HUDShelfChipButtonStyle(isHovered: isHovered))
        .help(Text("トレイを空にします（ファイルは消しません）", bundle: .module))
        .background(HUDShelfFrameReader(key: Self.clearAllKey))
        .transition(.opacity)
    }

    /// 画像の下の時刻（「3分前」「12分前 · 収録」）
    private func caption(_ item: ScreenshotItem) -> some View {
        Text(HUDScreenshotTrayView.label(of: item, now: store.now))
            .font(.system(size: 11, weight: .medium))
            .monospacedDigit()
            .foregroundStyle(.white.opacity(0.88))
            .lineLimit(1)
            .padding(.horizontal, 9)
            .frame(height: Layout.captionHeight)
            .background(Self.chipFill, in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.14), lineWidth: 0.5))
            .accessibilityHidden(true)
    }

    // MARK: 読めないとき

    /// 知らせは、面を敷いた箱で出す
    private var problemBox: some View {
        VStack(spacing: Layout.spacing) {
            Text("スクショのトレイ", bundle: .module)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity, minHeight: Layout.headerHeight, maxHeight: Layout.headerHeight, alignment: .leading)
            if let problem = store.problem {
                message(for: problem)
            }
        }
        .padding(Layout.padding)
        .background(
            HUDShelfMaterial()
                .clipShape(RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous))
        )
        .overlay(RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous).strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.28), radius: 7, y: 3)
    }

    // MARK: カード

    /// 1枚。クリックでコピー、ドラッグで添付、右クリックでほかの操作。
    /// ポインタを乗せた1枚は、少し大きくして縁に差し色を付け、左上に ✕、下に「クリックでコピー」を出す
    private func card(_ item: ScreenshotItem, hovered: Bool) -> some View {
        Button {
            onCopy(item)
        } label: {
            thumbnail(item)
                .overlay {
                    if hovered {
                        RoundedRectangle(cornerRadius: Self.cardRadius, style: .continuous)
                            .strokeBorder(Color.accentColor, lineWidth: 2)
                    }
                }
                .overlay(alignment: .bottom) {
                    if hovered {
                        Label {
                            Text("クリックでコピー", bundle: .module)
                        } icon: {
                            Image(systemName: "doc.on.doc")
                        }
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(.black.opacity(0.62), in: Capsule())
                        .padding(.bottom, 7)
                        .transition(.opacity)
                        .accessibilityHidden(true)
                    }
                }
                .contentShape(RoundedRectangle(cornerRadius: Self.cardRadius, style: .continuous))
        }
        .buttonStyle(.plain)
        .onDrag {
            NSItemProvider(contentsOf: item.url) ?? NSItemProvider()
        }
        .contextMenu {
            Button {
                onCopy(item)
            } label: {
                Text("コピー", bundle: .module)
            }
            Button {
                onReveal(item)
            } label: {
                Text("Finder で表示", bundle: .module)
            }
            Button {
                onRemove(item)
            } label: {
                Text("トレイから外す", bundle: .module)
            }
            Divider()
            Button(role: .destructive) {
                onTrash(item)
            } label: {
                Text("ゴミ箱に入れる", bundle: .module)
            }
        }
        .help(item.url.lastPathComponent)
        .accessibilityLabel(Text(HUDScreenshotTrayView.label(of: item, now: store.now)))
        .accessibilityHint(Text("クリックでコピー、ドラッグで添付", bundle: .module))
        .accessibilityAction(named: Text("トレイから外す", bundle: .module)) { onRemove(item) }
        .overlay(alignment: .topLeading) {
            if hovered {
                Button {
                    onRemove(item)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 20, height: 20)
                        .background(Color(white: 0.24), in: Circle())
                        .overlay(Circle().strokeBorder(.white.opacity(0.3), lineWidth: 0.5))
                        .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .offset(x: -7, y: -7)
                .help(Text("トレイから外す（ファイルは消しません）", bundle: .module))
                .transition(.opacity)
                .accessibilityHidden(true)
            }
        }
        .background(HUDShelfFrameReader(key: item.id))
        .scaleEffect(hovered ? 1.04 : 1)
        .animation(.snappy(duration: 0.18), value: hovered)
    }

    /// 画像を枠いっぱいに見せる。縦横の比が違う画像は、余りを同じ画像をぼかしたもので埋める（空いた帯を作らない）
    private func thumbnail(_ item: ScreenshotItem) -> some View {
        Color.black.opacity(0.35)
            .frame(width: Layout.thumbnailSize.width, height: Layout.thumbnailSize.height)
            .overlay {
                if let image = store.thumbnails[item.url] {
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: Layout.thumbnailSize.width, height: Layout.thumbnailSize.height)
                        .blur(radius: 12, opaque: true)
                        .opacity(0.55)
                        .clipped()
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(width: Layout.thumbnailSize.width, height: Layout.thumbnailSize.height)
                } else {
                    ProgressView()
                        .controlSize(.small)
                }
            }
            .overlay {
                if item.isVideo {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 22))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, .black.opacity(0.55))
                        .accessibilityHidden(true)
                }
            }
        .clipShape(RoundedRectangle(cornerRadius: Self.cardRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Self.cardRadius, style: .continuous).strokeBorder(.white.opacity(0.22), lineWidth: 0.5))
    }

    private func message(for problem: ScreenshotListing) -> some View {
        let isPermission: Bool = if case .notPermitted = problem { true } else { false }
        return VStack(alignment: .leading, spacing: 6) {
            Text(isPermission
                ? String(localized: "保存先のフォルダを読む許可がありません", bundle: .module)
                : String(localized: "スクリーンショットの保存先が見つかりません", bundle: .module))
                .font(.system(size: 12, weight: .semibold))
                .fixedSize(horizontal: false, vertical: true)
            Text(isPermission
                ? String(localized: "システム設定 › プライバシーとセキュリティ › ファイルとフォルダ で、Nonet に保存先へのアクセスを許可してください", bundle: .module)
                : String(localized: "⇧⌘5 の「オプション」で保存先を選び直してください", bundle: .module))
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            HStack(spacing: 8) {
                if isPermission {
                    Button(action: onOpenPrivacySettings) {
                        Text("システム設定を開く", bundle: .module)
                    }
                }
                Button(action: onTurnOff) {
                    Text("オフにする", bundle: .module)
                }
            }
            .controlSize(.small)
        }
        .frame(maxWidth: .infinity, minHeight: Layout.messageHeight, maxHeight: Layout.messageHeight, alignment: .topLeading)
    }
}

/// 広げたときの、画像と「すべて消す」の枠（トレイの左上が原点）
struct HUDShelfFrames: PreferenceKey {
    static let defaultValue: [AnyHashable: CGRect] = [:]
    static func reduce(value: inout [AnyHashable: CGRect], nextValue: () -> [AnyHashable: CGRect]) {
        value.merge(nextValue()) { $1 }
    }
}

/// 自分の枠を HUDShelfFrames に書く（大きくする前の枠。乗せた・外したで枠が揺れないように）
struct HUDShelfFrameReader: View {
    let key: AnyHashable

    var body: some View {
        GeometryReader { proxy in
            Color.clear.preference(key: HUDShelfFrames.self, value: [key: proxy.frame(in: .named(HUDScreenshotShelfView.space))])
        }
    }
}

/// 暗い地の札の形のボタン（「すべて消す」）。乗せると少し明るく、押すと沈む
struct HUDShelfChipButtonStyle: ButtonStyle {
    var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.white.opacity(configuration.isPressed ? 0.65 : 0.92))
            .background(Capsule().fill(isHovered ? Color(white: 0.2).opacity(0.94) : HUDScreenshotShelfView.chipFill))
            .overlay(Capsule().strokeBorder(.white.opacity(isHovered ? 0.24 : 0.14), lineWidth: 0.5))
            .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
            .contentShape(Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.15), value: isHovered)
    }
}

/// トレイの面。Nonet が前面でなくても（パネルがキーにならなくても）、くすまずに透ける面にする
struct HUDShelfMaterial: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}
