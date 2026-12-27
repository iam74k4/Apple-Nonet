// 担当: ui-shell。右下のスクショのトレイ（HUDScreenshotShelfController）: 新しく撮ったものだけを積む・残す・外す・置き場所
import AppKit
import NonetCore
@testable import NonetUI
import Testing

@MainActor
@Suite struct ShellScreenshotShelfTests {
    private let screen = HUDScreenGeometry(
        frame: CGRect(x: 0, y: 0, width: 1440, height: 900),
        visibleFrame: CGRect(x: 0, y: 70, width: 1440, height: 805)
    )
    private let folder = URL(filePath: "/tmp/shots", directoryHint: .isDirectory)
    private let start = Date(timeIntervalSince1970: 50_000)

    private func shot(_ name: String, at offset: TimeInterval) -> ScreenshotItem {
        ScreenshotItem(url: folder.appending(path: name), date: start.addingTimeInterval(offset))
    }

    final class Box {
        var listing: ScreenshotListing = .found([], folder: URL(filePath: "/tmp/shots", directoryHint: .isDirectory))
        var written: [ScreenshotItem] = []
        var copied: [ScreenshotItem] = []
        var trashed: [URL] = []
        var removedFiles: Set<URL> = []
        var turnedOff = 0
    }

    private func shelf(existing: [ScreenshotItem] = []) -> (HUDScreenshotShelfController, Box) {
        let box = Box()
        box.listing = .found(existing, folder: folder)
        let shelf = HUDScreenshotShelfController()
        let screen = self.screen
        let folder = self.folder
        let start = self.start
        shelf.screens = { [screen] }
        shelf.mouseLocation = { CGPoint(x: 700, y: 400) }
        shelf.now = { start }
        shelf.location = { folder }
        nonisolated(unsafe) let unsafeBox = box
        shelf.list = { _ in unsafeBox.listing }
        shelf.watchesFolder = false
        shelf.loadsThumbnails = false
        shelf.fileExists = { !box.removedFiles.contains($0) }
        shelf.writeToPasteboard = { box.written.append($0); return true }
        shelf.revealInFinder = { _ in }
        shelf.openURL = { _ in }
        shelf.moveToTrash = { box.trashed.append($0) }
        shelf.onCopied = { box.copied.append($0) }
        shelf.onTurnOff = { box.turnedOff += 1 }
        shelf.expandDelay = 0
        shelf.collapseDelay = 0
        shelf.isMouseDown = { false }
        shelf.isVoiceOverOn = { false }
        return (shelf, box)
    }

    private func found(_ items: [ScreenshotItem]) -> ScreenshotListing {
        .found(items, folder: folder)
    }

    /// オンにしただけでは出さない（前からあるスクリーンショットは積まない）。撮ったら右下に出す
    @Test func showsOnlyWhatIsTakenAfterTurningOn() async {
        let old = shot("Screenshot old.png", at: -900)
        let (shelf, _) = shelf(existing: [old])
        shelf.setEnabled(true)
        await shelf.waitUntilStarted()
        #expect(!shelf.isVisible)
        #expect(shelf.items.isEmpty)

        let new = shot("Screenshot new.png", at: 4)
        shelf.receive(found([new, old]))
        #expect(shelf.items == [new])
        #expect(shelf.isVisible)
        shelf.setEnabled(false)
    }

    /// 新しいものを上に積み、上限を超えたら古いものからトレイを外れる
    @Test func stacksNewestFirstUpToTheLimit() async {
        let (shelf, _) = shelf()
        shelf.setEnabled(true)
        await shelf.waitUntilStarted()
        var all: [ScreenshotItem] = []
        for index in 0..<7 {
            all.insert(shot("Screenshot \(index).png", at: Double(index + 1)), at: 0)
            shelf.receive(found(all))
        }
        #expect(shelf.items.count == HUDScreenshotShelfLayout.maxItems)
        #expect(shelf.items.first?.url.lastPathComponent == "Screenshot 6.png")
        #expect(shelf.items.last?.url.lastPathComponent == "Screenshot 2.png")
        shelf.setEnabled(false)
    }

