// 担当: engine。指・キーボード・時計の偽物から NonetController を動かし、呼ぶ → 読む → 押す / 閉じる までを確かめる。
// 既定: 前面は Safari（ページは Safari 2枚＋グローバル1枚）。
// h.open() は呼ぶ合図（4本指のタップ）。h.run(2) は開いてマス 2 をタップする（置いて、動かさずに離す）
import Foundation
import Testing
@testable import NonetCore

@MainActor
@Suite struct ControllerSessionTests {
    typealias F = ControllerFixtures

    /// 失敗のトーストの見出し（どのプロファイルのどのマスか）
    private func failureTitle(_ cell: Cell, profile: String, page: Int = 0, index: Int, pages: Int) -> String {
        ControllerPresentation.failureTitle(ControllerTarget(cell: cell, profileName: profile, address: CellAddress(page: page, index: index), profilePageCount: pages))
    }

    // MARK: 呼ぶ

    /// 4本指でタップすると開く: ポインタを止め、ボードをすぐに出し、軽い触覚。指が触れていないので、どのマスも光らない
    @Test func aFourFingerTapOpensTheBoard() throws {
        let h = try ControllerHarness()
        h.start()
        h.recorder.clear()
        // 1本の指のタップや、置いて動かすだけでは開かない
        h.tap(4)
        h.touch(x: 0.5, y: 0.5)
        h.advance(0.3)
        h.lift()
        #expect(h.recorder.events.isEmpty)
        #expect(!h.controller.isBoardOpen)

        h.summon()
        #expect(h.recorder.events == ["suppress:on", "hud:show", "haptic:activation"])
        #expect(h.controller.isBoardOpen)
        let model = try #require(h.hud.current)
        #expect(model.title == "Safari")
        #expect(model.highlightedIndex == nil)
        #expect(model.pageIndex == 0)
        #expect(model.pageCount == 3)
        #expect(model.tabs == [
            HUDPageTab(title: "Safari 1"),
            HUDPageTab(title: "Safari 2"),
            HUDPageTab(title: ModelFixtures.globalName, isGlobal: true),
        ])
        #expect(model.cells.map { $0?.title } == [F.newTab.title, nil, F.closeTab.title, nil, F.summarize.title, nil, nil, nil, F.reader.title])
        #expect(h.haptics.plays == [.init(event: .activation, strength: .medium)])
    }

    /// 開いている間は、ポインタをその場に止める。クリックは預からない（強く押し込んで開く開き方は無い）
    @Test func startingLocksTheCursorWhileOpen() throws {
        let h = try ControllerHarness()
        h.start()
        #expect(h.keyboard.cursorLock == .automatic)
        #expect(h.keyboard.forcePressHold == nil)
    }

    /// 開いている間に、もう一度4本指でタップすると、何もせずに閉じる
    @Test func tappingWithFourFingersAgainCloses() async throws {
        let h = try ControllerHarness()
        h.start()
        h.open()
        h.summon()
        await h.settle()
        #expect(!h.controller.isBoardOpen)
        #expect(!h.hud.isVisible)
        #expect(!h.keyboard.isSuppressingPointer)
        #expect(h.performer.calls.isEmpty)
        #expect(h.haptics.events == [.activation])
        #expect(h.controller.lastCancellation?.reason == .dismissed)
        // もう一度タップすれば、また開く
        h.summon()
        #expect(h.hud.shown.count == 2)
    }

    /// 4本指を置いて滑らせた（Mission Control など）・長く置いた手では開かない
    @Test func fourFingerSwipesAndRestingHandsDoNotOpen() throws {
        let h = try ControllerHarness()
        h.start()
        h.replaceFingers(with: ControllerHarness.summonFingers)
        h.advance(0.05)
        h.replaceFingers(with: ControllerHarness.summonFingers.mapValues { ($0.x, $0.y + 0.2) })
        h.advance(0.05)
        h.replaceFingers(with: [:])
        #expect(h.hud.shown.isEmpty)

        h.advance(1)
        h.replaceFingers(with: ControllerHarness.summonFingers)
        h.advance(0.8)
        h.replaceFingers(with: [:])
        #expect(h.hud.shown.isEmpty)
    }

    /// ボタンを押し込んだまま（ドラッグの途中）なら開かない
    @Test func aHeldButtonKeepsItClosed() throws {
        let h = try ControllerHarness()
        h.start()
        h.keyboard.isMouseButtonDown = true
        h.summon()
        #expect(h.hud.shown.isEmpty)
        h.keyboard.isMouseButtonDown = false
        h.summon()
        #expect(h.hud.shown.count == 1)
    }

    /// 「このアプリでは Nonet を使わない」アプリが前面なら開かない（試用期間が終わっていても知らせない）
    @Test(arguments: [false, true])
    func aTurnedOffAppKeepsItClosed(trialEnded: Bool) throws {
        let h = try ControllerHarness(trialEnded: trialEnded)
        h.start()
        h.controller.update { _ = $0.setAppMode(.off, for: F.safari) }
        h.summon()
        #expect(h.hud.shown.isEmpty)
        #expect(!h.keyboard.isSuppressingPointer)
        #expect(h.haptics.plays.isEmpty)
        #expect(h.hud.toasts.isEmpty)
    }

    /// 無効・アクセシビリティなし・セキュア入力中は開かない
    @Test func itDoesNotOpenUnlessRunning() throws {
        let disabled = try ControllerHarness(configuration: F.configuration(settings: F.settings { $0.isEnabled = false }))
        disabled.start()
        disabled.summon()
        #expect(disabled.hud.shown.isEmpty)

        let secure = try ControllerHarness()
        secure.start()
        secure.permissions.isSecureInputActive = true
        secure.summon()
        #expect(secure.hud.shown.isEmpty)
        #expect(secure.controller.status == .secureInputActive)
        // パスワード欄から離れたら、すぐに使える
        secure.permissions.isSecureInputActive = false
        secure.summon()
        #expect(secure.hud.shown.count == 1)

        let noPermission = try ControllerHarness()
        noPermission.permissions.isAccessibilityGranted = false
        noPermission.start()
        noPermission.summon()
        #expect(noPermission.hud.shown.isEmpty)
    }

    /// 試用期間が終わっていたら開かない。終わったことと次にすることをトースト1つと rejected の触覚で知らせる（1回のタップで1回）
    @Test func anExpiredTrialShowsOneToastInsteadOfOpening() throws {
        let h = try ControllerHarness(trialEnded: true)
        h.start()
        h.summon()
        h.tap(4)
        #expect(h.hud.shown.isEmpty)
        #expect(!h.keyboard.isSuppressingPointer)
        #expect(h.haptics.events == [.rejected])
        #expect(h.hud.toasts == [ToastModel(
            title: ModelFixtures.text("試用期間が終了しました"),
            detail: ModelFixtures.text("メニューバーの Nonet から購入・登録できます"),
            style: .failure
        )])
        h.summon()
        #expect(h.hud.toasts.count == 2)
    }

    /// Nonet のウィンドウ（設定など）がキーなら開かない。練習モード（初回の案内のウィンドウの上で試す）なら開く
    @Test func aKeyNonetWindowKeepsItClosedExceptForPractice() async throws {
        let h = try ControllerHarness()
        h.start()
        h.frontmost.isOwnWindowKey = true
        h.summon()
        #expect(h.hud.shown.isEmpty)
        #expect(!h.keyboard.isSuppressingPointer)
        h.controller.isPracticeMode = true
        h.run(2)
        await h.settle()
        #expect(h.hud.shown.count == 1)
        #expect(h.hud.shown.first?.isPractice == true)
        #expect(h.performer.calls.isEmpty)
        #expect(h.controller.lastExecution?.cellTitle == F.closeTab.title)
    }

    /// キーを記録している間（設定画面）は開かない。記録を始めたときに開いていたら閉じる
    @Test func recordingKeysKeepsItClosed() throws {
        let h = try ControllerHarness()
        h.start()
        h.open()
        h.controller.isRecordingKeys = true
        #expect(!h.hud.isVisible)
        h.summon()
        #expect(h.hud.shown.count == 1)
        h.controller.isRecordingKeys = false
        h.summon()
        #expect(h.hud.shown.count == 2)
    }

    // MARK: 押す

    /// マスをタップすると、開いたときの前面アプリのページのマスを、そのアプリに向けて実行して閉じる
    @Test func tappingACellRunsItForTheAppThatWasInFront() async throws {
        let h = try ControllerHarness()
        h.start()
        h.open()
        // 開いた後に前面が変わっても、開いたときのアプリのページとアプリに向けて実行する
        h.frontmost.activate(F.notesApp)
        h.touch(on: 2)
        #expect(h.hud.current?.highlightedIndex == 2)
        #expect(h.hud.current?.isPressed == true)
        h.advance(0.08)
        h.lift()
        await h.settle()

        #expect(h.performer.actions == [F.closeTab.action])
        #expect(h.performer.calls.first?.frontmostApp == F.safariApp)
        #expect(!h.hud.isVisible)
        #expect(!h.controller.isBoardOpen)
        #expect(!h.keyboard.isSuppressingPointer)
        #expect(h.haptics.events == [.activation, .execute])
        // HUD から実行したので、成功のトーストは出さない（時間の掛かるマスだけ）
        #expect(h.hud.toasts.isEmpty)
        let record = try #require(h.controller.lastExecution)
        #expect(record.cellTitle == F.closeTab.title)
        #expect(record.profileName == "Safari")
        #expect(record.address == CellAddress(page: 0, index: 2))
        #expect(record.succeeded)
        #expect(h.controller.lastCancellation == nil)
    }

    @Test func theGlobalPagesAreUsedWhenTheFrontAppHasNoProfile() async throws {
        let h = try ControllerHarness(frontmost: F.notesApp)
        h.start()
        h.run(8)
        await h.settle()
        #expect(h.performer.actions == [F.docs.action])
        #expect(h.performer.calls.first?.frontmostApp == F.notesApp)
        #expect(h.controller.lastExecution?.profileName == ModelFixtures.globalName)
        #expect(h.hud.shown.first?.tabs == [HUDPageTab(title: ModelFixtures.globalName)])
    }

    /// 空きマスをタップしても何も実行せず、開いたまま（受け付けなかった触覚）。そのまま別のマスをタップできる
    @Test func tappingAnEmptyCellKeepsTheBoardOpen() async throws {
        let h = try ControllerHarness()
        h.start()
        h.run(1)
        await h.settle()
        #expect(h.performer.calls.isEmpty)
        #expect(h.haptics.events == [.activation, .rejected])
        #expect(h.hud.isVisible)
        #expect(h.controller.lastCancellation == nil)
        h.tap(2)
        await h.settle()
        #expect(h.performer.actions == [F.closeTab.action])
        #expect(!h.hud.isVisible)
    }

    /// 滑らせると光るマスがついてくるが、離しても実行しない。滑らせた先で押し込めば（クリック）実行する
    @Test func slidingOnlyMovesTheHighlightAndAClickRuns() async throws {
        let h = try ControllerHarness()
        h.start()
        h.open()
        h.touch(on: 4)
        h.advance(0.1)
        h.touch(on: 2)
        #expect(h.hud.current?.highlightedIndex == 2)
        #expect(h.hud.current?.isPressed == false)
        #expect(h.haptics.events == [.activation, .boundary])
        h.advance(0.1)
        h.lift()
        await h.settle()
        #expect(h.performer.calls.isEmpty)
        #expect(h.hud.isVisible)
        #expect(h.hud.current?.highlightedIndex == nil)

        h.touch(on: 4)
        h.advance(0.1)
        h.touch(on: 2)
        h.click()
        await h.settle()
        #expect(h.performer.actions == [F.closeTab.action])
        #expect(!h.hud.isVisible)
        // 押し込んだ指を離しても、もう何も起きない
        h.lift()
        await h.settle()
        #expect(h.performer.actions == [F.closeTab.action])
    }

    /// 閉じている間のクリックは、ふつうのクリック（キーボードモニターは開いている間だけ知らせる）
    @Test func clicksOutsideASessionAreNotOurs() throws {
        let h = try ControllerHarness()
        h.start()
        h.touch(on: 2)
        h.click()
        #expect(h.keyboard.suppressionAfterEvent.isEmpty)
        #expect(h.hud.shown.isEmpty)
    }

    /// トラックパッドの続きが来なくなって離れたことにしたフレーム（切断・スリープ明け）では、置いていたマスを実行せずに閉じる
    @Test func aSynthesizedLiftClosesWithoutRunning() async throws {
        let h = try ControllerHarness()
        h.start()
        h.open()
        h.touch(on: 2)
        h.advance(0.3)
        #expect(h.hud.current?.highlightedIndex == 2)
        h.synthesizedLift()
        await h.settle()
        #expect(h.performer.calls.isEmpty)
        #expect(!h.hud.isVisible)
        #expect(!h.keyboard.isSuppressingPointer)
        #expect(!h.haptics.events.contains(.execute))

        // 次は、いつもどおり開いて実行できる
        h.run(2)
        await h.settle()
        #expect(h.performer.actions == [F.closeTab.action])
    }

    /// 開いている間にキーを押したら、何も実行せずに閉じる（触覚も鳴らさない）
    @Test func aKeyClosesWithoutRunning() async throws {
        let h = try ControllerHarness()
        h.start()
        h.open()
        h.touch(on: 2)
        h.advance(0.3)
        h.pressKey()
        #expect(!h.hud.isVisible)
        #expect(!h.keyboard.isSuppressingPointer)
        h.lift()
        await h.settle()
        #expect(h.performer.calls.isEmpty)
        #expect(h.haptics.events == [.activation])
        #expect(h.controller.lastCancellation?.reason == .interrupted)
        // 開いていない間のキーは何もしない
        h.pressKey()
        #expect(h.keyboard.suppressionAfterEvent == [false])
    }

    // MARK: ページ

    /// 2本指を左へ滑らせると次のページ。前面のアプリのページの後ろにグローバルのページが続き、最後の次は最初に戻る
    @Test func twoFingerSwipesTurnThroughEveryPage() async throws {
        let h = try ControllerHarness()
        h.start()
        h.open()
        h.nextPage()
        #expect(h.hud.current?.pageIndex == 1)
        #expect(h.hud.current?.lastTurn == .right)
        #expect(h.hud.current?.cells.first??.title == F.reload.title)
        h.nextPage()
        #expect(h.hud.current?.pageIndex == 2)
        #expect(h.hud.current?.title == ModelFixtures.globalName)
        h.nextPage()
        #expect(h.hud.current?.pageIndex == 0)
        h.previousPage()
        #expect(h.hud.current?.pageIndex == 2)
        #expect(h.hud.current?.lastTurn == .left)
        #expect(h.haptics.events.filter { $0 == .pageChange }.count == 4)
        #expect(h.hud.isVisible)

        h.tap(8)
        await h.settle()
        #expect(h.performer.actions == [F.docs.action])
        // 記録はプロファイル内での位置
        #expect(h.controller.lastExecution?.profileName == ModelFixtures.globalName)
        #expect(h.controller.lastExecution?.address == CellAddress(page: 0, index: 8))
    }

    /// 開くたびに、最初のページから
    @Test func everyOpeningStartsOnTheFirstPage() throws {
        let h = try ControllerHarness()
        h.start()
        h.open()
        h.nextPage()
        h.summon()
        h.summon()
        #expect(h.hud.current?.pageIndex == 0)
    }

    /// 開いている間に設定が変わっても、開いたときのページを使い続ける
    @Test func theSessionKeepsThePagesItStartedWith() async throws {
        let h = try ControllerHarness()
        h.start()
        h.open()
        let safariID = try h.profileID(F.safari)
        h.controller.update { configuration in
            configuration.updateProfile(id: safariID) { $0.pages[0].cells[2] = nil }
        }
        h.tap(2)
        await h.settle()
        #expect(h.performer.actions == [F.closeTab.action])
    }

    // MARK: 時間

    /// 触れないまま idleTimeout（12 秒）が過ぎたら、何もせずに閉じる
    @Test func anUntouchedBoardCloses() async throws {
        let h = try ControllerHarness()
        h.start()
        h.open()
        h.advance(SessionConfiguration.defaultIdleTimeout - 1)
        #expect(h.hud.isVisible)
        h.advance(1)
        #expect(!h.hud.isVisible)
        #expect(!h.keyboard.isSuppressingPointer)
        await h.settle()
        #expect(h.performer.calls.isEmpty)
        #expect(h.controller.lastCancellation?.reason == .timeout)
        // タイマーは確かめ直しの1つだけ
        #expect(h.scheduler.pending.map(\.delay) == [NonetController.pollInterval])
    }

    /// 指が離れたフレームを取りこぼしても、maxDuration（60 秒）で閉じる
    @Test func aSessionThatOutlastsTheLimitEnds() async throws {
        let h = try ControllerHarness()
        h.start()
        h.open()
        h.touch(on: 2)
        h.advance(SessionConfiguration.defaultMaxDuration)
        #expect(!h.hud.isVisible)
        #expect(!h.keyboard.isSuppressingPointer)
        h.lift()
        await h.settle()
        #expect(h.performer.calls.isEmpty)
    }

    /// 練習中（初回の案内）は、案内を読みながら試せるように、触れないまま閉じるまでが長い
    @Test func practiceKeepsTheBoardOpenLonger() throws {
        let h = try ControllerHarness()
        h.start()
        h.controller.isPracticeMode = true
        h.open()
        h.advance(SessionConfiguration.defaultIdleTimeout + 5)
        #expect(h.hud.isVisible)
        h.advance(ControllerSession.practiceIdleTimeout)
        #expect(!h.hud.isVisible)
    }

    /// タップして閉じたら、遅れて届くクリック（タップでクリック）を捨ててもらう
    @Test func closingByTappingDropsLateClicks() async throws {
        let h = try ControllerHarness()
        h.start()
        h.run(2)
        await h.settle()
        #expect(h.keyboard.lateClickGraces == [true])
    }

    // MARK: 確かめてから実行するマス

    /// 確かめるマスは、1回目のタップでは実行せず（確かめ待ちを見せる）、もう一度タップすると実行する
    @Test func aConfirmCellRunsOnTheSecondTap() async throws {
        var configuration = F.configuration()
        configuration.profiles[1].pages[0].cells[2]?.requiresHold = true
        let h = try ControllerHarness(configuration: configuration)
        h.start()
        h.run(2)
        await h.settle()
        #expect(h.performer.calls.isEmpty)
        #expect(h.hud.isVisible)
        #expect(h.hud.current?.armedIndex == 2)
        #expect(h.hud.current?.cells[2]?.requiresHold == true)
        #expect(h.haptics.events == [.activation, .holdReady])

        h.tap(2)
        await h.settle()
        #expect(h.performer.actions == [F.closeTab.action])
        #expect(!h.hud.isVisible)
    }

    // MARK: 試用期間・練習モード・Nonet のウィンドウ

    /// ボードを閉じたら（60 秒に1回まで）表示用のライセンスを新しくする（開いている間は読み書きしない）。ライセンスがあれば数えない
    @Test func closingRefreshesTheLicenseAtMostOncePerInterval() async throws {
        let h = try ControllerHarness()
        h.start()
        let writes = h.licenseStorage.trialWrites
        h.run(2)
        h.advance(0)
        #expect(h.licenseStorage.trialWrites == writes + 1)
        h.run(2)
        h.advance(0)
        #expect(h.licenseStorage.trialWrites == writes + 1)
        h.advance(NonetController.licenseRefreshInterval)
        h.run(2)
        h.advance(0)
        #expect(h.licenseStorage.trialWrites == writes + 2)

        let licensed = try ControllerHarness(licensed: true)
        licensed.start()
        let licensedWrites = licensed.licenseStorage.trialWrites
        licensed.run(2)
        licensed.advance(0)
        #expect(licensed.licenseStorage.trialWrites == licensedWrites)
    }

    /// 設定などの Nonet のウィンドウが前面だと開かない。何も知らせないと壊れて見えるので、起動してから1回だけトーストで知らせる
    @Test func aNonetWindowInFrontExplainsItselfOnce() throws {
        let h = try ControllerHarness()
        h.frontmost.isOwnWindowKey = true
        h.start()
        h.summon()
        #expect(h.hud.shown.isEmpty)
        #expect(!h.keyboard.isSuppressingPointer)
        #expect(h.hud.toasts == [ControllerPresentation.ownWindowToast])
        h.advance(0.3)
        // 2回目からは知らせない
        h.summon()
        #expect(h.hud.toasts.count == 1)
        h.advance(0.3)
        // 別のアプリが前面になれば、ふつうに開く
        h.frontmost.isOwnWindowKey = false
        h.summon()
        #expect(h.hud.shown.count == 1)
    }

    /// 練習モードでは実行せず、lastExecution に記録だけする（recentExecutions には入れない）
    @Test func practiceModeRecordsWithoutPerforming() async throws {
        let h = try ControllerHarness()
        h.start()
        h.controller.isPracticeMode = true
        h.run(2)
        await h.settle()
        #expect(h.performer.calls.isEmpty)
        #expect(h.haptics.events.contains(.execute))
        #expect(h.controller.lastExecution?.cellTitle == F.closeTab.title)
        #expect(h.controller.recentExecutions.isEmpty)
        // 開いて、何もせずに閉じたことも記録する（練習の課題）
        h.summon()
        #expect(h.controller.isBoardOpen)
        h.summon()
        #expect(h.controller.lastCancellation?.reason == .dismissed)
    }

    /// 開いている間に Nonet のウィンドウがキーになったら、前面アプリに働きかけるマスは実行しない（アプリを開く・URL は実行する）
    @Test func buttonsForTheFrontAppDoNotRunIfANonetWindowBecomesKey() async throws {
        let h = try ControllerHarness()
        h.start()
        h.open()
        h.frontmost.isOwnWindowKey = true
        h.tap(2)
        await h.settle()
        #expect(h.performer.calls.isEmpty)
        #expect(h.haptics.events.last == .rejected)
        let record = try #require(h.controller.lastExecution)
        #expect(!record.succeeded)
        #expect(h.hud.toasts.last?.style == .failure)

        let global = try ControllerHarness(frontmost: F.notesApp)
        global.start()
        global.open()
        global.frontmost.isOwnWindowKey = true
        global.tap(8)
        await global.settle()
        #expect(global.performer.actions == [F.docs.action])
    }

    // MARK: 結果と失敗

    @Test func aiOutputGoesToTheResultPanel() async throws {
        let h = try ControllerHarness()
        h.performer.output = { $0 == F.summarize.action ? "要約の結果" : nil }
        h.start()
        h.run(4)
        await h.settle()
        #expect(h.hud.results == [ResultModel(title: F.summarize.title, text: "要約の結果", icon: F.summarize.icon)])
    }

    @Test func failuresAlwaysShowAFailureToast() async throws {
        let h = try ControllerHarness(configuration: F.configuration())
        h.performer.failure = { $0 == F.closeTab.action ? NonetError.actionFailed("だめでした") : nil }
        h.start()
        h.run(2)
        await h.settle()
        #expect(h.hud.toasts == [ToastModel(
            title: failureTitle(F.closeTab, profile: "Safari", index: 2, pages: 2),
            detail: "だめでした",
            icon: F.closeTab.icon,
            style: .failure
        )])
        #expect(h.controller.lastExecution?.succeeded == false)
    }

    @Test func hapticsUseTheConfiguredStrengthAndCanBeTurnedOff() async throws {
        let strong = try ControllerHarness(configuration: F.configuration(settings: F.settings { $0.haptics = .strong }))
        strong.start()
        strong.run(2)
        await strong.settle()
        #expect(strong.haptics.plays.allSatisfy { $0.strength == .strong })
        #expect(strong.haptics.events == [.activation, .execute])

        let off = try ControllerHarness(configuration: F.configuration(settings: F.settings { $0.haptics = .off }))
        off.start()
        off.run(2)
        await off.settle()
        #expect(off.haptics.plays.isEmpty)
        #expect(off.performer.actions == [F.closeTab.action])
    }
}
