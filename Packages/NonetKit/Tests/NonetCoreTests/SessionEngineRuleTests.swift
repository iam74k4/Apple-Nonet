// 担当: engine。操作の仕様（docs/architecture.md の 5.）を、台本のように確かめる
import Foundation
import NonetCore
import Testing

@Suite("操作の決まり: 呼ぶ・読む・押す")
struct SessionEngineRuleTests {
    // MARK: 開く・閉じる

    @Test("開くと、ポインタを止め、HUD を出し、触覚で知らせる。指が触れていなくても開く")
    func openingShowsTheBoard() {
        var s = SessionScenario()
        let effects = s.open(at: 1)
        #expect(effects.visible == [
            .beginPointerSuppression,
            .showHUD(SessionHUDState(page: 0)),
            .haptic(.activation),
        ])
        #expect(s.engine.isInSession)
        #expect(s.engine.pageIndex == 0)
    }

    @Test("セッションの外のフレームでは、何も出さない")
    func framesOutsideASessionDoNothing() {
        var s = SessionScenario()
        #expect(s.tap(4, at: 1).isEmpty)
        #expect(s.swipe(dx: -0.2, at: 2).isEmpty)
        #expect(s.close(at: 3).isEmpty)
        #expect(s.click(at: 4).isEmpty)
        #expect(!s.engine.isInSession)
    }

    @Test("呼ぶ合図をもう一度すると、何もせずに閉じる")
    func closingDismisses() {
        var s = SessionScenario()
        s.open(at: 1)
        let effects = s.close(at: 3)
        #expect(effects.visible == [.hideHUD, .endPointerSuppression(dropsLateClicks: false), .sessionEnded(.dismissed)])
        #expect(effects.executions.isEmpty)
        #expect(!s.engine.isInSession)
    }

    @Test("キーやマウスで、何もせずに閉じる")
    func interruptingCloses() {
        var s = SessionScenario()
        s.open(at: 1)
        s.touch(on: 4, at: 2)
        let effects = s.interrupt(at: 4)
        #expect(effects.endReason == .interrupted)
        #expect(effects.executions.isEmpty)
        // 触れたままの指を後で離しても、もう何も起きない
        #expect(s.lift(at: 5).isEmpty)
    }

    @Test("開いている間にもう一度開くと、前のセッションを終えてから開く")
    func reopeningEndsThePreviousSession() {
        var s = SessionScenario(pageCount: 2)
        s.open(at: 1)
        s.swipe(dx: -0.2, at: 2)
        let effects = s.open(at: 3)
        #expect(effects.endReason == .interrupted)
        #expect(effects.showsHUD)
        #expect(s.engine.pageIndex == 0)
    }

    // MARK: 押す

    @Test("指を置くと、その下のマスが光る。動かさずに離すと、そのマスを実行して閉じる")
    func tappingACellExecutesIt() {
        var s = SessionScenario()
        s.open(at: 1)
        let down = s.touch(on: 5, at: 2)
        #expect(down.visible == [.updateHUD(SessionHUDState(page: 0, highlightedCell: 5, isPressed: true))])
        let up = s.lift(at: 2.1)
        #expect(up.visible == [
            .hideHUD,
            .execute(page: 0, cell: 5),
            .endPointerSuppression(dropsLateClicks: true),
            .sessionEnded(.executed),
        ])
        #expect(!s.engine.isInSession)
    }

    @Test("トラックパッドの場所とマスが同じ並び（左上が 0、右下が 8）", arguments: 0..<9)
    func everyCellMapsToItsPlace(cell: Int) {
        var s = SessionScenario()
        s.open(at: 1)
        #expect(s.tap(cell, at: 2).executions == [.execute(page: 0, cell: cell)])
    }

    @Test("置いたまま長く止めてから離しても、動かしていなければ実行する（時間では決めない）")
    func aLongRestStillExecutes() {
        var s = SessionScenario()
        s.open(at: 1)
        s.touch(on: 2, at: 2)
        s.sendFrame(at: 6)
        #expect(s.lift(at: 9).executions == [.execute(page: 0, cell: 2)])
    }

    @Test("タップの小さな揺れ（tapTravel まで）は、動かしたうちに入らない")
    func aSmallWobbleIsStillATap() {
        var s = SessionScenario()
        s.open(at: 1)
        let center = Pad.center(4)
        s.touch(x: center.x, y: center.y, at: 2)
        s.touch(x: center.x + 0.03, y: center.y - 0.03, at: 2.05)
        #expect(s.lift(at: 2.1).executions == [.execute(page: 0, cell: 4)])
    }

    @Test("揺れて隣のマスに入っても、置いたマスを実行する")
    func aWobbleAcrossALineExecutesTheLandingCell() {
        var s = SessionScenario()
        s.open(at: 1)
        // マス 0 の右寄り（境目の帯の外）に置き、線を越えてマス 1 へ 0.04 揺れる
        s.touch(x: 0.31, y: 0.8, at: 2)
        s.touch(x: 0.35, y: 0.8, at: 2.05)
        #expect(s.lift(at: 2.1).executions == [.execute(page: 0, cell: 0)])
    }

    @Test("滑らせると、光るマスがついてくるが、離しても実行しない（開いたまま）")
    func slidingMovesTheHighlightButDoesNotExecute() {
        var s = SessionScenario()
        s.open(at: 1)
        s.touch(on: 3, at: 2)
        let slid = s.touch(on: 4, at: 2.2)
        #expect(slid.visible == [
            .updateHUD(SessionHUDState(page: 0, highlightedCell: 4, isPressed: false)),
            .haptic(.boundary),
        ])
        let up = s.lift(at: 2.4)
        #expect(up.visible == [.updateHUD(SessionHUDState(page: 0))])
        #expect(s.engine.isInSession)
        // 離してからタップすれば実行する
        #expect(s.tap(4, at: 3).executions == [.execute(page: 0, cell: 4)])
    }

    @Test("滑らせて元のマスに戻っても、離して実行はしない")
    func slidingBackDoesNotExecute() {
        var s = SessionScenario()
        s.open(at: 1)
        s.touch(on: 3, at: 2)
        s.touch(on: 4, at: 2.2)
        s.touch(on: 3, at: 2.4)
        #expect(s.lift(at: 2.6).executions.isEmpty)
        #expect(s.engine.isInSession)
    }

    @Test("同じマスの中でも、tapTravel より動かしたら、離しても実行しない")
    func slidingInsideACellDoesNotExecute() {
        var s = SessionScenario()
        s.open(at: 1)
        let center = Pad.center(4)
        s.touch(x: center.x - 0.05, y: center.y, at: 2)
        let slid = s.touch(x: center.x + 0.05, y: center.y, at: 2.2)
        #expect(slid.visible == [.updateHUD(SessionHUDState(page: 0, highlightedCell: 4, isPressed: false))])
        #expect(s.lift(at: 2.4).executions.isEmpty)
    }

    @Test("滑らせた後でも、押し込めば（クリック）指の下のマスを実行する")
    func clickingAfterSlidingExecutes() {
        var s = SessionScenario()
        s.open(at: 1)
        s.touch(on: 3, at: 2)
        s.touch(on: 7, at: 2.2)
        let effects = s.click(at: 2.5)
        #expect(effects.executions == [.execute(page: 0, cell: 7)])
        #expect(effects.endReason == .executed)
    }

    @Test("置いてすぐ押し込んでも実行する。その指を離しても、もう一度は実行しない")
    func clickingExecutesOnce() {
        var s = SessionScenario()
        s.open(at: 1)
        s.touch(on: 1, at: 2)
        #expect(s.click(at: 2.1).executions == [.execute(page: 0, cell: 1)])
        #expect(s.lift(at: 2.3).isEmpty)
    }

    @Test("指が触れていないときの押し込みは、何もしない")
    func clickingWithoutAFingerDoesNothing() {
        var s = SessionScenario()
        s.open(at: 1)
        #expect(s.click(at: 2).visible.isEmpty)
        #expect(s.engine.isInSession)
    }

    @Test("境目の線の上に置いた指は、離しても実行しない（どちらを狙ったか分からない）")
    func tappingOnALineIsRejected() {
        var s = SessionScenario()
        s.open(at: 1)
        let down = s.touch(x: Pad.boundary.x, y: Pad.boundary.y, at: 2)
        #expect(down.hudStates.last?.isOnBoundary == true)
        #expect(down.hudStates.last?.isPressed == false)
        let up = s.lift(at: 2.1)
        #expect(up.executions.isEmpty)
        #expect(up.hapticEvents == [.rejected])
        #expect(s.engine.isInSession)
    }

    @Test("空きマスをタップしても実行しない（開いたまま、受け付けなかった触覚）")
    func tappingAnEmptyCellIsRejected() {
        var s = SessionScenario(SessionConfiguration(occupiedCells: [[0, 4]]))
        s.open(at: 1)
        let effects = s.tap(1, at: 2)
        #expect(effects.executions.isEmpty)
        #expect(effects.hapticEvents == [.rejected])
        #expect(s.engine.isInSession)
        #expect(s.tap(4, at: 3).executions == [.execute(page: 0, cell: 4)])
    }

    @Test("開いたときにもう触れていた指は、いったん離れるまで数えない")
    func aFingerAlreadyDownWhenOpeningIsIgnored() {
        var s = SessionScenario()
        s.touch(on: 4, at: 0.5)
        let opened = s.open(at: 1)
        #expect(opened.hudStates == [SessionHUDState(page: 0)])
        #expect(s.touch(on: 5, at: 1.5).visible.isEmpty)
        #expect(s.lift(at: 2).visible.isEmpty)
        #expect(s.engine.isInSession)
        #expect(s.tap(4, at: 3).executions == [.execute(page: 0, cell: 4)])
    }

    // MARK: 確かめるマス

    @Test("確かめるマスは、1回目のタップで確かめ待ちになり、もう一度タップすると実行する")
    func confirmCellsNeedASecondTap() {
        var s = SessionScenario(SessionConfiguration(confirmCells: [[8]]))
        s.open(at: 1)
        let first = s.tap(8, at: 2)
        #expect(first.executions.isEmpty)
        #expect(first.hapticEvents == [.holdReady])
        #expect(first.hudStates.last == SessionHUDState(page: 0, armedCell: 8))
        #expect(s.engine.isInSession)
        let second = s.tap(8, at: 3)
        #expect(second.executions == [.execute(page: 0, cell: 8)])
        #expect(second.endReason == .executed)
    }

    @Test("確かめ待ちの間に、ふつうのマスをタップすれば、そちらを実行する")
    func anotherCellCanBeTappedWhileArmed() {
        var s = SessionScenario(SessionConfiguration(confirmCells: [[8]]))
        s.open(at: 1)
        s.tap(8, at: 2)
        #expect(s.tap(0, at: 3).executions == [.execute(page: 0, cell: 0)])
    }

    @Test("確かめ待ちは、空きマスのタップとページを送ることで解ける")
    func armingIsClearedByARejectedTapOrATurn() {
        var s = SessionScenario(SessionConfiguration(pageCount: 2, occupiedCells: [[8], [8]], confirmCells: [[8], []]))
        s.open(at: 1)
        s.tap(8, at: 2)
        #expect(s.tap(0, at: 3).hudStates.last?.armedCell == nil)
        // 解けたので、また1回目から
        #expect(s.tap(8, at: 4).executions.isEmpty)
        s.swipe(dx: -0.2, at: 5)
        #expect(s.engine.hud?.armedCell == nil)
        s.swipe(dx: 0.2, at: 6)
        #expect(s.tap(8, at: 7).executions.isEmpty)
        #expect(s.tap(8, at: 8).executions == [.execute(page: 0, cell: 8)])
    }

    @Test("確かめるマスを押し込んでも、1回目は確かめ待ち")
    func clickingAConfirmCellArmsIt() {
        var s = SessionScenario(SessionConfiguration(confirmCells: [[8]]))
        s.open(at: 1)
        s.touch(on: 8, at: 2)
        #expect(s.click(at: 2.1).executions.isEmpty)
        #expect(s.lift(at: 2.3).executions.isEmpty)
        #expect(s.engine.hud?.armedCell == 8)
        #expect(s.tap(8, at: 3).executions == [.execute(page: 0, cell: 8)])
    }

    // MARK: ページ

    @Test("2本指を左へ滑らせると次のページ、右へ滑らせると前のページ")
    func twoFingerSwipesTurnPages() {
        var s = SessionScenario(pageCount: 3)
        s.open(at: 1)
        let next = s.swipe(dx: -0.2, at: 2)
        #expect(next.hapticEvents == [.pageChange])
        #expect(next.hudStates.last == SessionHUDState(page: 1, lastTurn: .right))
        #expect(next.executions.isEmpty)
        let back = s.swipe(dx: 0.2, at: 3)
        #expect(back.hudStates.last == SessionHUDState(page: 0, lastTurn: .left))
        #expect(s.engine.isInSession)
    }

    @Test("ページは1つの輪（最後の次は最初、最初の前は最後）")
    func pagesWrapAround() {
        var s = SessionScenario(pageCount: 3)
        s.open(at: 1)
        s.swipe(dx: 0.2, at: 2)
        #expect(s.engine.pageIndex == 2)
        s.swipe(dx: -0.2, at: 3)
        #expect(s.engine.pageIndex == 0)
    }

    @Test("1回のスワイプで送るのは1ページ（長く滑らせても）")
    func oneSwipeTurnsOnePage() {
        var s = SessionScenario(pageCount: 4)
        s.open(at: 1)
        s.swipe(dx: -0.35, at: 2)
        #expect(s.engine.pageIndex == 1)
    }

    @Test("ページが1つなら送れない（受け付けなかった触覚）")
    func aSinglePageCannotTurn() {
        var s = SessionScenario()
        s.open(at: 1)
        let effects = s.swipe(dx: -0.2, at: 2)
        #expect(effects.hapticEvents == [.rejected])
        #expect(s.engine.pageIndex == 0)
    }

    @Test("短いスワイプ・縦や斜めのスワイプでは送らない")
    func shortOrDiagonalSwipesDoNotTurn() {
        var s = SessionScenario(pageCount: 2)
        s.open(at: 1)
        #expect(s.swipe(dx: -0.08, at: 2).hapticEvents.isEmpty)
        #expect(s.swipe(dx: 0, dy: 0.3, at: 3).hapticEvents.isEmpty)
        #expect(s.swipe(dx: -0.2, dy: 0.2, at: 4).hapticEvents.isEmpty)
        #expect(s.engine.pageIndex == 0)
    }

    @Test("2本指が触れたタッチでは、どのマスも実行しない（1本が残って離れても）")
    func twoFingerTouchesNeverExecute() {
        var s = SessionScenario()
        s.open(at: 1)
        s.touch(1, on: 4, at: 2)
        let second = s.touch(2, on: 5, at: 2.05)
        #expect(second.hudStates.last?.highlightedCell == nil)
        s.lift(2, at: 2.1)
        #expect(s.lift(1, at: 2.2).executions.isEmpty)
        #expect(s.engine.isInSession)
    }

    @Test("送った先のページの升目で、マスを押す")
    func theGridFollowsThePage() {
        let four = GridShape(columns: 2, rows: 2)
        var s = SessionScenario(SessionConfiguration(pageCount: 2, pageShapes: [.nine, four]))
        s.open(at: 1)
        s.swipe(dx: -0.2, at: 2)
        #expect(s.tap(3, in: four, at: 3).executions == [.execute(page: 1, cell: 3)])
    }

    @Test("3本以上の指（呼ぶ合図など）は数えない")
    func threeOrMoreFingersAreIgnored() {
        var s = SessionScenario(pageCount: 2)
        s.open(at: 1)
        s.touch(1, on: 4, at: 2)
        s.setFingers([(1, 0.2, 0.5), (2, 0.4, 0.5), (3, 0.6, 0.5), (4, 0.8, 0.5)], at: 2.05)
        s.setFingers([(1, 0.0, 0.5), (2, 0.2, 0.5), (3, 0.4, 0.5), (4, 0.6, 0.5)], at: 2.1)
        s.setFingers([(1, 0.0, 0.5)], at: 2.15)
        let up = s.liftAll(at: 2.2)
        #expect(up.executions.isEmpty)
        #expect(s.log.hapticEvents == [.activation])
        #expect(s.engine.pageIndex == 0)
        #expect(s.engine.isInSession)
    }

    // MARK: 時間

    @Test("触れないまま idleTimeout が過ぎると、何もせずに閉じる")
    func idlingCloses() {
        var s = SessionScenario(SessionConfiguration(idleTimeout: 10))
        let opened = s.open(at: 1)
        #expect(opened.tickRequests == [11])
        #expect(s.tick(at: 10.9).visible.isEmpty)
        let effects = s.tick(at: 11)
        #expect(effects.endReason == .timeout)
        #expect(effects.executions.isEmpty)
    }

    @Test("触れている間は数えず、離したところから数え直す")
    func touchingRestartsTheIdleClock() {
        var s = SessionScenario(SessionConfiguration(idleTimeout: 10, occupiedCells: [[]]))
        s.open(at: 1)
        s.touch(on: 4, at: 9)
        #expect(s.tick(at: 15).endReason == nil)
        let up = s.lift(at: 16)
        #expect(up.tickRequests == [26])
        #expect(s.tick(at: 25.9).endReason == nil)
        #expect(s.tick(at: 26).endReason == .timeout)
    }

    @Test("maxDuration を超えたら、触れていても閉じる（指が離れたフレームを取りこぼしたときの安全装置）")
    func theSessionNeverOutlivesMaxDuration() {
        var s = SessionScenario(SessionConfiguration(idleTimeout: 10, maxDuration: 30))
        s.open(at: 1)
        s.touch(on: 4, at: 2)
        let effects = s.tick(at: 31)
        #expect(effects.endReason == .timeout)
        #expect(effects.executions.isEmpty)
    }

    @Test("期限を過ぎてから届いた入力は、閉じた後のものとして扱う")
    func lateInputsArriveAfterTheTimeout() {
        var s = SessionScenario(SessionConfiguration(idleTimeout: 10))
        s.open(at: 1)
        let effects = s.touch(on: 4, at: 20)
        #expect(effects.endReason == .timeout)
        #expect(s.lift(at: 20.1).isEmpty)
    }

    // MARK: 遅れて届くクリック

    @Test("長く触れていない後に閉じたら、遅れて届くクリックを捨ててもらわない")
    func noLateClicksAfterALongRest() {
        var t = SessionScenario(SessionConfiguration(occupiedCells: [[]]))
        t.open(at: 1)
        t.tap(4, at: 2)
        #expect(t.close(at: 5).visible.contains(.endPointerSuppression(dropsLateClicks: false)))
    }

    @Test("指が離れた直後に閉じたら、遅れて届くクリックを捨ててもらう")
    func lateClicksAreDroppedRightAfterALift() {
        var s = SessionScenario(SessionConfiguration(occupiedCells: [[]]))
        s.open(at: 1)
        s.tap(4, at: 2)
        #expect(s.close(at: 2.2).visible.contains(.endPointerSuppression(dropsLateClicks: true)))
    }

    // MARK: 設定

    @Test("範囲外の設定は直す")
    func configurationIsSanitized() {
        let odd = SessionConfiguration(pageCount: 0, hysteresis: .nan, idleTimeout: -1, maxDuration: .infinity, tapTravel: 0, swipeTravel: .nan)
        let fixed = odd.sanitized
        #expect(fixed.pageCount == 1)
        #expect(fixed.hysteresis == GridMapper.defaultHysteresis)
        #expect(fixed.idleTimeout == SessionConfiguration.defaultIdleTimeout)
        #expect(fixed.maxDuration == SessionConfiguration.defaultMaxDuration)
        #expect(fixed.tapTravel == SessionConfiguration.defaultTapTravel)
        #expect(fixed.swipeTravel == SessionConfiguration.defaultSwipeTravel)
    }

    @Test("ページごとの升目。分からないページは 3×3")
    func shapesPerPage() {
        let four = GridShape(columns: 2, rows: 2)
        let configuration = SessionConfiguration(pageCount: 3, pageShapes: [.nine, four])
        #expect(configuration.shape(forPage: 1) == four)
        #expect(configuration.shape(forPage: 2) == .nine)
    }
}

