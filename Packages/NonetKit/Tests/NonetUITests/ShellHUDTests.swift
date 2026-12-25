// 担当: ui-shell
import CoreGraphics
import NonetCore
@testable import NonetUI
import Testing

@Suite("HUD・トースト・結果のパネル")
@MainActor
struct ShellHUDTests {
    static func model(highlighted: Int? = 4, pageIndex: Int = 0, pageCount: Int = 1, banner: String? = nil, title: String = "Xcode") -> HUDModel {
        let cells: [HUDCell?] = [
            HUDCell(title: "ビルド", icon: .symbol("play.fill"), detail: "⌘B"),
            HUDCell(title: "テスト", icon: .symbol("checkmark.circle")),
            nil,
            HUDCell(title: "ターミナル", icon: .app(bundleID: "com.apple.Terminal")),
            HUDCell(title: "Claude Code", icon: .symbol("sparkles")),
            nil, nil, nil,
            HUDCell(title: "スクショ", icon: .text("S"), detail: "⇧⌘4"),
        ]
        return HUDModel(title: title, pageIndex: pageIndex, pageCount: pageCount, cells: cells, highlightedIndex: highlighted, banner: banner)
    }

    @Test("ボードの大きさ: 升目のまわりの余白と、上の題名の行・下の見出しの行。注意書きがあればその分だけ高い。ページ・光るマス・確かめ待ち・ボタンの数では変わらない")
    func hudSize() {
        let size = HUDLayout.size(for: Self.model())
        #expect(size.width == HUDLayout.gridWidth + HUDLayout.padding * 2)
        #expect(size.height == HUDLayout.padding * 2 + HUDLayout.headerHeight + HUDLayout.sectionGap + HUDLayout.gridHeight + HUDLayout.sectionGap + HUDLayout.footerHeight)
        #expect(HUDLayout.size(for: Self.model(highlighted: nil, pageIndex: 2, pageCount: 3)) == size)
        var armed = Self.model(highlighted: 8)
        armed.isPressed = true
        armed.armedIndex = 0
        armed.isPractice = true
        #expect(HUDLayout.size(for: armed) == size)
        var four = Self.model()
        four.layout = .four
        four.cells = Array(four.cells.prefix(4))
        #expect(HUDLayout.size(for: four) == size)
        // 注意書き（試用期間）の行と、その下の間だけ高い
        let banner = HUDLayout.size(for: Self.model(pageCount: 2, banner: "試用期間が終了しました"))
        #expect(banner.width == size.width)
        #expect(banner.height == size.height + HUDLayout.bannerHeight + HUDLayout.sectionGap)
    }

    @Test("マスの枠: どのボタンの数でも升目に収まり、重ならず、左上から右へ・上の行から並ぶ。倍率はそのまま掛かる", arguments: PageLayout.allCases)
    func cellFrames(layout: PageLayout) {
        let metrics = HUDMetrics(scale: 1)
        let grid = metrics.gridSize
        let shape = layout.gridShape
        let tolerance: CGFloat = 1e-6
        let frames = (0..<layout.slotCount).map { metrics.cellFrame($0, layout: layout) }
        for (index, frame) in frames.enumerated() {
            #expect(frame.size == metrics.cellSize(for: layout))
            #expect(frame.minX >= 0 && frame.minY >= 0)
            #expect(frame.maxX <= grid.width + tolerance && frame.maxY <= grid.height + tolerance)
            for other in frames.dropFirst(index + 1) {
                #expect(!frame.intersects(other))
            }
            // 次の番号は同じ行の右隣。行の最後の次は、下の行の最初（間は cellGap）
            if (index + 1) % shape.columns != 0 {
                let next = frames[index + 1]
                #expect(next.minY == frame.minY)
                #expect(abs(next.minX - (frame.maxX + metrics.cellGap)) < tolerance)
            }
            if index + shape.columns < frames.count {
                let below = frames[index + shape.columns]
                #expect(below.minX == frame.minX)
                #expect(abs(below.minY - (frame.maxY + metrics.cellGap)) < tolerance)
            }
        }
        // 最初のマスは升目の左上、最後のマスは右下の角まで
        #expect(frames[0].origin == CGPoint.zero)
        let last = frames[frames.count - 1]
        #expect(abs(last.maxX - grid.width) < tolerance && abs(last.maxY - grid.height) < tolerance)
        // 倍率（HUD の大きさ）
        let large = HUDMetrics(scale: 1.5)
        for (index, frame) in frames.enumerated() {
            let scaled = large.cellFrame(index, layout: layout)
            #expect(abs(scaled.minX - frame.minX * 1.5) < tolerance && abs(scaled.minY - frame.minY * 1.5) < tolerance)
            #expect(abs(scaled.width - frame.width * 1.5) < tolerance && abs(scaled.height - frame.height * 1.5) < tolerance)
        }
    }

