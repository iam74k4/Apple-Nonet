// 担当: ui-shell
import AppKit
import Foundation
import NonetCore
@testable import NonetUI
import Testing

@Suite("初回起動")
@MainActor
struct ShellOnboardingTests {
    nonisolated static let installed: Set<String> = [
        ShellFixtures.xcode, ShellFixtures.safari, ShellFixtures.finder, "com.figma.Desktop", "com.apple.Terminal",
    ]

    /// 時計を差し替えたモデル
    final class Clock {
        var now = ShellControllerHarness.now
    }

    /// 読み上げと、少し後に行うことを、テストから見られるようにしたもの
    final class Recorder {
        var announcements: [String] = []
        var scheduled: [(delay: TimeInterval, action: @MainActor () -> Void)] = []

        @MainActor
        func runScheduled() {
            let actions = scheduled
            scheduled = []
            for item in actions {
                item.action()
            }
        }
    }

    static func make(
        installed: Set<String> = installed,
        granted: Bool = true,
        clock: Clock = Clock(),
        license: LicenseManager? = nil,
        frontmost: RunningAppInfo? = nil,
        recorder: Recorder = Recorder()
    ) -> (OnboardingModel, ShellControllerHarness) {
        let harness = ShellControllerHarness(installed: installed, accessibilityGranted: granted, license: license)
        harness.frontmost.current = frontmost
        harness.controller.start()
        let model = OnboardingModel(
            controller: harness.controller,
            license: harness.license,
            permissions: harness.permissions,
            frontmostApp: harness.frontmost,
            touchSource: harness.touchSource,
            loginItem: harness.loginItem,
            now: { clock.now }
        )
        model.announce = { recorder.announcements.append($0) }
        model.scheduleAfter = { delay, action in recorder.scheduled.append((delay, action)) }
        return (model, harness)
    }

    /// 練習の画面まで進める
    static func enterPractice(_ model: OnboardingModel) {
        model.next()
    }

    /// 開いて目標のボタンをタップした記録（1つ目の課題）
    static func runRecord(_ model: OnboardingModel, date: Date) throws -> ExecutionRecord {
        let target = try #require(model.practicePage).runTarget
        return ShellFixtures.record(index: target.index, date: date, title: target.title)
    }

    // MARK: - アクセシビリティ

    @Test("許可されたら自動で「試してみる」へ進み、コントローラーに知らせる")
    func autoAdvanceOnPermission() {
        let (model, harness) = Self.make(granted: false)
        #expect(model.step == .welcome)
        #expect(!model.isAccessibilityGranted)
        #expect(harness.controller.status == .needsAccessibility)

        model.pollPermission()
        #expect(model.step == .welcome)

        harness.permissions.isAccessibilityGranted = true
        model.pollPermission()
        #expect(model.isAccessibilityGranted)
        #expect(model.step == .practice)
        #expect(harness.controller.status == .running)
    }

    @Test("最初の画面以外で許可されても、画面は動かさない")
    func permissionLaterDoesNotJump() {
        let (model, harness) = Self.make(granted: false)
        model.next()
        #expect(model.step == .practice)
        #expect(model.practiceBlocker == .needsAccessibility)
        #expect(model.practiceBlocker?.message == L10n.ui("アクセシビリティが許可されていないため、まだ試せません"))
        harness.permissions.isAccessibilityGranted = true
        model.pollPermission()
        #expect(model.step == .practice)
        #expect(model.practiceBlocker == nil)
    }

    @Test("練習の画面のまま開いていても、メニューの「アクセシビリティを許可…」では許可の画面に戻す")
    func reopeningForPermissionGoesBackToTheFirstStep() {
        let (model, harness) = Self.make(granted: false)
        model.next()
        #expect(model.step == .practice)
        model.reopen(for: .guide)
        #expect(model.step == .practice)
        model.reopen(for: .permission(remindsAtLaunch: false))
        #expect(model.step == .welcome)
        #expect(model.purpose == .permission(remindsAtLaunch: false))

        // 起動したときの案内（「今後表示しない」を出す）として開いていたら、それは消さない
        let (reminding, _) = Self.make(granted: false)
        reminding.purpose = .permission(remindsAtLaunch: true)
        reminding.next()
        reminding.reopen(for: .permission(remindsAtLaunch: false))
        #expect(reminding.step == .welcome)
        #expect(reminding.purpose == .permission(remindsAtLaunch: true))

        // もう許可されていれば、練習の画面のまま
        model.next()
        harness.permissions.isAccessibilityGranted = true
        model.reopen(for: .permission(remindsAtLaunch: false))
        #expect(model.step == .practice)
    }

    @Test("最初から許可されていれば待たずに次へ進める（自動では進まない）")
    func alreadyGranted() {
        let (model, _) = Self.make(granted: true)
        #expect(model.isAccessibilityGranted)
        model.pollPermission()
        #expect(model.step == .welcome)
        model.next()
        #expect(model.step == .practice)
    }

    @Test("許可を取り消されたら表示を戻す")
    func permissionRevoked() {
        let (model, harness) = Self.make(granted: true)
        harness.permissions.isAccessibilityGranted = false
        model.pollPermission()
        #expect(!model.isAccessibilityGranted)
        #expect(harness.controller.status == .needsAccessibility)
    }

    @Test("許可されたときだけ true を返す（ウィンドウを前に出す合図）")
    func pollPermissionReportsGrant() {
        let (model, harness) = Self.make(granted: false)
        #expect(!model.pollPermission())
        harness.permissions.isAccessibilityGranted = true
        #expect(model.pollPermission())
        #expect(!model.pollPermission())
        harness.permissions.isAccessibilityGranted = false
        #expect(!model.pollPermission())
    }

    @Test("許可されたら、システム設定の後ろに隠れた案内のウィンドウを前に出す（どの画面でも）")
    func raisesWindowWhenGranted() {
        let harness = ShellControllerHarness(installed: Self.installed, accessibilityGranted: false)
        harness.controller.start()
        let window = OnboardingWindowController(controller: harness.controller, services: harness.services) {}
        var raised = 0
        window.raiseWindow = { raised += 1 }
        window.checkPermission()
        #expect(raised == 0)
        harness.permissions.isAccessibilityGranted = true
        window.checkPermission()
        #expect(raised == 1)
        #expect(window.model.step == .practice)
        window.checkPermission()
        #expect(raised == 1)

        // 練習の画面で「システム設定を開く」から許可したときも
        harness.permissions.isAccessibilityGranted = false
        window.checkPermission()
        harness.permissions.isAccessibilityGranted = true
        window.checkPermission()
        #expect(raised == 2)
        #expect(window.model.step == .practice)
        window.windowDidClose()
    }