    /// コピーしても消えない（トレイに残す）。✕ で外すと、空になったら隠す
    @Test func copyingKeepsItAndRemovingHidesWhenEmpty() async {
        let (shelf, box) = shelf()
        shelf.setEnabled(true)
        await shelf.waitUntilStarted()
        let first = shot("Screenshot 1.png", at: 1)
        let second = shot("Screenshot 2.png", at: 2)
        shelf.receive(found([second, first]))

        shelf.copy(first)
        #expect(box.written == [first])
        #expect(box.copied == [first])
        #expect(shelf.items == [second, first])
        #expect(shelf.isVisible)

        shelf.remove(second)
        #expect(shelf.items == [first])
        #expect(shelf.isVisible)
        shelf.remove(first)
        #expect(shelf.items.isEmpty)
        #expect(!shelf.isVisible)
        // ファイルには触れない
        #expect(box.trashed.isEmpty)
        shelf.setEnabled(false)
    }

    @Test func clearAllEmptiesAndHides() async {
        let (shelf, box) = shelf()
        shelf.setEnabled(true)
        await shelf.waitUntilStarted()
        shelf.receive(found([shot("Screenshot 2.png", at: 2), shot("Screenshot 1.png", at: 1)]))
        shelf.clearAll()
        #expect(shelf.items.isEmpty)
        #expect(!shelf.isVisible)
        #expect(box.trashed.isEmpty)
        // 空にした後も見張りは続く
        shelf.receive(found([shot("Screenshot 3.png", at: 3), shot("Screenshot 2.png", at: 2), shot("Screenshot 1.png", at: 1)]))
        #expect(shelf.items.map(\.url.lastPathComponent) == ["Screenshot 3.png"])
        shelf.setEnabled(false)
    }

    /// ゴミ箱に入れたら外す。ほかで消した・動かしたファイルも、次に保存先が変わったときに外す
    @Test func trashedOrMovedFilesLeaveTheShelf() async {
        let (shelf, box) = shelf()
        shelf.setEnabled(true)
        await shelf.waitUntilStarted()
        let first = shot("Screenshot 1.png", at: 1)
        let second = shot("Screenshot 2.png", at: 2)
        shelf.receive(found([second, first]))

        await shelf.trash(second)
        #expect(box.trashed == [second.url])
        #expect(shelf.items == [first])

        box.removedFiles.insert(first.url)
        shelf.receive(found([]))
        #expect(shelf.items.isEmpty)
        #expect(!shelf.isVisible)
        shelf.setEnabled(false)
    }

    /// オフにしたら空にして隠し、もう積まない
    @Test func turningOffClearsAndStops() async {
        let (shelf, _) = shelf()
        shelf.setEnabled(true)
        await shelf.waitUntilStarted()
        shelf.receive(found([shot("Screenshot 1.png", at: 1)]))
        shelf.setEnabled(false)
        #expect(shelf.items.isEmpty)
        #expect(!shelf.isVisible)
        shelf.receive(found([shot("Screenshot 2.png", at: 2), shot("Screenshot 1.png", at: 1)]))
        #expect(shelf.items.isEmpty)
    }

    /// ふだんは1枚分の束。ポインタを乗せると上へ広げて全部並べ、離すと束に戻る（下の端は動かさない）
    @Test func pileExpandsWhileThePointerIsOverIt() async {
        let (shelf, _) = shelf()
        shelf.setEnabled(true)
        await shelf.waitUntilStarted()
        let first = shot("Screenshot 1.png", at: 1)
        let second = shot("Screenshot 2.png", at: 2)
        let third = shot("Screenshot 3.png", at: 3)
        shelf.receive(found([third, second, first]))
        #expect(!shelf.isExpanded)
        let pile = try? #require(shelf.panelFrame)
        #expect(pile?.size == HUDScreenshotShelfLayout.pileSize(count: 3))

        shelf.pointerInside(true)
        #expect(shelf.isExpanded)
        let list = try? #require(shelf.panelFrame)
        #expect(list?.size == HUDScreenshotShelfLayout.listSize(visible: 3, message: false))
        #expect((list?.height ?? 0) > (pile?.height ?? 0))
        #expect(list?.minY == pile?.minY)
        #expect(list?.maxX == pile?.maxX)

        shelf.pointerInside(false)
        #expect(!shelf.isExpanded)
        #expect(shelf.panelFrame == pile)
        shelf.setEnabled(false)
    }