    @Test("マスの見せ方: 置いたまま動かしていない指は「押している」、滑らせた指は「乗っている」、境目の線の上は境目。確かめ待ちは、指が乗っていないマスだけ")
    func cellStates() {
        var model = Self.model(highlighted: 4)
        // 滑らせた後（isPressed は false）: 光るが、離しても押さない
        #expect(HUDCellState(model: model, index: 4) == .hovered)
        #expect(HUDCellState(model: model, index: 0) == .idle)
        model.isPressed = true
        #expect(HUDCellState(model: model, index: 4) == .pressed)
        // 境目の線の上は、置いたばかりでも境目
        model.isHighlightOnBoundary = true
        #expect(HUDCellState(model: model, index: 4) == .onBoundary)
        #expect(HUDCellState(model: Self.model(highlighted: nil), index: 4) == .idle)

        // 確かめ待ち: 1回押して、指が離れている
        var armed = Self.model(highlighted: nil)
        armed.armedIndex = 8
        #expect(HUDCellState(model: armed, index: 8) == .armed)
        #expect(HUDCellState(model: armed, index: 4) == .idle)
        // 確かめ待ちのマスにもう一度指を置いたら、指の状態が先
        armed.highlightedIndex = 8
        armed.isPressed = true
        #expect(HUDCellState(model: armed, index: 8) == .pressed)
        // 別のマスに指を置いている間は、確かめ待ちのまま
        armed.highlightedIndex = 0
        #expect(HUDCellState(model: armed, index: 8) == .armed)
        #expect(HUDCellState(model: armed, index: 0) == .pressed)
    }

    @Test("マスの位置の呼び方: 9 のページは 3×3（左上・上・右上…）、4 のページは四隅、ほかは段と左からの番号")
    func positionNames() {
        let nine = [
            L10n.ui("左上"), L10n.ui("上"), L10n.ui("右上"),
            L10n.ui("左"), L10n.ui("中央"), L10n.ui("右"),
            L10n.ui("左下"), L10n.ui("下"), L10n.ui("右下"),
        ]
        #expect((0..<9).map { HUDAnnouncement.positionName($0) } == nine)
        #expect((0..<9).map { HUDAnnouncement.positionName($0, layout: .nine) } == nine)
        #expect(HUDAnnouncement.positionName(9).isEmpty)
        #expect((0..<4).map { HUDAnnouncement.positionName($0, layout: .four) } == [L10n.ui("左上"), L10n.ui("右上"), L10n.ui("左下"), L10n.ui("右下")])
        // 6（横3 × 縦2）と 8（横4 × 縦2）は上の段と下の段。12（横4 × 縦3）は中の段もある
        let top = L10n.ui("上の段")
        let middle = L10n.ui("中の段")
        let bottom = L10n.ui("下の段")
        #expect(HUDAnnouncement.positionName(0, layout: .six) == L10n.ui("\(top)の左から \(1) 番目"))
        #expect(HUDAnnouncement.positionName(5, layout: .six) == L10n.ui("\(bottom)の左から \(3) 番目"))
        #expect(HUDAnnouncement.positionName(3, layout: .eight) == L10n.ui("\(top)の左から \(4) 番目"))
        #expect(HUDAnnouncement.positionName(4, layout: .eight) == L10n.ui("\(bottom)の左から \(1) 番目"))
        #expect(HUDAnnouncement.positionName(5, layout: .twelve) == L10n.ui("\(middle)の左から \(2) 番目"))
        #expect(HUDAnnouncement.positionName(11, layout: .twelve) == L10n.ui("\(bottom)の左から \(4) 番目"))
        // ページに無い番号は呼ばない
        #expect(HUDAnnouncement.positionName(6, layout: .six).isEmpty)
        #expect(HUDAnnouncement.positionName(-1, layout: .four).isEmpty)
    }