    @Test("「システム設定を開く」: 1回目は macOS の確認だけ（確認に移ればシステム設定は開かない）。2回目からはシステム設定だけ")
    func requestAccessibility() {
        let recorder = Recorder()
        let (model, harness) = Self.make(granted: false, recorder: recorder)
        model.requestAccessibility()
        #expect(harness.permissions.requestCount == 1)
        #expect(harness.permissions.openSettingsCount == 0)
        // macOS の確認が前に出て、案内のウィンドウはキーでなくなった
        model.setWindowKey(false)
        #expect(recorder.scheduled.map(\.delay) == [OnboardingModel.promptFallbackDelay])
        recorder.runScheduled()
        #expect(harness.permissions.openSettingsCount == 0)

        model.setWindowKey(true)
        model.requestAccessibility()
        #expect(harness.permissions.requestCount == 1)
        #expect(harness.permissions.openSettingsCount == 1)
        #expect(recorder.scheduled.isEmpty)
    }

    @Test("前に確認を出したことがあって macOS が確認を出さなければ（ウィンドウがキーのまま）、少し後にシステム設定だけを開く")
    func requestAccessibilityFallsBackToSettings() {
        let recorder = Recorder()
        let (model, harness) = Self.make(granted: false, recorder: recorder)
        model.requestAccessibility()
        #expect(harness.permissions.openSettingsCount == 0)
        recorder.runScheduled()
        #expect(harness.permissions.requestCount == 1)
        #expect(harness.permissions.openSettingsCount == 1)

        // その間に許可されていれば開かない
        let (granted, grantedHarness) = Self.make(granted: false, recorder: recorder)
        granted.requestAccessibility()
        grantedHarness.permissions.isAccessibilityGranted = true
        recorder.runScheduled()
        #expect(grantedHarness.permissions.openSettingsCount == 0)
    }

    @Test("許可されたら VoiceOver に知らせる（最初の画面では次へ進むことも）")
    func announcesPermission() {
        let recorder = Recorder()
        let (model, harness) = Self.make(granted: false, recorder: recorder)
        harness.permissions.isAccessibilityGranted = true
        model.pollPermission()
        #expect(recorder.announcements == [L10n.ui("アクセシビリティが許可されました。次へ進みます。")])

        harness.permissions.isAccessibilityGranted = false
        model.pollPermission()
        harness.permissions.isAccessibilityGranted = true
        model.pollPermission()
        #expect(model.step == .practice)
        #expect(recorder.announcements.last == L10n.ui("アクセシビリティが許可されました"))
    }

    @Test("トラックパッドが無ければ最初の画面で知らせ、「もう一度確かめる」で探し直す。許可を待つ間も探し直す")
    func welcomeTrackpadCheck() {
        let harness = ShellControllerHarness(installed: Self.installed, accessibilityGranted: false)
        harness.touchSource.isAvailable = false
        harness.controller.start()
        let model = OnboardingModel(
            controller: harness.controller,
            permissions: harness.permissions,
            touchSource: harness.touchSource
        )
        #expect(model.isTrackpadMissing)
        #expect(OnboardingModel.noTrackpadMessage
            == L10n.ui("トラックパッドが見つかりません。Magic Trackpad の電源を入れてつなぐと、自動で見つけます（10秒ほど）。"))
        model.recheckTrackpad()
        #expect(model.isTrackpadMissing)
        harness.touchSource.isAvailable = true
        model.recheckTrackpad()
        #expect(!model.isTrackpadMissing)

        harness.touchSource.isAvailable = false
        model.recheckTrackpad()
        harness.touchSource.isAvailable = true
        model.pollPermission()
        #expect(!model.isTrackpadMissing)

