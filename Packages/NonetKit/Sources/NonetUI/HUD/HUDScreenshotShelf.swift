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

/// トレイの寸法と置き場所。NSScreen に触れない純粋な計算
enum HUDScreenshotShelfLayout {
    static let thumbnailSize = CGSize(width: 184, height: 115)
    static let spacing: CGFloat = 8
    static let padding: CGFloat = 10
    /// 見出しの行（枚数・たたむ・すべて消す）
    static let headerHeight: CGFloat = 24
    /// 読めないときの知らせの高さ
    static let messageHeight: CGFloat = 112
    /// 画面の使える範囲の右下の角からの間（macOS のサムネイルと同じくらい）
    static let margin: CGFloat = 16
    /// 積む数の上限（古いものからトレイを外れる。ファイルはそのまま）
    static let maxItems = 5
    /// サムネイルの長い辺の画素数（Retina で 184pt を描ける大きさ）
    static let thumbnailPixels = 420

    /// 画面の高さに収まる枚数（小さな画面では、上限より少なく見せる）
    static func visibleCount(_ count: Int, screenHeight: CGFloat) -> Int {
        let room = screenHeight - margin * 2 - padding * 2 - headerHeight
        let fits = Int(((room + spacing) / (thumbnailSize.height + spacing)).rounded(.down))
        return min(count, maxItems, max(fits, 1))
    }

    /// visible 枚を並べる（collapsed なら見出しだけ、message なら知らせ）ときの大きさ
    static func panelSize(visible: Int, collapsed: Bool, message: Bool) -> CGSize {
        let width = padding * 2 + thumbnailSize.width
        var height = padding * 2 + headerHeight
        if !collapsed {
            if message {
                height += spacing + messageHeight
            } else if visible > 0 {
                height += CGFloat(visible) * (thumbnailSize.height + spacing)
            }
        }
        return CGSize(width: width, height: height)
    }

    /// 使える範囲（メニューバーと Dock を除く）の右下の角に置く。大きさが変わっても下の端は動かさず、上へ伸び縮みする
    static func frame(size: CGSize, in screen: HUDScreenGeometry) -> CGRect {
        let visible = screen.visibleFrame
        let rect = CGRect(
            x: visible.maxX - margin - size.width,
            y: visible.minY + margin,
            width: size.width,
            height: min(size.height, visible.height - margin * 2)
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
    /// 見出しだけにたたんでいる
    var isCollapsed = false
    /// 並べる枚数（画面の高さに収まる数）
    var visibleCount = HUDScreenshotShelfLayout.maxItems
    /// 保存先を読めない（notPermitted・missingFolder）。読めているときは nil
    var problem: ScreenshotListing?
    /// 表示の基準の時刻（「3分前」）
    var now = Date()
}

/// 前面のアプリを替えず、キーにもならないパネル。すべての操作スペースとフルスクリーンのアプリの上に出したままにする
final class HUDScreenshotShelfPanel: NSPanel {
    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 204, height: 160),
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
        hasShadow = true
        animationBehavior = .utilityWindow
        title = String(localized: "スクリーンショットのトレイ", bundle: .module)
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Nonet が前面でなくても、1回目のクリックでボタンを押せる・ドラッグを始められるホスティングビュー
final class HUDFirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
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

    static let refreshInterval: TimeInterval = 15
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
    /// コピーした（トーストで知らせる）
    var onCopied: ((ScreenshotItem) -> Void)?
    var onTrashFailed: ((ScreenshotItem) -> Void)?
    /// 読めないときの「オフにする」（設定を書き換える）
    var onTurnOff: (() -> Void)?

    var items: [ScreenshotItem] { store.items }
    var isVisible: Bool { panel?.isVisible == true }
    var isCollapsed: Bool { store.isCollapsed }
    var problem: ScreenshotListing? { store.problem }
    /// 出している枠（テスト用）
    var panelFrame: CGRect? { panel?.frame }

    /// 設定のオン・オフ。オンにしたら保存先を見張り始め、オフにしたらトレイを空にして隠す
    func setEnabled(_ enabled: Bool) {
        guard enabled != isEnabled else { return }
        isEnabled = enabled
        if enabled {
            startWatching()
            startRefreshing()
        } else {
            stopWatching()
            refreshTimer?.invalidate()
            refreshTimer = nil
            if let screenObserver {
                NotificationCenter.default.removeObserver(screenObserver)
                self.screenObserver = nil
            }
            clearAll()
            store.problem = nil
            store.isCollapsed = false
            layOut()
        }
    }

    /// 見張り始めの一覧を読み終えるまで待つ（テスト用）
    func waitUntilStarted() async {
        await startTask?.value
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
            // 撮ったものが見えるように、たたんでいたら開く
            store.isCollapsed = false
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

    /// 見出しだけにたたむ・開く
    func toggleCollapsed() {
        store.isCollapsed.toggle()
        layOut()
    }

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
            return
        }
        let panel = self.panel ?? makePanel()
        // 出すときに、ポインタのある画面を選ぶ（出している間は動かさない）
        if screen == nil || !panel.isVisible {
            screen = HUDPlacement.screen(containing: mouseLocation(), in: screens())
        }
        guard let screen else { return }
        store.visibleCount = Layout.visibleCount(store.items.count, screenHeight: screen.visibleFrame.height)
        // 知らせがあれば、知らせを先に出す（積んだものは、読めるようになったらまた見せる）
        let size = Layout.panelSize(visible: hasMessage ? 0 : store.visibleCount, collapsed: store.isCollapsed, message: hasMessage)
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
            onToggleCollapsed: { [weak self] in self?.toggleCollapsed() },
            onOpenPrivacySettings: { [weak self] in self?.openURL(HUDScreenshotTrayView.privacySettingsURL) },
            onTurnOff: { [weak self] in self?.onTurnOff?() }
        )
        let hosting = HUDFirstMouseHostingView(rootView: view)
        hosting.sizingOptions = []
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
    let onToggleCollapsed: () -> Void
    let onOpenPrivacySettings: () -> Void
    let onTurnOff: () -> Void