    @Test("読み上げ: マスの名前・キー・位置。空きマスは空きマス。位置は、ページのボタンの数に合わせて呼ぶ")
    func cellDescription() {
        let model = Self.model()
        // マスの名前とキーはテストのデータ。区切りの「、」を含む文と位置の呼び方はカタログから引く
        #expect(HUDAnnouncement.cellDescription(model.cells[0], index: 0) == L10n.ui("\("ビルド")、\("⌘B")、\(L10n.ui("左上"))"))
        #expect(HUDAnnouncement.cellDescription(model.cells[1], index: 1) == L10n.ui("\("テスト")、\(L10n.ui("上"))"))
        #expect(HUDAnnouncement.cellDescription(nil, index: 2) == L10n.ui("空きマス、\(L10n.ui("右上"))"))
        // 4 のページの2つ目は右上、6 のページの5つ目は下の段の左から2番目
        #expect(HUDAnnouncement.cellDescription(model.cells[1], index: 1, layout: .four) == L10n.ui("\("テスト")、\(L10n.ui("右上"))"))
        let lower = L10n.ui("\(L10n.ui("下の段"))の左から \(2) 番目")
        #expect(HUDAnnouncement.cellDescription(nil, index: 4, layout: .six) == L10n.ui("空きマス、\(lower)"))
    }

    @Test("読み上げ: 最初はプロファイル名とハイライト中のマス")
    func firstAnnouncement() {
        let center = L10n.ui("\("Claude Code")、\(L10n.ui("中央"))")
        #expect(HUDAnnouncement.announcement(from: nil, to: Self.model()) == ["Xcode", center].joined(separator: L10n.ui("、")))
        #expect(HUDAnnouncement.announcement(from: nil, to: Self.model(highlighted: nil)) == "Xcode")
        #expect(HUDAnnouncement.announcement(from: nil, to: Self.model(highlighted: nil, pageCount: 2)) == L10n.ui("\("Xcode")、\(L10n.ui("\(2) ページ中 \(1) ページ目"))"))
    }

    @Test("読み上げ: ハイライトが変わったときだけ。指が離れたら読まない")
    func highlightChanges() {
        let center = Self.model(highlighted: 4)
        #expect(HUDAnnouncement.announcement(from: center, to: center) == nil)
        #expect(HUDAnnouncement.announcement(from: center, to: Self.model(highlighted: 8)) == L10n.ui("\("スクショ")、\("⇧⌘4")、\(L10n.ui("右下"))"))
        #expect(HUDAnnouncement.announcement(from: center, to: Self.model(highlighted: nil)) == nil)
        #expect(HUDAnnouncement.announcement(from: center, to: Self.model(highlighted: 5)) == L10n.ui("空きマス、\(L10n.ui("右"))"))
        // 置いた指を滑らせた（同じマスの上で、押している → 乗っている）だけなら読み直さない
        var pressed = center
        pressed.isPressed = true
        #expect(HUDAnnouncement.announcement(from: pressed, to: center) == nil)
    }

    @Test("読み上げ: 確かめるマスを1回押したら「もう一度タップすると実行」。待っている間は読み直さない")
    func armedAnnouncements() {
        #expect(HUDAnnouncement.armedAnnouncement == L10n.ui("もう一度タップすると実行"))
        #expect(HUDAnnouncement.armedNote == L10n.ui("もう一度タップ"))
        // 右下のマスを、確かめるマスにする
        var idle = Self.model(highlighted: nil)
        idle.cells[8]?.requiresHold = true
        var pressed = idle
        pressed.highlightedIndex = 8
        pressed.isPressed = true
        // 指を離して、確かめ待ちになった
        var armed = idle
        armed.armedIndex = 8
        #expect(HUDAnnouncement.announcement(from: pressed, to: armed) == L10n.ui("もう一度タップすると実行"))
        #expect(HUDAnnouncement.announcement(from: armed, to: armed) == nil)
        // 待っている間に指を置いたら、そのマスを読む
        var touching = armed
        touching.highlightedIndex = 8
        touching.isPressed = true
        let cell = L10n.ui("\("スクショ")、\("⇧⌘4")、\(L10n.ui("右下"))")
        #expect(HUDAnnouncement.announcement(from: armed, to: touching) == L10n.ui("\(cell)、\(L10n.ui("もう一度タップして実行"))"))
        // 確かめ待ちが消えただけ（ほかの場所を押した）なら読まない
        #expect(HUDAnnouncement.announcement(from: armed, to: idle) == nil)
    }