        // touchSource を渡さなければ確かめない
        let unchecked = OnboardingModel(controller: harness.controller, permissions: harness.permissions)
        #expect(!unchecked.isTrackpadMissing)
    }

    @Test("ようこその説明は、4本指のタップで開くことを言う")
    func welcomeSubtitleSaysHowToOpen() {
        #expect(ShellText.tagline == L10n.ui("トラックパッドを4本指でタップすると、アプリごとに変わるボタンのボードが開きます"))
    }

    @Test("許可せずに先へ進める")
    func continueWithoutPermission() {
        let (model, _) = Self.make(granted: false)
        model.next()
        #expect(model.step == .practice)
    }

    // MARK: - プロファイル

    @Test("案内はプロファイルを作り直さない（起動時に入れたプリセットのまま）。ウィンドウを閉じても残る")
    func guideKeepsProfiles() throws {
        let harness = ShellControllerHarness(installed: Self.installed)
        harness.controller.start()
        #expect(harness.controller.isFirstLaunch)
        let before = harness.controller.configuration
        #expect(before.appProfile(forBundleID: ShellFixtures.xcode) != nil)
        #expect(before.appProfile(forBundleID: ShellFixtures.safari) != nil)
        var finished = 0
        let window = OnboardingWindowController(controller: harness.controller, services: harness.services) {
            finished += 1
        }
        window.handBackActivation = {}
        window.model.next()
        #expect(harness.controller.configuration == before)
        window.windowDidClose()
        #expect(finished == 1)
        #expect(!harness.controller.isPracticeMode)
        #expect(harness.controller.configuration == before)

        // 設定で編集してから開き直しても、編集はそのまま
        let customID = try Self.editProfilesInSettings(harness)
        let edited = harness.controller.configuration
        let second = OnboardingWindowController(controller: harness.controller, services: harness.services) {}
        second.handBackActivation = {}
        second.model.next()
        second.windowDidClose()
        try Self.expectEditsSurvived(harness.controller.configuration, edited: edited, customID: customID)
        #expect(harness.controller.configuration.appProfile(forBundleID: ShellFixtures.safari) == nil)
        harness.flushSaves()
        let saved = try #require(try ConfigurationStore(directory: harness.directory).load())
        try Self.expectEditsSurvived(saved, edited: edited, customID: customID)
    }

    @Test("あるプロファイルの探し方は addAppProfile と同じ（大文字小文字・前後の空白を区別しない、無効も含む）")
    func profileLookupMatchesConfiguration() throws {
        let (_, harness) = Self.make()
        let xcodeID = try #require(harness.controller.configuration.appProfile(forBundleID: ShellFixtures.xcode)?.id)
        harness.controller.update { $0.updateProfile(id: xcodeID) { $0.isEnabled = false } }
        let profiles = harness.controller.configuration.profiles
        #expect(OnboardingModel.profile(forBundleID: " COM.apple.dt.xcode\n", in: profiles)?.id == xcodeID)
        #expect(OnboardingModel.profile(forBundleID: "", in: profiles) == nil)
        #expect(OnboardingModel.profile(forBundleID: "com.example.none", in: profiles) == nil)
        var configuration = harness.controller.configuration
        #expect(configuration.addAppProfile(for: AppReference(bundleID: " COM.apple.dt.xcode\n", name: "Xcode"), preset: nil) == xcodeID)
    }

    /// 設定画面での編集の代わり。自分のアプリのプロファイルを作り、Xcode とグローバルのマスを変え、Safari を消す
    static func editProfilesInSettings(_ harness: ShellControllerHarness) throws -> UUID {
        let configuration = harness.controller.configuration
        let xcodeID = try #require(configuration.appProfile(forBundleID: ShellFixtures.xcode)?.id)
        let safariID = try #require(configuration.appProfile(forBundleID: ShellFixtures.safari)?.id)
        var customID: UUID?
        harness.controller.update { configuration in
            let id = configuration.addAppProfile(for: AppReference(bundleID: "com.example.Custom", name: "Custom"), preset: nil)
            customID = id
            let custom = Cell(title: "自分のマス", icon: .symbol("star"), action: .openURL(URLAction(url: "https://example.com")))
            configuration.setCell(custom, at: CellAddress(page: 0, index: 4), profileID: id)
            configuration.setCell(nil, at: CellAddress(page: 0, index: 0), profileID: xcodeID)
            let launcher = Cell(title: "ランチャーのマス", icon: .symbol("bolt"), action: .openURL(URLAction(url: "https://example.org")))
            configuration.setCell(launcher, at: CellAddress(page: 0, index: 8), profileID: configuration.globalProfile.id)
            configuration.removeProfile(id: safariID)
        }
        return try #require(customID)
    }

    static func expectEditsSurvived(_ configuration: NonetConfiguration, edited: NonetConfiguration, customID: UUID) throws {
        let custom = try #require(configuration.appProfile(forBundleID: "com.example.Custom"))
        #expect(custom.id == customID)
        #expect(custom == edited.profile(id: customID))
        #expect(custom.pages[0].cells[4]?.title == "自分のマス")
        let xcode = configuration.appProfile(forBundleID: ShellFixtures.xcode)
        #expect(xcode != nil)
        #expect(xcode == edited.appProfile(forBundleID: ShellFixtures.xcode))
        #expect(xcode?.pages[0].cells[0] == nil)
        #expect(configuration.globalProfile == edited.globalProfile)
        #expect(configuration.globalProfile.pages[0].cells[8]?.title == "ランチャーのマス")
    }

    // MARK: - 練習

    @Test("練習の画面の間だけ練習モード。どの離れ方でも必ず戻す")
    func practiceModeLifecycle() {
        let (model, harness) = Self.make()
        #expect(!harness.controller.isPracticeMode)
        Self.enterPractice(model)
        #expect(model.step == .practice)
        #expect(harness.controller.isPracticeMode)

        model.back()
        #expect(model.step == .welcome)
        #expect(!harness.controller.isPracticeMode)

        model.next()
        #expect(harness.controller.isPracticeMode)
        // 練習が最後の画面（「次へ」では動かない）
        model.next()
        #expect(model.step == .practice)
        #expect(harness.controller.isPracticeMode)
        model.close()
        #expect(!harness.controller.isPracticeMode)
    }

    @Test("ウィンドウが隠れている間は練習モードにせず、その間の実行は数えない")
    func practiceFollowsWindowVisibility() throws {
        let clock = Clock()
        let (model, harness) = Self.make(clock: clock)
        Self.enterPractice(model)
        #expect(harness.controller.isPracticeMode)

        model.setWindowVisible(false)
        #expect(!harness.controller.isPracticeMode)
        // 隠れている間の実行は本物なので練習に数えない
        model.handleExecution(try Self.runRecord(model, date: clock.now.addingTimeInterval(1)))
        #expect(model.practice == .run)

        clock.now = clock.now.addingTimeInterval(10)
        model.setWindowVisible(true)
        #expect(harness.controller.isPracticeMode)
        // 見えるようになる前の記録も数えない
        model.handleExecution(try Self.runRecord(model, date: clock.now.addingTimeInterval(-2)))
        #expect(model.practice == .run)
        model.handleExecution(try Self.runRecord(model, date: clock.now.addingTimeInterval(1)))
        #expect(model.practice == .cancel)
    }

    @Test("隠れたまま練習の画面に入っても練習モードにしない。ほかの画面では見え方で練習モードを変えない")
    func hiddenWindowEntersPractice() {
        let (model, harness) = Self.make()
        model.setWindowVisible(false)
        #expect(!harness.controller.isPracticeMode)
        Self.enterPractice(model)
        #expect(model.step == .practice)
        #expect(!harness.controller.isPracticeMode)
        model.setWindowVisible(true)
        #expect(harness.controller.isPracticeMode)
        model.back()
        model.setWindowVisible(false)
        model.setWindowVisible(true)
        #expect(!harness.controller.isPracticeMode)
    }

    @Test("見えていても、ほかのアプリを使っている（キーでない）間は練習モードにせず、その間の実行は数えない")
    func practiceRequiresKeyWindow() throws {
        let clock = Clock()
        let (model, harness) = Self.make(clock: clock)
        Self.enterPractice(model)
        #expect(harness.controller.isPracticeMode)

        // Safari に切り替えた。ウィンドウの一部はまだ見えている
        model.setWindowKey(false)
        #expect(model.isWindowVisible)
        #expect(!model.isWindowAttended)
        #expect(!harness.controller.isPracticeMode)
        // その間に目標のマスを実行したのは本物なので、練習の成功にしない
        model.handleExecution(try Self.runRecord(model, date: clock.now.addingTimeInterval(1)))
        #expect(model.practice == .run)

        clock.now = clock.now.addingTimeInterval(10)
        model.setWindowKey(true)
        #expect(harness.controller.isPracticeMode)
        // 戻る前の記録は数えない
        model.handleExecution(try Self.runRecord(model, date: clock.now.addingTimeInterval(-2)))
        #expect(model.practice == .run)
        model.handleExecution(try Self.runRecord(model, date: clock.now.addingTimeInterval(1)))
        #expect(model.practice == .cancel)
    }

    @Test("キーでないまま練習の画面に入っても練習モードにしない。見えていてキーのときだけ練習モード")
    func practiceNeedsVisibleAndKey() {
        let (model, harness) = Self.make()
        model.setWindowKey(false)
        Self.enterPractice(model)
        #expect(model.step == .practice)
        #expect(!harness.controller.isPracticeMode)

        model.setWindowVisible(false)
        model.setWindowKey(true)
        #expect(!harness.controller.isPracticeMode)
        model.setWindowVisible(true)
        #expect(harness.controller.isPracticeMode)
        model.setWindowKey(true)
        #expect(harness.controller.isPracticeMode)

        // ほかの画面では、キーかどうかで練習モードを変えない
        model.back()
        model.setWindowKey(false)
        model.setWindowKey(true)
        #expect(!harness.controller.isPracticeMode)
    }

    @Test("ウィンドウを閉じたら、練習の画面でなくても練習モードを戻す")
    func closeResetsPractice() {
        let (model, harness) = Self.make()
        harness.controller.isPracticeMode = true
        model.close()
        #expect(!harness.controller.isPracticeMode)
    }

    @Test("練習の目標は、HUD に出る前面のアプリのプロファイルの本物のボタン（中央から）")
    func practiceTargetsComeFromTheFrontApp() throws {
        let (model, harness) = Self.make(frontmost: ShellFixtures.running(ShellFixtures.xcode, name: "Xcode"))
        Self.enterPractice(model)
        let xcode = try #require(harness.controller.configuration.appProfile(forBundleID: ShellFixtures.xcode))
        let page = try #require(model.practicePage)
        #expect(page.profileName == xcode.name)
        #expect(page.titles == xcode.pages[0].cells.map { $0?.title })
        #expect(page.runTarget.title == xcode.pages[0].cells[page.runTarget.index]?.title)
        // 図の並びと位置の呼び方は、そのページのボタンの数に合わせる
        #expect(page.layout == xcode.pages[0].layout)
        #expect(page.runTarget.layout == page.layout)

        // 前面のアプリが変われば、そのアプリのページで案内する（プロファイルが無ければグローバル）
        harness.frontmost.current = ShellFixtures.running("com.example.none", name: "None")
        #expect(model.practicePage?.profileName == harness.controller.configuration.globalProfile.name)
        // 前面のアプリが分からなければグローバル
        let (global, globalHarness) = Self.make()
        #expect(global.practicePage?.profileName == globalHarness.controller.configuration.globalProfile.name)
    }

    @Test("目標のボタンの選び方: 中身のあるマスから。トラックパッドの真ん中に近い順（中央、上下左右、四隅）。同じ近さなら番号の若いほう", arguments: [
        ([0, 2, 6], 0),
        ([0, 4], 4),
        ([8], 8),
        ([1, 3, 7], 1),
        ([2, 5], 5),
        ([4, 1], 4),
        ([3, 7, 8], 3),
        ([6, 8], 6),
    ])
    func practiceTargetChoice(occupied: [Int], run: Int) throws {
        let cells: [Cell?] = (0..<Page.cellCount).map { index in
            occupied.contains(index) ? Cell(title: "マス\(index)", icon: .symbol("star"), action: .openURL(URLAction(url: "example.com"))) : nil
        }
        let page = try #require(OnboardingPracticePage(ResolvedPage(profileID: UUID(), profileName: "P", pageIndex: 0, cells: cells)))
        #expect(page.runTarget == OnboardingPracticeTarget(index: run, title: "マス\(run)"))
        #expect(page.titles.compactMap { $0 }.count == occupied.count)
    }

    @Test("選ぶ順は、どの数のページでも、升目の真ん中に近いボタンから（9 なら中央が最初）")
    func practiceRunPreference() {
        #expect(OnboardingPracticePage.runPreference(for: .nine) == [4, 1, 3, 5, 7, 0, 2, 6, 8])
        // 2×2 は、どれも同じ近さなので番号の順
        #expect(OnboardingPracticePage.runPreference(for: .four) == [0, 1, 2, 3])
        #expect(OnboardingPracticePage.runPreference(for: .six) == [1, 4, 0, 2, 3, 5])
        #expect(OnboardingPracticePage.runPreference(for: .eight) == [1, 2, 5, 6, 0, 3, 4, 7])
        #expect(OnboardingPracticePage.runPreference(for: .twelve) == [5, 6, 1, 2, 9, 10, 4, 7, 0, 3, 8, 11])
        // どのボタンも1回ずつ出る
        for layout in PageLayout.allCases {
            #expect(OnboardingPracticePage.runPreference(for: layout).sorted() == Array(0..<layout.slotCount))
        }
    }

    @Test("9 以外の数のページでも、そのページの升目で選び、位置の呼び方もその升目に合わせる")
    func practiceTargetOnOtherLayouts() throws {
        // 4×2 の左上と、上の段の左から3番目。真ん中に近いのは後のほう
        let cells: [Cell?] = (0..<PageLayout.eight.slotCount).map { index in
            [0, 2].contains(index) ? Cell(title: "マス\(index)", icon: .symbol("star"), action: .openURL(URLAction(url: "example.com"))) : nil
        }
        let page = try #require(OnboardingPracticePage(
            ResolvedPage(profileID: UUID(), profileName: "P", pageIndex: 0, cells: cells, layout: .eight)
        ))
        #expect(page.layout == .eight)
        #expect(page.titles.count == PageLayout.eight.slotCount)
        #expect(page.runTarget == OnboardingPracticeTarget(index: 2, title: "マス2", layout: .eight))
        #expect(page.runTarget.positionName == HUDAnnouncement.positionName(2, layout: .eight))
    }

    /// もう一度タップして確かめるマス（Cell.requiresHold）は、最初の練習には選ばない（そればかりなら使う）
    @Test func practiceSkipsHoldCells() throws {
        let cells: [Cell?] = (0..<Page.cellCount).map { index in
            guard [0, 4, 6].contains(index) else { return nil }
            return Cell(title: "マス\(index)", icon: .symbol("star"), action: .openURL(URLAction(url: "example.com")), requiresHold: index == 4)
        }
        let page = try #require(OnboardingPracticePage(ResolvedPage(profileID: UUID(), profileName: "P", pageIndex: 0, cells: cells)))
        // 中央（確かめるマス）は飛ばして、次に近い左上
        #expect(page.runTarget.index == 0)
        #expect(!page.runTarget.requiresHold)
        let onlyHold: [Cell?] = [Cell(title: "A", icon: .symbol("star"), action: .openURL(URLAction(url: "a")), requiresHold: true)]
        let fallback = try #require(OnboardingPracticePage(ResolvedPage(profileID: UUID(), profileName: "P", pageIndex: 0, cells: onlyHold)))
        #expect(fallback.runTarget.index == 0)
        #expect(fallback.runTarget.requiresHold)
    }

    @Test("中身のあるマスが無いページでは練習できない（空きマスは押しても何も記録されない）。「設定を開く」でプロファイルを開く")
    func practiceWithoutButtons() throws {
        #expect(OnboardingPracticePage(nil) == nil)
        #expect(OnboardingPracticePage(ResolvedPage(profileID: UUID(), profileName: "P", pageIndex: 0, cells: Array(repeating: nil, count: 9))) == nil)

        let (model, harness) = Self.make()
        var opened: [SettingsTab] = []
        model.onOpenSettings = { opened.append($0) }
        Self.enterPractice(model)
        let global = harness.controller.configuration.globalProfile.id
        harness.controller.update { configuration in
            for index in 0..<Page.cellCount {
                configuration.setCell(nil, at: CellAddress(page: 0, index: index), profileID: global)
            }
        }
        let blocker = try #require(model.practiceBlocker)
        #expect(blocker == .noButtons)
        #expect(blocker.message == L10n.ui("いま使うページのマスはすべて空いています。設定でマスにアクションを入れると試せます。"))
        #expect(blocker.remedy == .openProfiles)
        #expect(blocker.remedy?.title == L10n.ui("設定を開く"))
        model.resolve(.openProfiles)
        #expect(opened == [.profiles])
    }

    @Test("練習の手順は、4本指のタップで開いて目標のボタンと同じ場所をタップすること、何も押さずに4本指のタップで閉じること")
    func practiceInstructionText() throws {
        let (model, _) = Self.make()
        Self.enterPractice(model)
        let page = try #require(model.practicePage)
        // 初回の設定のページには、ふつうのボタン（もう一度タップして確かめないもの）がある
        #expect(!page.runTarget.requiresHold)
        let title = page.runTarget.title
        let position = page.runTarget.positionName
        #expect(ShellText.practiceRunInstruction(page.runTarget)
            == L10n.ui("トラックパッドを4本指で軽くタップすると（押し込みません）、画面の中央にボタンのボード（HUD）が開きます。ボードはトラックパッドと同じ形です。「\(title)」は\(position)にあるので、トラックパッドの\(position)を1本指でタップしてください。"))
        #expect(ShellText.practiceCancelInstruction
            == L10n.ui("もう一度4本指でタップしてボードを開き、今度は何も押さずに、もう一度4本指でタップしてください。何も実行せずに閉じます。"))
        #expect(ShellText.practiceRanInsteadOfCancelling("X")
            == L10n.ui("「\("X")」をタップしました。閉じるときは、何も押さずに4本指でタップしてください。"))
        // 前の操作（強く押し込んで止める・長押し）の言い方は残さない
        for text in [ShellText.practiceRunInstruction(page.runTarget), ShellText.practiceCancelInstruction, ShellText.practiceRanInsteadOfCancelling("X")] {
            #expect(!text.contains("長押し") && !text.contains("強く押し込"))
        }
    }

    @Test("違うマスの知らせは、押したマスの位置と名前、目標の位置を言う。位置の呼び方（英語は bottom-left）")
    func wrongCellMessage() {
        let bottomLeft = String(localized: "左下", bundle: .nonetUI)
        let topRight = String(localized: "右上", bundle: .nonetUI)
        let target = OnboardingPracticeTarget(index: 2, title: "Safari")
        #expect(ShellText.practiceWrongCell(index: 6, title: "Finder", target: target)
            == L10n.ui("いまのは\(bottomLeft)の「\("Finder")」です。「\("Safari")」は\(topRight)にあります。"))
        #expect(HUDAnnouncement.attributivePositionName(6) == String(localized: "attributivePosition.bottomLeft", defaultValue: "左下", bundle: .nonetUI))
        #expect(HUDAnnouncement.attributivePositionName(0) == String(localized: "attributivePosition.topLeft", defaultValue: "左上", bundle: .nonetUI))
        #expect(HUDAnnouncement.attributivePositionName(2) == String(localized: "attributivePosition.topRight", defaultValue: "右上", bundle: .nonetUI))
        #expect(HUDAnnouncement.attributivePositionName(8) == String(localized: "attributivePosition.bottomRight", defaultValue: "右下", bundle: .nonetUI))
        // 角でなければ読み上げと同じ
        for index in [1, 3, 4, 5, 7] {
            #expect(HUDAnnouncement.attributivePositionName(index) == HUDAnnouncement.positionName(index))
        }
        // 9 以外の数のページでは、押したボタンの位置も、そのページの升目で呼ぶ
        let wide = OnboardingPracticeTarget(index: 5, title: "Safari", layout: .eight)
        #expect(ShellText.practiceWrongCell(index: 0, title: "Finder", target: wide)
            == L10n.ui("いまのは\(HUDAnnouncement.positionName(0, layout: .eight))の「\("Finder")」です。「\("Safari")」は\(HUDAnnouncement.positionName(5, layout: .eight))にあります。"))
    }

    @Test("練習は2つ: 開いて目標のボタンをタップする（違うボタンは知らせる）→ 何も押さずに4本指のタップで閉じる（ボタンを実行したら知らせる）。VoiceOver にも知らせる")
    func practiceTwoTasks() throws {
        let clock = Clock()
        let recorder = Recorder()
        let (model, _) = Self.make(clock: clock, frontmost: ShellFixtures.running(ShellFixtures.xcode, name: "Xcode"), recorder: recorder)
        Self.enterPractice(model)
        let page = try #require(model.practicePage)
        let started = clock.now
        #expect(model.practice == .run)

        // 練習を始める前の記録は数えない
        model.handleExecution(try Self.runRecord(model, date: started.addingTimeInterval(-1)))
        #expect(model.practice == .run)
        #expect(model.practiceFeedback == nil)

        // 1つ目: 違うボタン
        let wrong = (0..<Page.cellCount).first { $0 != page.runTarget.index && page.titles[$0] != nil } ?? 0
        model.handleExecution(ShellFixtures.record(index: wrong, date: started.addingTimeInterval(1), title: "違う"))
        #expect(model.practice == .run)
        #expect(model.practiceFeedback == .wrongCell(index: wrong, title: "違う"))
        #expect(recorder.announcements.last == ShellText.practiceWrongCell(index: wrong, title: "違う", target: page.runTarget))
        // まだ1つ目の間は、何も押さずに4本指のタップで閉じても進まない
        model.handleCancellation(ShellFixtures.cancellation(.dismissed, date: started.addingTimeInterval(1.5)))
        #expect(model.practice == .run)
        // 何も起きないと壊れて見えるので、実行されなかった理由と、どうすればよいかを知らせる
        #expect(model.practiceFeedback == .notRun(.dismissed, whileCancelling: false))
        #expect(recorder.announcements.last == ShellText.practiceNotRun(.dismissed, target: page.runTarget, whileCancelling: false))
        // キーやクリックで閉じた・しばらく触れずに閉じたときは、その理由で知らせる
        model.handleCancellation(ShellFixtures.cancellation(.interrupted, date: started.addingTimeInterval(1.6)))
        #expect(model.practice == .run)
        #expect(model.practiceFeedback == .notRun(.interrupted, whileCancelling: false))
        #expect(recorder.announcements.last == ShellText.practiceNotRun(.interrupted, target: page.runTarget, whileCancelling: false))
        model.handleCancellation(ShellFixtures.cancellation(.timeout, date: started.addingTimeInterval(1.7)))
        #expect(model.practice == .run)
        #expect(model.practiceFeedback == .notRun(.timeout, whileCancelling: false))
        #expect(recorder.announcements.last == ShellText.practiceNotRun(.timeout, target: page.runTarget, whileCancelling: false))

        // 目標のボタン（別のページの同じ位置でもよい）
        model.handleExecution(ShellFixtures.record(index: page.runTarget.index, page: 1, date: started.addingTimeInterval(2)))
        #expect(model.practice == .cancel)
        #expect(model.practiceFeedback == nil)
        #expect(recorder.announcements.last == L10n.ui("できました。ボタンと同じ場所をタップすると実行します。"))

        // 2つ目: ボタンをタップして実行したら、何も押さずに閉じるよう知らせる
        model.handleExecution(ShellFixtures.record(index: wrong, date: started.addingTimeInterval(3), title: "違う"))
        #expect(model.practice == .cancel)
        #expect(model.practiceFeedback == .ranInsteadOfCancelling(title: "違う"))
        #expect(recorder.announcements.last == ShellText.practiceRanInsteadOfCancelling("違う"))
        // キーやクリックで閉じたのは、4本指のタップで閉じたことにしない
        model.handleCancellation(ShellFixtures.cancellation(.interrupted, date: started.addingTimeInterval(4)))
        #expect(model.practice == .cancel)
        #expect(model.practiceFeedback == .notRun(.interrupted, whileCancelling: true))
        #expect(recorder.announcements.last == ShellText.practiceNotRun(.interrupted, target: page.runTarget, whileCancelling: true))
        // しばらく触れずに閉じたのも、できたことにしない
        model.handleCancellation(ShellFixtures.cancellation(.timeout, date: started.addingTimeInterval(4.5)))
        #expect(model.practice == .cancel)
        #expect(model.practiceFeedback == .notRun(.timeout, whileCancelling: true))
        #expect(recorder.announcements.last == ShellText.practiceNotRun(.timeout, target: page.runTarget, whileCancelling: true))
        // 何も押さずに、4本指のタップで閉じた
        model.handleCancellation(ShellFixtures.cancellation(.dismissed, date: started.addingTimeInterval(5)))
        #expect(model.practice == .succeeded)
        #expect(model.practiceFeedback == nil)
        #expect(recorder.announcements.last == L10n.ui("できました。迷ったら、4本指でタップするかキーを押せば、何も実行せずに閉じます。"))

        // 成功の後に実行しても・閉じても成功のまま
        model.handleExecution(ShellFixtures.record(index: 7, date: started.addingTimeInterval(6)))
        model.handleCancellation(ShellFixtures.cancellation(.interrupted, date: started.addingTimeInterval(7)))
        #expect(model.practice == .succeeded)
        #expect(model.practiceFeedback == nil)
    }

    @Test("練習を始める前・練習の画面の外で閉じた記録は数えない。nil は無視する")
    func cancellationsOutsidePractice() throws {
        let clock = Clock()
        let (model, _) = Self.make(clock: clock)
        model.handleCancellation(ShellFixtures.cancellation(date: clock.now.addingTimeInterval(5)))
        Self.enterPractice(model)
        model.handleExecution(try Self.runRecord(model, date: clock.now.addingTimeInterval(1)))
        #expect(model.practice == .cancel)
        model.handleCancellation(ShellFixtures.cancellation(date: clock.now.addingTimeInterval(-1)))
        model.handleCancellation(nil)
        #expect(model.practice == .cancel)
    }

    @Test("試用期間が終わっていれば、ライセンスの知らせと「ライセンスキーを入力…」を出す。登録したら知らせを消す")
    func practiceBlockedForLicense() throws {
        let pair = LicenseSigner.generateKeyPair()
        let signer = try LicenseSigner(privateKeyBase64: pair.privateKeyBase64)
        let key = try signer.sign(LicenseInfo(licenseID: "NONET-SHELL-1", licensee: "Test", email: nil, issuedAt: Date(timeIntervalSince1970: 1_800_000_000)))
        let now = ShellControllerHarness.now
        // 30日前に試用を始めた（期限切れ）。ボードは開かない
        let license = LicenseManager(
            verifier: try LicenseVerifier(publicKeyBase64: pair.publicKeyBase64),
            storage: ShellFakeLicenseStorage(trialStartDate: now.addingTimeInterval(-30 * 24 * 60 * 60)),
            now: { now }
        )
        #expect(license.entitlement == .expired)
        let clock = Clock()
        let (model, _) = Self.make(clock: clock, license: license)
        var opened: [SettingsTab] = []
        model.onOpenSettings = { opened.append($0) }
        Self.enterPractice(model)
        let blocker = try #require(model.practiceBlocker)
        #expect(blocker == .licenseRequired)
        #expect(blocker.message == L10n.ui("試用期間が終了しているため、試せません。ライセンスキーを登録すると試せます。"))
        #expect(blocker.remedy?.title == L10n.ui("ライセンスキーを入力…"))
        model.resolve(.openLicense)
        #expect(opened == [.license])

        // 設定でライセンスキーを登録して戻ってきたら、知らせは出さない
        try license.activate(licenseKey: key)
        #expect(model.practiceBlocker == nil)
        model.handleExecution(try Self.runRecord(model, date: clock.now.addingTimeInterval(2)))
        #expect(model.practice == .cancel)
    }

    @Test("ほかの理由で失敗した記録も成功にしない")
    func failedRecordIsNotSuccess() throws {
        let clock = Clock()
        let (model, _) = Self.make(clock: clock)
        Self.enterPractice(model)
        var record = try Self.runRecord(model, date: clock.now.addingTimeInterval(1))
        record.succeeded = false
        record.message = "失敗"
        model.handleExecution(record)
        #expect(model.practice == .run)
        #expect(model.practiceFeedback == nil)
        #expect(model.practiceBlocker == nil)
    }

    @Test("上の段の印: 許可しないまま進んだら「アクセシビリティ」に済みの印を付けない")
    func stepMarks() {
        func marks(_ current: OnboardingStep, granted: Bool) -> [OnboardingStepMark] {
            OnboardingStep.allCases.map { OnboardingStepMark.mark(for: $0, current: current, isAccessibilityGranted: granted) }
        }
        #expect(marks(.welcome, granted: false) == [.current, .upcoming])
        #expect(marks(.practice, granted: true) == [.done, .current])
        #expect(marks(.practice, granted: false) == [.skipped, .current])
    }

    @Test("練習の画面を開いたときにすでにあった記録は、時刻が後でも数えない")
    func practiceIgnoresBaseline() async throws {
        let clock = Clock()
        let (model, harness) = Self.make(clock: clock)
        Self.enterPractice(model)
        let target = try #require(model.practicePage).runTarget
        model.back()
        // テスト実行の記録を lastExecution に残しておく（HUD の目標のマス）
        let global = harness.controller.configuration.globalProfile
        let cell = try #require(global.pages[0].cells[target.index])
        clock.now = Date().addingTimeInterval(-60)
        _ = await harness.controller.testRun(cell, profileID: global.id)
        // テスト実行を lastExecution に残さないコントローラーなら、この確かめ方はできない
        guard let existing = harness.controller.lastExecution else { return }

        model.next()
        model.handleExecution(existing)
        #expect(model.practice == .run)
    }

    @Test("練習の画面の外では記録を数えない。nil は無視する")
    func executionOutsidePractice() throws {
        let clock = Clock()
        let (model, _) = Self.make(clock: clock)
        model.handleExecution(ShellFixtures.record(index: 2, date: clock.now.addingTimeInterval(5)))
        Self.enterPractice(model)
        #expect(model.practice == .run)
        model.handleExecution(nil)
        #expect(model.practice == .run)
    }

    @Test("練習の画面に入り直したら、やり直し")
    func practiceRestart() throws {
        let clock = Clock()
        let (model, _) = Self.make(clock: clock)
        Self.enterPractice(model)
        model.handleExecution(try Self.runRecord(model, date: clock.now.addingTimeInterval(1)))
        model.handleCancellation(ShellFixtures.cancellation(date: clock.now.addingTimeInterval(2)))
        #expect(model.practice == .succeeded)
        model.back()
        clock.now = clock.now.addingTimeInterval(10)
        model.next()
        #expect(model.practice == .run)
        #expect(model.practiceFeedback == nil)
        // 入り直す前の記録は数えない
        model.handleExecution(try Self.runRecord(model, date: clock.now.addingTimeInterval(-5)))
        #expect(model.practice == .run)
    }

    @Test("練習できない理由: 無効にしている")
    func practiceBlockers() {
        let (model, harness) = Self.make()
        #expect(model.practiceBlocker == nil)
        harness.controller.update { $0.settings.isEnabled = false }
        #expect(model.practiceBlocker == .disabled)
        #expect(model.practiceBlocker?.message == L10n.ui("Nonet が無効になっています。有効にすると試せます。"))
        #expect(!harness.controller.configuration.settings.isEnabled)
        model.enableNonet()
        #expect(harness.controller.configuration.settings.isEnabled)
        #expect(model.practiceBlocker == nil)
    }

    @Test("案内のウィンドウを使っていない（許可した後もシステム設定が前面のまま など）なら、練習にならないことを知らせる")
    func practiceNeedsTheWindow() {
        let (model, _) = Self.make()
        Self.enterPractice(model)
        #expect(model.practiceBlocker == nil)
        model.setWindowKey(false)
        #expect(model.practiceBlocker == .notAttended)
        #expect(model.practiceBlocker?.message == L10n.ui("このウインドウをクリックすると練習を始めます。ほかのアプリを使っている間は、マスを本当に実行します。"))
        #expect(model.practiceBlocker?.remedy == nil)
        model.setWindowKey(true)
        #expect(model.practiceBlocker == nil)
    }

    @Test("トラックパッドが無ければ、見つけ方の知らせと「もう一度確かめる」。つないで確かめ直したら練習できる")
    func practiceNoTrackpad() throws {
        let (model, harness) = Self.make()
        Self.enterPractice(model)
        harness.touchSource.isAvailable = false
        harness.controller.refreshPermissions()
        let blocker = try #require(model.practiceBlocker)
        #expect(blocker == .noTrackpad)
        #expect(blocker.message == L10n.ui("トラックパッドが見つかりません。Magic Trackpad の電源を入れてつなぐと、自動で見つけます（10秒ほど）。"))
        #expect(blocker.remedy == .recheck)
        #expect(blocker.remedy?.title == L10n.ui("もう一度確かめる"))
        harness.touchSource.isAvailable = true
        model.resolve(.recheck)
        #expect(model.practiceBlocker == nil)
    }

    @Test("無効で許可も無いときは「無効」の知らせと「有効にする」。有効にしたら許可の知らせと「システム設定を開く」")
    func practiceBlockerTextAndActionAgree() throws {
        let (model, harness) = Self.make(granted: false)
        Self.enterPractice(model)
        harness.controller.update { $0.settings.isEnabled = false }
        #expect(!model.isAccessibilityGranted)
        let disabled = try #require(model.practiceBlocker)
        #expect(disabled == .disabled)
        #expect(disabled.message == L10n.ui("Nonet が無効になっています。有効にすると試せます。"))
        #expect(disabled.remedy == .enableNonet)
        #expect(disabled.remedy?.title == L10n.ui("Nonet を有効にする"))

        model.resolve(.enableNonet)
        #expect(harness.controller.configuration.settings.isEnabled)
        #expect(harness.permissions.requestCount == 0)
        let needsAccessibility = model.practiceBlocker
        #expect(needsAccessibility == .needsAccessibility)
        #expect(needsAccessibility?.remedy == .openAccessibilitySettings)
        #expect(needsAccessibility?.remedy?.title == L10n.ui("システム設定を開く"))

        // 1回目は macOS の確認だけ。2回目はシステム設定だけ
        model.resolve(.openAccessibilitySettings)
        #expect(harness.permissions.requestCount == 1)
        #expect(harness.permissions.openSettingsCount == 0)
        model.resolve(.openAccessibilitySettings)
        #expect(harness.permissions.requestCount == 1)
        #expect(harness.permissions.openSettingsCount == 1)
        harness.permissions.isAccessibilityGranted = true
        model.pollPermission()
        #expect(model.practiceBlocker == nil)
    }

    @Test("練習できない理由ごとの知らせと、その場で直す方法", arguments: [
        (OnboardingPracticeBlocker.disabled, OnboardingPracticeRemedy?.some(.enableNonet)),
        (.needsAccessibility, .openAccessibilitySettings),
        (.noTrackpad, .recheck),
        (.secureInput, nil),
        (.noButtons, .openProfiles),
        (.licenseRequired, .openLicense),
    ])
    func practiceBlockerRemedies(blocker: OnboardingPracticeBlocker, remedy: OnboardingPracticeRemedy?) {
        #expect(!blocker.message.isEmpty)
        #expect(blocker.remedy == remedy)
    }

    // MARK: - 進む・戻る

    @Test("ステップの順と戻る")
    func stepOrder() {
        let (model, _) = Self.make()
        #expect(OnboardingStep.allCases == [.welcome, .practice])
        model.back()
        #expect(model.step == .welcome)
        model.next()
        #expect(model.step == .practice)
        model.back()
        #expect(model.step == .welcome)
        model.next()
        model.next()
        #expect(model.step == .practice)
    }
}