    /// ドラッグしている間（ボタンを押している間）は、ポインタが出ても束に戻さない
    @Test func staysExpandedWhileDragging() async throws {
        let (shelf, _) = shelf()
        shelf.setEnabled(true)
        await shelf.waitUntilStarted()
        shelf.receive(found([shot("Screenshot 1.png", at: 1)]))
        shelf.pointerInside(true)
        var pressed = true
        var checks = 0
        shelf.isMouseDown = {
            checks += 1
            return pressed
        }
        shelf.collapseDelay = 0.05
        shelf.pointerInside(false)
        // 押したまま、束に戻してよいかを 2 回確かめ終えるまで待つ
        try await waitUntil { checks >= 2 || !shelf.isExpanded }
        #expect(shelf.isExpanded)
        pressed = false
        try await waitUntil { !shelf.isExpanded }
        shelf.setEnabled(false)
    }

    /// 空になったら、次に出すときは束から
    @Test func emptyingResetsToThePile() async {
        let (shelf, _) = shelf()
        shelf.setEnabled(true)
        await shelf.waitUntilStarted()
        let first = shot("Screenshot 1.png", at: 1)
        shelf.receive(found([first]))
        shelf.pointerInside(true)
        #expect(shelf.isExpanded)
        shelf.clearAll()
        #expect(!shelf.isVisible)
        shelf.receive(found([shot("Screenshot 2.png", at: 2), first]))
        #expect(shelf.isVisible)
        #expect(!shelf.isExpanded)
        shelf.setEnabled(false)
    }

    /// VoiceOver を使っているときは、束の後ろのものにも届くように、いつも広げておく
    @Test func voiceOverKeepsItExpanded() async {
        let (shelf, _) = shelf()
        shelf.isVoiceOverOn = { true }
        shelf.setEnabled(true)
        await shelf.waitUntilStarted()
        shelf.receive(found([shot("Screenshot 2.png", at: 2), shot("Screenshot 1.png", at: 1)]))
        #expect(shelf.isExpanded)
        #expect(shelf.panelFrame?.size == HUDScreenshotShelfLayout.listSize(visible: 2, message: false))
        shelf.setEnabled(false)
    }

    /// 保存先を読めないときは、知らせを出す（「オフにする」で設定を戻す）
    @Test func aFolderItCannotReadShowsANotice() async {
        let (shelf, box) = shelf()
        box.listing = .notPermitted(folder: folder)
        shelf.setEnabled(true)
        await shelf.waitUntilStarted()
        #expect(shelf.problem == .notPermitted(folder: folder))
        #expect(shelf.isVisible)

        // 許可されたら、次に確かめたときに知らせを消す
        box.listing = found([])
        shelf.refresh()
        await shelf.waitUntilStarted()
        #expect(shelf.problem == nil)
        #expect(!shelf.isVisible)
        shelf.setEnabled(false)
    }

    // MARK: 本物のフォルダ

    /// 本物のフォルダを見張る: オンにした後に置いたスクリーンショットだけを積み、ゴミ箱に入れる代わりに消したら外す
    @Test func watchesARealFolder() async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: "ShelfWatch-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        try png.write(to: dir.appending(path: "Screenshot before.png"))

        let shelf = HUDScreenshotShelfController()
        let screen = self.screen
        shelf.screens = { [screen] }
        shelf.mouseLocation = { CGPoint(x: 700, y: 400) }
        shelf.location = { dir }
        shelf.loadsThumbnails = false
        shelf.setEnabled(true)
        await shelf.waitUntilStarted()
        #expect(shelf.items.isEmpty)