@Suite("呼ぶ合図: 4本指のタップ")
struct MultiFingerTapRecognizerTests {
    static func frame(_ time: TimeInterval, _ points: [(Int, Double, Double)], synthesized: Bool = false) -> TouchFrame {
        TouchFrame(timestamp: time, points: points.map { TouchPoint(id: $0.0, x: $0.1, y: $0.2) }, isSynthesizedLift: synthesized)
    }

    static let four: [(Int, Double, Double)] = [(1, 0.2, 0.5), (2, 0.4, 0.55), (3, 0.6, 0.55), (4, 0.8, 0.5)]

    /// フレームを順に渡し、タップと答えたフレームの番号を返す
    static func tapIndices(_ frames: [TouchFrame], recognizer: MultiFingerTapRecognizer = MultiFingerTapRecognizer()) -> [Int] {
        var recognizer = recognizer
        return frames.indices.filter { recognizer.apply(frames[$0]) }
    }

    @Test("4本の指が少しずつずれて触れ、ずれて離れても、すべて離れたときにタップ")
    func aStaggeredFourFingerTap() {
        let frames = [
            Self.frame(1.00, Array(Self.four.prefix(1))),
            Self.frame(1.03, Array(Self.four.prefix(3))),
            Self.frame(1.06, Self.four),
            Self.frame(1.15, Self.four),
            Self.frame(1.20, Array(Self.four.suffix(2))),
            Self.frame(1.24, []),
        ]
        #expect(Self.tapIndices(frames) == [5])
    }