@Suite("練習の案内の言い方")
struct ShellPracticeTextTests {
    @Test("もう一度タップして確かめるボタンを練習に使うときは、その押し方も案内する")
    func aConfirmTargetExplainsTheSecondTap() {
        let plain = OnboardingPracticeTarget(index: 4, title: "Safari")
        let hold = OnboardingPracticeTarget(index: 4, title: "Safari", requiresHold: true)
        let position = hold.positionName
        #expect(ShellText.practiceRunInstruction(hold)
            == L10n.ui("トラックパッドを4本指で軽くタップすると（押し込みません）、画面の中央にボタンのボード（HUD）が開きます。ボードはトラックパッドと同じ形です。「\("Safari")」は\(position)にあるので、トラックパッドの\(position)を1本指でタップしてください。このボタンは、1回目のタップで色が変わり、もう一度タップすると実行します。"))
        #expect(ShellText.practiceRunInstruction(hold) != ShellText.practiceRunInstruction(plain))
        #expect(ShellText.practiceRunInstruction(hold).count > ShellText.practiceRunInstruction(plain).count)
        // 文をつなげて作らない（英語で文と文の間の空白が抜けないように。1つの文言の中で区切る）
        for text in [ShellText.practiceRunInstruction(plain), ShellText.practiceRunInstruction(hold)] {
            #expect(text.range(of: "[.!?][A-Za-z]", options: .regularExpression) == nil)
        }
    }

    @Test("実行せずに閉じた理由ごとに、違う手がかりを出す")
    func eachReasonHasItsOwnHint() {
        let target = OnboardingPracticeTarget(index: 4, title: "Safari")
        let position = target.positionName
        // 1つ目の課題の途中: 何も押さずに閉じた・キーかクリックで閉じた・しばらく触れなかった
        #expect(ShellText.practiceNotRun(.dismissed, target: target, whileCancelling: false)
            == L10n.ui("ボタンを押す前に閉じました。もう一度4本指でタップして開き、トラックパッドの\(position)を1本指でタップしてください。"))
        #expect(ShellText.practiceNotRun(.interrupted, target: target, whileCancelling: false)
            == L10n.ui("キーかクリックでボードを閉じました。もう一度4本指でタップして開き、トラックパッドの\(position)を1本指で軽くタップしてください。"))
        #expect(ShellText.practiceNotRun(.timeout, target: target, whileCancelling: false)
            == L10n.ui("しばらく触れなかったので、ボードを閉じました。もう一度4本指でタップして開き、トラックパッドの\(position)を1本指でタップしてください。"))
        let reasons: [SessionEndReason] = [.dismissed, .interrupted, .timeout]
        let texts = reasons.map { ShellText.practiceNotRun($0, target: target, whileCancelling: false) }
        #expect(Set(texts).count == reasons.count)

        // 閉じる課題の途中: しばらく触れなかったときと、それ以外（キーやクリックで閉じた）の2通り
        #expect(ShellText.practiceNotRun(.timeout, target: target, whileCancelling: true)
            == L10n.ui("しばらく触れなかったので、ボードを閉じました。もう一度4本指でタップして開き、続けてもう一度4本指でタップしてください。"))
        #expect(ShellText.practiceNotRun(.interrupted, target: target, whileCancelling: true)
            == L10n.ui("キーやクリックでも閉じますが、ここでは4本指のタップで閉じてみてください。もう一度4本指でタップして開き、続けてもう一度4本指でタップします。"))
        let cancelling = Set(reasons.map { ShellText.practiceNotRun($0, target: target, whileCancelling: true) })
        #expect(cancelling.count == 2)

        // 前の操作（強く押し込んで止める・長押し）の言い方は残さない
        for text in texts + Array(cancelling) + [ShellText.practiceOpenHint] {
            #expect(!text.contains("長押し") && !text.contains("強く押し込"))
        }
    }

    @Test("開かないときの手がかり、ページの送り方の一言、図の読み上げ")
    func otherPracticeTexts() {
        #expect(ShellText.practiceOpenHint
            == L10n.ui("うまく開かないときは、4本の指をそろえて同時に置き、すぐに離してください。押し込んだり、置いたまま動かしたりすると開きません。"))
        // 練習では試さない、2本指の横スワイプ
        #expect(ShellText.practicePagesTip
            == L10n.ui("ページが2つ以上あるときは、ボードを開いたまま2本指で横にスワイプすると、次のページに変わります。"))
        let target = OnboardingPracticeTarget(index: 8, title: "Safari")
        #expect(ShellText.practiceFigureLabel(target)
            == L10n.ui("ボードの図。目標は\(target.positionName)の「\("Safari")」です。"))
        #expect(ShellText.practiceFigureCancelLabel == L10n.ui("ボードの図。4本指でタップして閉じます。"))
    }

    @Test("練習の図: どの数のページでも、ボタンの枠は図に収まり、重ならず、ボードと同じ並び（左上から右へ、上の行から）", arguments: PageLayout.allCases)
    @MainActor
    func practiceFigureCells(layout: PageLayout) {
        let size = OnboardingTrackpadFigure.size
        let bounds = CGRect(origin: .zero, size: size)
        let columns = layout.gridShape.columns
        let frames = (0..<layout.slotCount).map { OnboardingTrackpadFigure.cellFrame($0, layout: layout, in: size) }
        for (index, frame) in frames.enumerated() {
            #expect(frame.width > 0 && frame.height > 0)
            #expect(bounds.contains(frame))
            for other in frames[(index + 1)...] {
                #expect(!frame.intersects(other))
            }
            // 図の左上が原点。同じ行では右へ、次の行は下へ進む
            if index % columns > 0 {
                #expect(frame.minX > frames[index - 1].maxX)
                #expect(frame.minY == frames[index - 1].minY)
            }
            if index >= columns {
                #expect(frame.minY > frames[index - columns].maxY)
                #expect(frame.minX == frames[index - columns].minX)
            }
        }
        // 周りの余白は、左上と右下で同じ
        #expect(frames.first?.origin == CGPoint(x: OnboardingTrackpadFigure.padding, y: OnboardingTrackpadFigure.padding))
        if let last = frames.last {
            #expect(abs(last.maxX - (size.width - OnboardingTrackpadFigure.padding)) < 0.001)
            #expect(abs(last.maxY - (size.height - OnboardingTrackpadFigure.padding)) < 0.001)
        }
    }

    @Test("練習の図: 数を渡さなければ 3×3。中央のボタンは図の真ん中")
    @MainActor
    func practiceFigureDefaultsToNine() {
        let size = OnboardingTrackpadFigure.size
        let center = OnboardingTrackpadFigure.cellFrame(4, in: size)
        #expect(center == OnboardingTrackpadFigure.cellFrame(4, layout: .nine, in: size))
        #expect(abs(center.midX - size.width / 2) < 0.001)
        #expect(abs(center.midY - size.height / 2) < 0.001)
    }
}