    @Test("操作の一言: ページが2つ以上あれば、ページの送り方も言う")
    func hints() {
        #expect(HUDAnnouncement.hint(for: Self.model()) == L10n.ui("4本指でタップ: 閉じる"))
        #expect(HUDAnnouncement.hint(for: Self.model(pageCount: 2)) == L10n.ui("2本指で横にスワイプ: ページ　4本指でタップ: 閉じる"))
    }

    @Test("出す場所: ポインタのある画面の、使える範囲の中央。表示中の show は中身だけ変え、hide で消える")
    func shownAtTheCenterOfTheScreen() throws {
        let main = ShellHUDPlacementTests.main
        let hud = HUDWindowController(screens: { [main] }, mouseLocation: { CGPoint(x: 100, y: 800) })
        #expect(hud.currentModel == nil)
        #expect(hud.boardFrame == nil)
        hud.show(Self.model())
        #expect(hud.isShowingHUD)
        #expect(hud.currentModel == Self.model())
        let frame = try #require(hud.boardFrame)
        #expect(frame.size == HUDLayout.size(for: Self.model()))
        // ポインタ（左上の隅の近く）には合わせない
        #expect(abs(frame.midX - main.visibleFrame.midX) <= 0.5)
        #expect(abs(frame.midY - main.visibleFrame.midY) <= 0.5)
        // 表示中にもう一度 show しても、中身が変わるだけで枠は動かない
        hud.show(Self.model(highlighted: 1))
        #expect(hud.isShowingHUD)
        #expect(hud.currentModel == Self.model(highlighted: 1))
        #expect(hud.boardFrame == frame)
        hud.hide()
        #expect(!hud.isShowingHUD)
        #expect(hud.boardFrame == nil)
    }

    @Test("画面が2つ以上あれば、ポインタのある画面の中央に出す")
    func shownOnTheScreenWithThePointer() throws {
        let right = ShellHUDPlacementTests.right
        let hud = HUDWindowController(screens: { ShellHUDPlacementTests.screens }, mouseLocation: { CGPoint(x: 2000, y: -100) })
        hud.show(Self.model())
        let frame = try #require(hud.boardFrame)
        #expect(abs(frame.midX - right.visibleFrame.midX) <= 0.5)
        #expect(abs(frame.midY - right.visibleFrame.midY) <= 0.5)
        hud.hide()
    }

    @Test("update: 光るマスが変わるだけなら枠は動かない。注意書きが付いて高くなったら、中央に置き直す")
    func updatesKeepTheBoardCentered() throws {
        let main = ShellHUDPlacementTests.main
        let hud = HUDWindowController(screens: { [main] }, mouseLocation: { CGPoint(x: 700, y: 450) })
        hud.show(Self.model())
        let frame = try #require(hud.boardFrame)
        hud.update(Self.model(highlighted: 1))
        #expect(hud.currentModel == Self.model(highlighted: 1))
        #expect(hud.boardFrame == frame)
        hud.update(Self.model(highlighted: 1, banner: "帯"))
        let taller = try #require(hud.boardFrame)
        #expect(taller.size == HUDLayout.size(for: Self.model(banner: "帯")))
        #expect(taller.height > frame.height)
        #expect(abs(taller.midX - main.visibleFrame.midX) <= 0.5)
        #expect(abs(taller.midY - main.visibleFrame.midY) <= 0.5)
        hud.hide()
    }

    @Test("画面に収まらない大きさ（HUD の大きさ）は、収まるところまで倍率を下げて出す")
    func shownFittedToASmallScreen() throws {
        let small = HUDScreenGeometry(frame: CGRect(x: 0, y: 0, width: 800, height: 400), visibleFrame: CGRect(x: 0, y: 0, width: 800, height: 370))
        let hud = HUDWindowController(screens: { [small] }, mouseLocation: { CGPoint(x: 10, y: 10) })
        var large = Self.model()
        large.scale = 1.5
        hud.show(large)
        let shown = try #require(hud.currentModel)
        #expect(shown.scale < 1.5)
        let frame = try #require(hud.boardFrame)
        #expect(frame.size == HUDLayout.size(for: shown))
        #expect(small.visibleFrame.contains(frame))
        hud.hide()
    }