    @Test("親指も触れた5本でも受け付ける")
    func fiveFingersCount() {
        let five = Self.four + [(5, 0.1, 0.2)]
        #expect(Self.tapIndices([Self.frame(1, five), Self.frame(1.2, [])]) == [1])
    }

    @Test("1〜3本のタップは合図ではない", arguments: 1...3)
    func fewerFingersDoNotCount(count: Int) {
        #expect(Self.tapIndices([Self.frame(1, Array(Self.four.prefix(count))), Self.frame(1.1, [])]).isEmpty)
    }

    @Test("長く置いた手は合図ではない")
    func aRestingHandDoesNotCount() {
        #expect(Self.tapIndices([Self.frame(1, Self.four), Self.frame(1.3, Self.four), Self.frame(1.6, [])]).isEmpty)
    }

    @Test("4本指のスワイプ（Mission Control など）は合図ではない")
    func aSwipeDoesNotCount() {
        let moved = Self.four.map { ($0.0, $0.1, $0.2 + 0.2) }
        #expect(Self.tapIndices([Self.frame(1, Self.four), Self.frame(1.1, moved), Self.frame(1.2, [])]).isEmpty)
    }

    @Test("タップの小さな滑り（maxTravel まで）は受け付ける")
    func aSmallDriftCounts() {
        let drifted = Self.four.map { ($0.0, $0.1 + 0.03, $0.2 - 0.03) }
        #expect(Self.tapIndices([Self.frame(1, Self.four), Self.frame(1.1, drifted), Self.frame(1.2, [])]) == [2])
    }