    typealias Layout = HUDScreenshotShelfLayout
    static let cornerRadius: CGFloat = 16

    var body: some View {
        VStack(spacing: Layout.spacing) {
            header
            if !store.isCollapsed {
                if let problem = store.problem {
                    message(for: problem)
                } else {
                    ForEach(store.items.prefix(store.visibleCount)) { item in
                        card(item)
                    }
                }
            }
        }
        .padding(Layout.padding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(
            HUDShelfMaterial()
                .clipShape(RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous))
        )
        .overlay(RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous).strokeBorder(Color.primary.opacity(0.1), lineWidth: 1))
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "photo.on.rectangle")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            if store.problem == nil {
                Text("スクショ \(store.items.count)", bundle: .module)
                    .font(.system(size: 12, weight: .semibold))
                    .monospacedDigit()
            } else {
                Text("スクショのトレイ", bundle: .module)
                    .font(.system(size: 12, weight: .semibold))
            }
            Spacer(minLength: 4)
            if store.problem == nil {
                Button(action: onClearAll) {
                    Text("すべて消す", bundle: .module)
                }
                .buttonStyle(.link)
                .font(.system(size: 11))
                .help(Text("トレイを空にします（ファイルは消しません）", bundle: .module))
            }
            Button(action: onToggleCollapsed) {
                Image(systemName: store.isCollapsed ? "chevron.up" : "chevron.down")
                    .font(.system(size: 11, weight: .semibold))
                    .frame(width: 18, height: 18)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help(store.isCollapsed ? Text("開く", bundle: .module) : Text("たたむ", bundle: .module))
            .accessibilityLabel(store.isCollapsed ? Text("開く", bundle: .module) : Text("たたむ", bundle: .module))
        }
        .frame(height: Layout.headerHeight)
    }

    private func card(_ item: ScreenshotItem) -> some View {
        ZStack(alignment: .topTrailing) {
            Button {
                onCopy(item)
            } label: {
                ZStack(alignment: .bottomLeading) {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color.primary.opacity(0.07))
                    if let image = store.thumbnails[item.url] {
                        Image(nsImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .padding(3)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ProgressView()
                            .controlSize(.small)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    if item.isVideo {
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 22))
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, .black.opacity(0.55))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .accessibilityHidden(true)
                    }
                    Text(HUDScreenshotTrayView.label(of: item, now: store.now))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.black.opacity(0.55), in: Capsule())
                        .padding(6)
                }
                .frame(width: Layout.thumbnailSize.width, height: Layout.thumbnailSize.height)
                .contentShape(Rectangle())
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

            Button {
                onRemove(item)
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 16))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .black.opacity(0.6))
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .padding(5)
            .help(Text("トレイから外す（ファイルは消しません）", bundle: .module))
            .accessibilityHidden(true)
        }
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