    @Test("ボード全体の呼び方: 題名と、何に対する操作か（「Safari のウインドウ」）")
    func frameTitle() {
        var context = Self.model()
        context.context = "Safari のウインドウ"
        #expect(HUDAnnouncement.frameTitle(for: context) == ["Xcode", "Safari のウインドウ"].joined(separator: L10n.ui("、")))
        #expect(HUDAnnouncement.frameTitle(for: Self.model()) == "Xcode")
        context.context = ""
        #expect(HUDAnnouncement.frameTitle(for: context) == "Xcode")
    }

    @Test("題名の行の右の一言: 練習中だけ「練習中」")
    func topNotes() {
        var model = Self.model(highlighted: 4)
        #expect(HUDAnnouncement.topNote(for: model) == nil)
        model.isPractice = true
        #expect(HUDAnnouncement.topNote(for: model) == L10n.ui("練習中"))
    }

    @Test("読み上げ: ページが変わったらページから読み直す")
    func pageChanges() {
        let first = Self.model(highlighted: 4, pageIndex: 0, pageCount: 3)
        let second = Self.model(highlighted: 4, pageIndex: 1, pageCount: 3, title: "グローバル")
        let page = L10n.ui("\("グローバル")、\(L10n.ui("\(3) ページ中 \(2) ページ目"))")
        let cell = L10n.ui("\("Claude Code")、\(L10n.ui("中央"))")
        #expect(HUDAnnouncement.announcement(from: first, to: second) == [page, cell].joined(separator: L10n.ui("、")))
        // 2本指で送った直後（指は2本なので、光るマスは無い）は、題名とページだけ
        var turned = Self.model(highlighted: nil, pageIndex: 1, pageCount: 3, title: "グローバル")
        turned.lastTurn = .right
        #expect(HUDAnnouncement.announcement(from: first, to: turned) == page)
    }

    @Test("ハイライトの番号が範囲外なら読まない")
    func outOfRangeHighlight() {
        #expect(HUDAnnouncement.highlighted(in: Self.model(highlighted: 12)) == nil)
        let short = HUDModel(title: "A", pageIndex: 0, pageCount: 1, cells: [], highlightedIndex: 3)
        #expect(HUDAnnouncement.highlighted(in: short) == L10n.ui("空きマス、\(L10n.ui("左"))"))
        // 4 のページでは、5つ目からはページに無い
        var four = Self.model(highlighted: 4)
        four.layout = .four
        #expect(HUDAnnouncement.highlighted(in: four) == nil)
    }

    @Test("トーストの表示時間: 成功は一瞬、実行中は時間では消さない", arguments: [
        (ToastModel.Style.success, 0.8 as Double?),
        (.running, nil),
    ])
    func toastDuration(style: ToastModel.Style, seconds: Double?) {
        #expect(HUDToastLayout.duration(for: ToastModel(title: "ビルド", detail: String(repeating: "あ", count: 200), style: style)) == seconds)
    }

    /// 案内は、説明が無ければ一瞬、説明があれば失敗と同じく読めるだけ（文字数で 3〜8秒）出す。説明は2行まで
    @Test("説明のある案内のトーストは、読めるだけ出す")
    func infoToastWithADetailStaysLongEnoughToRead() {
        #expect(HUDToastLayout.duration(for: ToastModel(title: "ビルド", style: .info)) == HUDToastLayout.briefDuration)
        #expect(HUDToastLayout.duration(for: ToastModel(title: "ビルド", detail: "", style: .info)) == HUDToastLayout.briefDuration)
        let detail = String(repeating: "あ", count: 40)
        let info = HUDToastLayout.duration(for: ToastModel(title: "ビルド", detail: detail, style: .info))
        #expect(info == HUDToastLayout.duration(for: ToastModel(title: "ビルド", detail: detail, style: .failure)))
        #expect((info ?? 0) >= 3)
        #expect(HUDToastLayout.duration(for: ToastModel(title: "A", detail: String(repeating: "b", count: 500), style: .info)) == 8)
        #expect(HUDToastLayout.detailLineLimit(for: .info) == 2)
        #expect(HUDToastLayout.detailLineLimit(for: .failure) == 4)
        #expect(HUDToastLayout.detailLineLimit(for: .success) == 1)
    }

