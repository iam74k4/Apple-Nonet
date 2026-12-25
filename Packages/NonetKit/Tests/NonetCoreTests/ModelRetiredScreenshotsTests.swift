// 担当: core-model。外したスクリーンショットのトレイ（「最近のスクショ」のマスと、設定の「撮ったスクショを右下に残す」）を
// 書いた、開発中の版の設定ファイルを、今の版で読む
import Foundation
@testable import NonetCore
import Testing

@Suite("モデルの Codable: 外したスクリーンショットのトレイ")
struct ModelRetiredScreenshotsTests {
    /// 開発中の版が書いた設定ファイル。グローバルのページに「最近のスクショ」のマスが2つ
    /// （既定の値は書かなかったので type だけのものと、並べる数と収録を決めたもの）
    static let fileWithTrayButtons = #"""
    {"version": 1,
     "settings": {"isEnabled": true, "haptics": "light"},
     "profiles": [{"kind": {"type": "global"}, "pages": [{"cells": [
       {"title": "前", "icon": {"type": "symbol", "symbol": "star"}, "action": {"type": "openURL", "url": "https://a.example"}},
       {"title": "最近のスクショ", "icon": {"type": "symbol", "symbol": "photo.on.rectangle"}, "action": {"type": "screenshots"}},
       {"title": "スクショ 8", "icon": {"type": "symbol", "symbol": "photo.on.rectangle"},
        "action": {"type": "screenshots", "count": 8, "includesVideos": false}},
       {"title": "後", "icon": {"type": "symbol", "symbol": "star"}, "action": {"type": "openURL", "url": "https://b.example"}},
       null, null, null, null, null]}]}]}
    """#

    /// 「最近のスクショ」のマスは、読んでも落ちず、そのマスだけが空きマスになり、ほかのマスと設定は残る。
    /// 外したと分かっている種類なので、失う中身があるとはみなさない（configuration.lossy-… を作らず、知らせも出さない）。
    /// 保存し直すと空きマスとして書く
    @Test func aRecentScreenshotsButtonLoadsAsAnEmptyCell() throws {
        #expect(ActionKind(rawValue: "screenshots") == nil)
        try ModelFixtures.withTemporaryDirectory { directory throws in
            let store = ConfigurationStore(directory: directory)
            try Data(Self.fileWithTrayButtons.utf8).write(to: store.fileURL)

            let loaded = try #require(try store.load())
            #expect(loaded.settings == GlobalSettings(haptics: .light))
            #expect(loaded.profiles.count == 1)
            let page = try #require(loaded.globalProfile.pages.first)
            #expect(page.cells.map { $0?.title } == ["前", nil, nil, "後", nil, nil, nil, nil, nil])
            #expect(try ModelFixtures.fileNames(in: directory).allSatisfy { !$0.hasPrefix("configuration.lossy") })
            #expect(store.takeLastPreservedOriginal() == nil)

            try store.save(loaded)
            #expect(try !String(contentsOf: store.fileURL, encoding: .utf8).contains("screenshots"))
            #expect(try store.load() == loaded)
        }
    }

    /// 設定の screenshotShelf は読み飛ばし、もう書かない。値が壊れていても、ほかの項目は読める
    @Test func theShelfSettingIsRetired() throws {
        let settings = try ModelFixtures.decode(GlobalSettings.self, #"{"screenshotShelf": true, "haptics": "off"}"#)
        #expect(settings == GlobalSettings(haptics: .off))
        #expect(GlobalSettings.retiredKeys.contains("screenshotShelf"))
        let keys = try ModelFixtures.jsonObject(settings).allKeys.compactMap { $0 as? String }
        #expect(!keys.contains("screenshotShelf"))
        let odd = try ModelFixtures.decode(GlobalSettings.self, #"{"screenshotShelf": "yes", "hudScale": "large"}"#)
        #expect(odd == GlobalSettings(hudScale: .large))
    }

    /// screenshotShelf だけが違う設定ファイルは、保存して失われる中身があるとはみなさない
    /// （configuration.lossy-… を作らず、知らせも出さない）。保存し直すと、その項目は残らない
    @Test func aFileWithTheShelfSettingIsNotCopiedAsLossy() throws {
        try ModelFixtures.withTemporaryDirectory { directory throws in
            let store = ConfigurationStore(directory: directory)
            let current = ModelFixtures.configuration(settings: GlobalSettings(haptics: .light)).validated()
            try store.save(current)
            // 開発中の版の Nonet が同じ設定に、右下のトレイをオンにして書いた
            let data = try Data(contentsOf: store.fileURL)
            var object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
            var settings = try #require(object["settings"] as? [String: Any])
            settings["screenshotShelf"] = true
            object["settings"] = settings
            try JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys]).write(to: store.fileURL)
            #expect(try String(contentsOf: store.fileURL, encoding: .utf8).contains("screenshotShelf"))

            #expect(try store.load() == current)
            #expect(try ModelFixtures.fileNames(in: directory).allSatisfy { !$0.hasPrefix("configuration.lossy") })
            #expect(store.takeLastPreservedOriginal() == nil)

            try store.save(current)
            #expect(try !String(contentsOf: store.fileURL, encoding: .utf8).contains("screenshotShelf"))
        }
    }
}