    @Test("トラックパッドの続きが来なくなって離れたことにしたフレームは、タップに数えない")
    func aSynthesizedLiftDoesNotCount() {
        #expect(Self.tapIndices([Self.frame(1, Self.four), Self.frame(1.2, [], synthesized: true)]).isEmpty)
    }

    @Test("続けて2回タップすれば、2回")
    func twoTapsInARow() {
        let frames = [Self.frame(1, Self.four), Self.frame(1.1, []), Self.frame(1.5, Self.four), Self.frame(1.6, [])]
        #expect(Self.tapIndices(frames) == [1, 3])
    }

    @Test("だめになったタッチの後も、次のタップは受け付ける")
    func aSpoiledTouchDoesNotSpoilTheNext() {
        let frames = [Self.frame(1, Self.four), Self.frame(2, []), Self.frame(3, Self.four), Self.frame(3.1, [])]
        #expect(Self.tapIndices(frames) == [3])
    }

    @Test("忘れた（reset）後に離れても、タップに数えない")
    func resetForgetsTheTouch() {
        var recognizer = MultiFingerTapRecognizer()
        let down = recognizer.apply(Self.frame(1, Self.four))
        recognizer.reset()
        let up = recognizer.apply(Self.frame(1.1, []))
        #expect(!down)
        #expect(!up)
    }

    @Test("3本の合図にしたら、3本だけ（4本は別）")
    func threeFingerVariant() {
        let recognizer = MultiFingerTapRecognizer(thresholds: .init(fingers: 3))
        #expect(Self.tapIndices([Self.frame(1, Array(Self.four.prefix(3))), Self.frame(1.1, [])], recognizer: recognizer) == [1])
        #expect(Self.tapIndices([Self.frame(1, Self.four), Self.frame(1.1, [])], recognizer: recognizer).isEmpty)
    }
}