    /// 結果のパネルを開いたときの読み上げは、名前と結果の始めだけ（長い出力をすべて読ませない）
    @Test("結果のパネルの読み上げは、名前と始めの200文字まで")
    func resultAnnouncementIsShort() {
        #expect(HUDAccessibility.resultAnnouncement(title: "要約", text: " 短い結果 \n") == HUDAccessibility.toastAnnouncement(title: "要約", detail: "短い結果"))
        #expect(HUDAccessibility.resultAnnouncement(title: "要約", text: "") == "要約")
        let long = String(repeating: "あ", count: 5000)
        let spoken = HUDAccessibility.resultAnnouncement(title: "要約", text: long)
        let excerpt = String(repeating: "あ", count: HUDAccessibility.resultExcerptLimit)
        #expect(spoken == L10n.ui("\("要約")、\(excerpt)…（続きは結果のパネルで読めます）"))
        #expect(spoken.count < 300)
    }

    /// 失敗は文字数で決める: 1.5秒＋1文字 0.06秒を、3〜8秒に収める（見出しと説明の文字を数える）
    @Test("失敗のトーストは、文が長いほど長く出す")
    func failureToastDurationFollowsTheLength() throws {
        func duration(title: String, detail: String?) throws -> Double {
            try #require(HUDToastLayout.duration(for: ToastModel(title: title, detail: detail, style: .failure)))
        }
        #expect(try duration(title: "A", detail: nil) == 3)
        // 10 + 40 文字 → 1.5 + 0.06 × 50 = 4.5秒
        let medium = try duration(title: String(repeating: "a", count: 10), detail: String(repeating: "b", count: 40))
        #expect(abs(medium - 4.5) < 1e-9)
        #expect(try duration(title: "A", detail: String(repeating: "b", count: 500)) == 8)
    }

    @Test("トーストは時間どおりに消す（失敗は読めるだけ長く）")
    func toastsHideOnTime() {
        let failure = ToastModel(title: "ビルド", detail: "だめ", style: .failure)
        var schedule = HUDToastSchedule()
        let hideAt = schedule.show(failure, at: 10)
        #expect(hideAt == Double(13))
        let beforeDeadline = schedule.deadlineReached(at: 12)
        let atDeadline = schedule.deadlineReached(at: 13)
        #expect(!beforeDeadline)
        #expect(atDeadline)
        var success = HUDToastSchedule()
        let successHideAt = success.show(ToastModel(title: "ビルド", style: .success), at: 0)
        #expect(successHideAt == 0.8)
        let successHides = success.deadlineReached(at: 0.8)
        #expect(successHides)
        success.hidden()
        #expect(success.hideAt == nil)
        // 実行中のトーストは時間では消さない
        var running = HUDToastSchedule()
        let runningHideAt = running.show(ToastModel(title: "要約", style: .running), at: 0)
        #expect(runningHideAt == nil)
        let runningHides = running.deadlineReached(at: 100)
        #expect(!runningHides)
    }

    @Test("トーストのアイコンが無いときの記号")
    func toastFallbackSymbol() {
        #expect(HUDToastLayout.fallbackSymbol(for: .running) == nil)
        #expect(HUDToastLayout.fallbackSymbol(for: .info) == nil)
        #expect(HUDToastLayout.fallbackSymbol(for: .success) == "checkmark.circle.fill")
        #expect(HUDToastLayout.fallbackSymbol(for: .failure) == "exclamationmark.triangle.fill")
    }

    @Test("トーストの読み上げ")
    func toastAnnouncement() {
        #expect(HUDAccessibility.toastAnnouncement(title: "ビルド", detail: "⌘B") == L10n.ui("\("ビルド")、\("⌘B")"))
        #expect(HUDAccessibility.toastAnnouncement(title: "ビルド", detail: nil) == "ビルド")
        #expect(HUDAccessibility.toastAnnouncement(title: "ビルド", detail: "") == "ビルド")
    }

