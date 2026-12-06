// 担当: core-model。右下のトレイ（GlobalSettings.screenshotShelf）の設定の保存と、新しく撮ったものの見分け（ScreenshotArrivals）
import Foundation
@testable import NonetCore
import Testing

@Suite("モデル: 右下のスクリーンショットのトレイ")
struct ModelScreenshotShelfTests {
    private let folder = URL(filePath: "/tmp/shots", directoryHint: .isDirectory)
    private let start = Date(timeIntervalSince1970: 10_000)

    private func item(_ name: String, at offset: TimeInterval) -> ScreenshotItem {
        ScreenshotItem(url: folder.appending(path: name), date: start.addingTimeInterval(offset))
    }

    // MARK: 設定

    /// 保存先を読む許可が要るので、既定はオフ
    @Test func theShelfIsOffByDefault() {
        #expect(GlobalSettings().screenshotShelf == false)
    }

    /// オフ（既定）なら書かない。この設定より前の版と同じ書式のまま
    @Test func onlyOnIsWritten() throws {
        #expect(try ModelFixtures.jsonObject(GlobalSettings())["screenshotShelf"] == nil)
        #expect(try ModelFixtures.jsonObject(GlobalSettings(screenshotShelf: true))["screenshotShelf"] as? Bool == true)
        let settings = GlobalSettings(haptics: .off, screenshotShelf: true)
        #expect(try ModelFixtures.roundTrip(settings) == settings)
    }

    @Test func anOldFileOrAnOddValueReadsAsOff() throws {
        #expect(try ModelFixtures.decode(GlobalSettings.self, #"{"isEnabled": true}"#).screenshotShelf == false)
        let odd = try ModelFixtures.decode(GlobalSettings.self, #"{"screenshotShelf": "yes", "haptics": "off"}"#)
        #expect(odd.screenshotShelf == false)
        #expect(odd.haptics == .off)
    }

    // MARK: 新しく撮ったもの

    /// 見張り始めたときにあったものは置かない。増えたものだけを古い順に返し、2度は返さない
    @Test func onlyNewOnesArriveOnceOldestFirst() {
        let old = item("Screenshot old.png", at: -600)
        var arrivals = ScreenshotArrivals(existing: [old], since: start)
        #expect(arrivals.take(from: [old]).isEmpty)

        let first = item("Screenshot 1.png", at: 5)
        let second = item("Screenshot 2.png", at: 9)
        #expect(arrivals.take(from: [second, first, old]) == [first, second])
        #expect(arrivals.take(from: [second, first, old]).isEmpty)

        let third = item("Screenshot 3.png", at: 20)
        #expect(arrivals.take(from: [third, second, first, old]) == [third])
    }

    /// 見張り始めるより前に作られたもの（名前を変えた古いスクリーンショット、ほかから移したもの）は置かない
    @Test func filesMadeBeforeWatchingAreNotPlaced() {
        var arrivals = ScreenshotArrivals(existing: [], since: start)
        let renamed = item("Screenshot renamed.png", at: -3600)
        // 時刻の丸めのずれは許す
        let justBefore = item("Screenshot edge.png", at: -1)
        #expect(arrivals.take(from: [justBefore, renamed]) == [justBefore])
        // 一度見たものは、もう一度見ても置かない
        #expect(arrivals.take(from: [justBefore, renamed]).isEmpty)
    }

    /// 消してから同じ名前で撮り直しても、もう見た名前なので置かない（macOS は時刻入りの名前を付けるので、ふつうは重ならない）
    @Test func aKnownNameIsNotPlacedAgain() {
        let shot = item("Screenshot.png", at: 3)
        var arrivals = ScreenshotArrivals(existing: [], since: start)
        #expect(arrivals.take(from: [shot]) == [shot])
        #expect(arrivals.take(from: []).isEmpty)
        #expect(arrivals.take(from: [shot]).isEmpty)
    }

    // MARK: macOS のサムネイル

    /// 試しごとに空の環境設定を2つ（この Mac の設定・Nonet の設定の代わり）。終わったら discard で消す
    private struct ThumbnailDefaults {
        let names: [String]
        let system: UserDefaults
        let own: UserDefaults
        var setting: ScreenshotThumbnailSetting { ScreenshotThumbnailSetting(system: system, own: own) }

        init() {
            let id = UUID().uuidString
            names = ["nonet-test-screencapture-\(id)", "nonet-test-own-\(id)"]
            system = UserDefaults(suiteName: names[0])!
            own = UserDefaults(suiteName: names[1])!
        }

        func discard() {
            system.removePersistentDomain(forName: names[0])
            own.removePersistentDomain(forName: names[1])
        }
    }

    /// 鍵が無い（macOS の既定で出す）: 切って、戻すと鍵ごと消える
    @Test func hidesTheThumbnailAndPutsBackTheDefault() {
        let defaults = ThumbnailDefaults()
        defer { defaults.discard() }
        let setting = defaults.setting
        #expect(setting.isShown)
        setting.hide()
        #expect(!setting.isShown && setting.isHidden)
        #expect(defaults.system.object(forKey: ScreenshotThumbnailSetting.key) as? Bool == false)
        // もう一度切っても、切る前の値は「無い」のまま
        setting.hide()
        setting.restore()
        #expect(defaults.system.object(forKey: ScreenshotThumbnailSetting.key) == nil)
        #expect(defaults.own.string(forKey: ScreenshotThumbnailSetting.savedKey) == nil)
        #expect(setting.isShown && !setting.isHidden)
    }

    /// 前からオン・オフだったら、その値に戻す
    @Test(arguments: [true, false])
    func putsBackWhatWasThereBefore(_ before: Bool) {
        let defaults = ThumbnailDefaults()
        defer { defaults.discard() }
        defaults.system.set(before, forKey: ScreenshotThumbnailSetting.key)
        defaults.setting.hide()
        defaults.setting.restore()
        #expect(defaults.system.object(forKey: ScreenshotThumbnailSetting.key) as? Bool == before)
    }

    /// 切っている間に利用者が自分でオンにしたら、戻すときにそのままにする。切っていなければ戻すことも無い
    @Test func leavesAChoiceMadeInTheMeantime() {
        let defaults = ThumbnailDefaults()
        defer { defaults.discard() }
        let setting = defaults.setting
        defaults.system.set(false, forKey: ScreenshotThumbnailSetting.key)
        setting.restore()
        #expect(defaults.system.object(forKey: ScreenshotThumbnailSetting.key) as? Bool == false)
        setting.hide()
        defaults.system.set(true, forKey: ScreenshotThumbnailSetting.key)
        setting.restore()
        #expect(defaults.system.object(forKey: ScreenshotThumbnailSetting.key) as? Bool == true)
        #expect(!setting.isHidden)
    }
}