        let new = dir.appending(path: "Screenshot after.png")
        try png.write(to: new)
        try await waitUntil { shelf.items.count == 1 }
        #expect(shelf.items.first?.url.lastPathComponent == "Screenshot after.png")
        // スクリーンショットでないファイルは積まない
        try png.write(to: dir.appending(path: "notes.png"))
        try FileManager.default.removeItem(at: new)
        try await waitUntil { shelf.items.isEmpty }
        #expect(!shelf.isVisible)
        shelf.setEnabled(false)
    }

    /// テストを並べて流すとメインスレッドが混むので、長めに待つ
    private func waitUntil(_ condition: @MainActor () -> Bool, timeout: TimeInterval = 30) async throws {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition() {
            guard Date() < deadline else {
                Issue.record("待っても変わらなかった")
                return
            }
            try await Task.sleep(for: .milliseconds(50))
        }
    }

    // MARK: 寸法と置き場所

    /// 使える範囲の右下の角に置く（見える面と角の間が margin。パネルの外側の透明な余白は角に寄せる）
    @Test func sitsInTheBottomRightCorner() {
        typealias Layout = HUDScreenshotShelfLayout
        let size = Layout.listSize(visible: 2, message: false)
        let frame = Layout.frame(size: size, in: screen)
        #expect(frame.maxX - Layout.outer == screen.visibleFrame.maxX - Layout.margin)
        #expect(frame.minY + Layout.outer == screen.visibleFrame.minY + Layout.margin)
        #expect(frame.size == size)
    }

    /// 束は1枚分の大きさ。後ろにのぞく枚数（2枚まで）の分だけ高い
    @Test func pileIsOneCardTall() {
        typealias Layout = HUDScreenshotShelfLayout
        let one = Layout.pileSize(count: 1)
        #expect(one.height == Layout.outer * 2 + Layout.padding * 2 + Layout.thumbnailSize.height)
        #expect(Layout.pileSize(count: 3).height == one.height + Layout.peek * 2)
        #expect(Layout.pileSize(count: 5) == Layout.pileSize(count: 3))
        #expect(Layout.pileSize(count: 5).width == Layout.listSize(visible: 5, message: false).width)
    }

    /// 小さな画面では、収まる枚数だけ見せる
    @Test func showsFewerOnASmallScreen() {
        #expect(HUDScreenshotShelfLayout.visibleCount(5, screenHeight: 1200) == 5)
        #expect(HUDScreenshotShelfLayout.visibleCount(3, screenHeight: 1200) == 3)
        let small = HUDScreenshotShelfLayout.visibleCount(5, screenHeight: 420)
        #expect(small < 5 && small >= 1)
        let layout = HUDScreenshotShelfLayout.self
        let height = layout.listSize(visible: small, message: false).height - layout.outer * 2
        #expect(height <= 420 - layout.margin * 2)
    }

    /// オンにすると macOS のサムネイルを切り、オフにすると戻す
    @Test func turnsTheSystemThumbnailOffWhileOn() async {
        let (shelf, _) = shelf()
        let id = UUID().uuidString
        let names = ["nonet-test-screencapture-\(id)", "nonet-test-own-\(id)"]
        let system = UserDefaults(suiteName: names[0])!
        let own = UserDefaults(suiteName: names[1])!
        defer {
            system.removePersistentDomain(forName: names[0])
            own.removePersistentDomain(forName: names[1])
        }
        let thumbnail = ScreenshotThumbnailSetting(system: system, own: own)
        shelf.systemThumbnail = thumbnail
        shelf.setEnabled(true)
        await shelf.waitUntilStarted()
        #expect(!thumbnail.isShown)
        shelf.setEnabled(false)
        #expect(thumbnail.isShown && !thumbnail.isHidden)
        #expect(system.object(forKey: ScreenshotThumbnailSetting.key) == nil)
    }

    @Test func announcesWhatWasPlaced() {
        #expect(!HUDScreenshotShelfController.announcement(arrived: 1).isEmpty)
        #expect(HUDScreenshotShelfController.announcement(arrived: 3).contains("3"))
    }
}