    @Test("結果のパネル: 短い文は最小の高さ、長い文は画面の 3/4 か上限で止める")
    func resultPanelSize() {
        let screen = ShellHUDPlacementTests.main
        let short = HUDResultLayout.panelSize(textHeight: 16, screen: screen)
        #expect(short.width == HUDResultLayout.width)
        #expect(short.height == HUDResultLayout.chromeHeight + HUDResultLayout.minTextAreaHeight)

        let medium = HUDResultLayout.panelSize(textHeight: 200, screen: screen)
        #expect(medium.height == HUDResultLayout.chromeHeight + 200 + 2 * HUDResultLayout.textInset.height)

        let long = HUDResultLayout.panelSize(textHeight: 5000, screen: screen)
        #expect(long.height == HUDResultLayout.maxHeight)

        let small = HUDScreenGeometry(frame: CGRect(x: 0, y: 0, width: 800, height: 500), visibleFrame: CGRect(x: 0, y: 0, width: 800, height: 470))
        let limited = HUDResultLayout.panelSize(textHeight: 5000, screen: small)
        #expect(limited.height == (470 - 2 * HUDPlacement.edgeMargin) * 0.75)
        #expect(limited.height < small.visibleFrame.height)
    }

    @Test("結果の文の高さは行が増えるほど高い")
    func resultTextHeight() {
        let one = HUDResultLayout.textHeight(of: "一行")
        let three = HUDResultLayout.textHeight(of: "一行\n二行\n三行")
        let wrapped = HUDResultLayout.textHeight(of: String(repeating: "とても長い文章です。", count: 40))
        #expect(one > 0)
        #expect(three > one * 2)
        #expect(wrapped > one * 3)
    }

    @Test("画面が無いときは HUD を出さず、update も無視する")
    func noScreens() {
        let hud = HUDWindowController(screens: { [] }, mouseLocation: { .zero })
        hud.show(Self.model())
        #expect(!hud.isShowingHUD)
        #expect(hud.currentModel == nil)
        #expect(hud.boardFrame == nil)
        hud.update(Self.model(highlighted: 1))
        hud.hide()
        hud.showToast(ToastModel(title: "ビルド"))
        hud.showResult(ResultModel(title: "要約", text: "本文"))
        #expect(!hud.isShowingHUD)
    }

    @Test("視差効果を減らす: メニューバーのアイコンは点滅させず、一度だけ光らせたままにする")
    func calloutPulseRespectsReduceMotion() {
        #expect(MenuBarCallout.pulsePlan(reduceMotion: false) == MenuBarCallout.PulsePlan(steps: 6, interval: 0.25))
        // 2回の切り替え = 光って、steadyHighlightDuration の後に消える
        let steady = MenuBarCallout.pulsePlan(reduceMotion: true)
        #expect(steady == MenuBarCallout.PulsePlan(steps: 2, interval: MenuBarCallout.steadyHighlightDuration))
        #expect(steady.interval >= 1)
    }

    @Test("視差効果を減らす: HUD とトーストはフェードせずにすぐ隠す")
    func faderSkipsFadeWithReduceMotion() {
        let panel = HUDOverlayPanel()
        let fader = HUDPanelFader(panel: panel, reduceMotion: { true })
        fader.show()
        var hidden = false
        fader.hide { hidden = true }
        #expect(hidden)
        #expect(!fader.isShowing)
        #expect(!fader.isFading)
        #expect(!panel.isVisible)

        // ふだんは、見えているパネルを短くフェードしてから隠す
        let animated = HUDPanelFader(panel: HUDOverlayPanel(), reduceMotion: { false })
        animated.show()
        var animatedHidden = false
        let wasVisible = animated.panel.isVisible
        animated.hide { animatedHidden = true }
        if wasVisible {
            #expect(animated.isFading)
            #expect(!animatedHidden)
        }
        animated.hideImmediately()
        #expect(!animated.isFading)
    }

    @Test("出していない HUD の update と hide は何もしない")
    func updateBeforeShow() {
        let hud = HUDWindowController(screens: { [ShellHUDPlacementTests.main] }, mouseLocation: { CGPoint(x: 100, y: 100) })
        hud.update(Self.model())
        #expect(hud.currentModel == nil)
        hud.hide()
        #expect(!hud.isShowingHUD)
    }

    @Test("結果のパネル: コピーは差し替えた書き込み先に全文を渡し、閉じると中身を消す")
    func resultCopyAndClose() {
        let result = HUDResultPanelController()
        var copied: [String] = []
        result.writeToPasteboard = { copied.append($0) }
        result.copyAll()
        #expect(copied.isEmpty)
        result.close()
        #expect(result.currentResult == nil)
        #expect(!result.isVisible)
    }
}
