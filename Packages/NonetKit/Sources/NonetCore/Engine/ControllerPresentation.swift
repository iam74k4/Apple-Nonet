// 担当: engine
// NonetController が HUD・トースト・結果のパネルに渡すものを作る純粋な関数
import Foundation

/// trialEndedBanner・trialReminderBanner とページの見出し・まとまりの分け方（tabs・layers・globalPagesStart・belowPageStart）を公開する（App の見た目の確認でも、実際と同じ文言と並びを出す）
public enum ControllerPresentation {
    /// page は resolvedPages での位置。範囲外は端に寄せる
    public static func hudModel(
        pages: [ResolvedPage],
        state: SessionHUDState,
        frontmostApp: AppReference? = nil,
        isPractice: Bool = false,
        banner: String?,
        bannerStyle: HUDBannerStyle = .warning,
        scale: Double = 1
    ) -> HUDModel {
        let index = pages.isEmpty ? 0 : min(max(state.page, 0), pages.count - 1)
        let resolved = pages.indices.contains(index) ? pages[index] : nil
        let layout = resolved?.layout ?? .nine
        let cells = Page(cells: resolved?.cells ?? [], layout: layout).cells.map { $0.map(hudCell) }
        let highlight = state.highlightedCell.flatMap { (0..<layout.slotCount).contains($0) ? $0 : nil }
        return HUDModel(
            title: resolved?.title ?? "",
            pageIndex: index,
            pageCount: max(pages.count, 1),
            tabs: tabs(for: pages),
            cells: cells,
            layout: layout,
            highlightedIndex: highlight,
            isPressed: highlight != nil && state.isPressed,
            isHighlightOnBoundary: highlight != nil && state.isOnBoundary,
            armedIndex: state.armedCell.flatMap { (0..<layout.slotCount).contains($0) ? $0 : nil },
            context: context(of: resolved, frontmostApp: frontmostApp),
            isPractice: isPractice,
            banner: banner,
            bannerStyle: bannerStyle,
            lastTurn: state.lastTurn,
            scale: scale
        )
    }

    /// ボードの上に並べる、すべてのページの見出し。ページに名前があればその名前、無ければプロファイルの名前
    /// （同じプロファイルに何ページもあれば「Xcode 2」のように番号を添える）
    public static func tabs(for pages: [ResolvedPage]) -> [HUDPageTab] {
        let appProfile = hasAppLayer(pages) ? pages.first?.profileID : nil
        return pages.map { page in
            let siblings = pages.filter { $0.profileID == page.profileID }.count
            let title = Page.normalizedName(page.pageName)
                ?? (siblings > 1 ? "\(page.profileName) \(page.pageIndex + 1)" : page.profileName)
            return HUDPageTab(title: title, isGlobal: appProfile != nil && page.profileID != appProfile)
        }
    }

    /// index のページがある層と、その層のページの範囲（resolvedPages での位置）。下のページは below で、そのページだけ。
    /// アプリのプロファイルが無ければ、下のページのほかは layer が nil で、範囲はグローバルのページすべて
    public static func layers(of pages: [ResolvedPage], at index: Int) -> (layer: HUDLayer?, range: Range<Int>) {
        let below = belowPageStart(pages)
        if let below, index >= below { return (.below, below..<pages.count) }
        let end = below ?? pages.count
        guard hasAppLayer(pages) else { return (nil, 0..<max(end, 1)) }
        // グローバルが下のページだけなら、グローバルの層は無い（アプリの層だけ）
        let start = globalPagesStart(pages) ?? end
        return index < start ? (.app, 0..<start) : (.global, start..<end)
    }

    /// 真ん中の層がアプリのページ（前面のアプリのプロファイルのページを使う）。グローバルが下のページだけでグローバルの層が無くても true
    static func hasAppLayer(_ pages: [ResolvedPage]) -> Bool {
        guard let first = pages.first else { return false }
        return pages.contains { $0.profileID != first.profileID }
    }

    /// 何に対する操作かの帯。「画面に置く」のページなら、前面のアプリのウインドウ
    static func context(of page: ResolvedPage?, frontmostApp: AppReference?) -> String? {
        guard let page, page.cells.contains(where: { if case .placeWindow? = $0?.action { true } else { false } }) else { return nil }
        guard let name = frontmostApp?.name.trimmedNonEmpty else {
            return String(localized: "前面のウインドウ", bundle: .module)
        }
        return String(localized: "\(name) のウインドウ", bundle: .module)
    }

    /// アプリのページの後ろにつなげたグローバルのページの、最初の位置（resolvedPages の先頭と別のプロファイルの最初のページ。下のページは除く）
    public static func globalPagesStart(_ pages: [ResolvedPage]) -> Int? {
        guard let first = pages.first else { return nil }
        return pages.firstIndex { $0.profileID != first.profileID && !$0.isBelow }
    }

    /// 下のページの位置（ResolvedPage.isBelow。いちばん後ろ）。無ければ nil
    public static func belowPageStart(_ pages: [ResolvedPage]) -> Int? {
        pages.firstIndex(where: \.isBelow).flatMap { $0 > 0 ? $0 : nil }
    }

    static func hudCell(_ cell: Cell) -> HUDCell {
        let title = cell.displayTitle
        // 表示名が空のキー入力のマスは、名前が送るキーそのもの（「⌘B」）。VoiceOver で同じものを2回読ませない
        let keys = detail(for: cell.action).flatMap { $0 == title ? nil : $0 }
        return HUDCell(title: title, icon: cell.icon, detail: keys, requiresHold: cell.requiresHold)
    }

    /// キー入力のマスだけ「⌘B」のように送るキーを添える
    static func detail(for action: Action) -> String? {
        guard case .keystroke(let keys) = action else { return nil }
        let text = keys.displayString
        return text.isEmpty ? nil : text
    }



    /// HUD の上の帯（1行で、幅が狭い）。次にすることは、開かなかったときのトースト（trialEndedToast）が言う
    public static var trialEndedBanner: String {
        String(localized: "試用期間が終了しました", bundle: .module)
    }

    /// 試用期間が終わっていて実行しなかったときのトーストの説明と、その記録の理由。HUD は押せないので、次にする場所を言う。
    /// メニューバーのアイコンが見えない（ノッチの陰など）ときは、アプリケーションフォルダから開き直す（設定が開く）ことを言う
    static func licenseRequiredMessage(isMenuBarIconVisible: Bool) -> String {
        guard !isMenuBarIconVisible else { return NonetError.licenseRequired.localizedDescription }
        return String(localized: "試用期間が終了しました。アプリケーションフォルダから Nonet を開くと、設定で購入・登録できます。", bundle: .module)
    }

    /// 試用期間の残りが少ないときの帯（注意ではなく知らせ）
    public static func trialReminderBanner(daysLeft: Int) -> String {
        String(localized: "試用期間は残り\(daysLeft)日です", bundle: .module, locale: textLocale)
    }

    /// 設定や案内のウィンドウが前面のときに、ボードを呼んだとき（開かない。起動してから1回だけ知らせる）
    static var ownWindowToast: ToastModel {
        ToastModel(
            title: String(localized: "Nonet のウインドウが前面のときは、ボードは開きません", bundle: .module),
            detail: String(localized: "ほかのアプリの上で試してください", bundle: .module),
            style: .info
        )
    }

    /// 試用期間が終わった後に、ボードを呼んだとき（開かない）。
    /// メニューバーのアイコンが見えないときは、アプリケーションフォルダから開き直すことを言う
    static func trialEndedToast(isMenuBarIconVisible: Bool = true) -> ToastModel {
        ToastModel(
            title: String(localized: "試用期間が終了しました", bundle: .module),
            detail: isMenuBarIconVisible
                ? String(localized: "メニューバーの Nonet から購入・登録できます", bundle: .module)
                : String(localized: "アプリケーションフォルダから Nonet を開くと、設定で購入・登録できます", bundle: .module),
            style: .failure
        )
    }

    /// アクセシビリティの許可が無いときに、ボードを呼んだとき（開かない）。どこでオンにするかを言う
    static func accessibilityNeededToast(isMenuBarIconVisible: Bool = true) -> ToastModel {
        ToastModel(
            title: String(localized: "アクセシビリティの許可が必要です", bundle: .module),
            detail: isMenuBarIconVisible
                ? String(localized: "メニューバーの Nonet の「アクセシビリティを許可…」か、システム設定 › プライバシーとセキュリティ › アクセシビリティで Nonet をオンにしてください", bundle: .module)
                : String(localized: "システム設定 › プライバシーとセキュリティ › アクセシビリティで Nonet をオンにしてください", bundle: .module),
            style: .failure
        )
    }

    /// パスワードの入力中（セキュア入力）に、ボードを呼んだとき（開かない）。
    /// どのアプリがセキュア入力にしているかは、macOS から分からないので言わない
    static var secureInputToast: ToastModel {
        ToastModel(
            title: String(localized: "パスワードの入力中は開きません", bundle: .module),
            detail: String(localized: "パスワード欄から離れるか、ターミナルの「セキュアキーボード入力」をオフにすると開きます", bundle: .module),
            style: .failure
        )
    }

    static func successToast(_ cell: Cell) -> ToastModel {
        ToastModel(title: cell.displayTitle, icon: cell.icon, style: .success)
    }

    /// 何を実行しようとしたか（どのプロファイルのどのマスか）と、なぜ失敗したか（message）
    static func failureToast(_ target: ControllerTarget, message: String) -> ToastModel {
        ToastModel(title: failureTitle(target), detail: message, icon: target.cell.icon, style: .failure)
    }

    /// 「Safari › 新しいタブ」。プロファイルのページが複数なら「Safari › 再読み込み（2ページ目）」
    static func failureTitle(_ target: ControllerTarget) -> String {
        let profile = target.profileName
        let cell = target.cell.displayTitle
        guard !profile.isEmpty else { return cell }
        guard target.profilePageCount > 1 else {
            return String(localized: "\(profile) › \(cell)", bundle: .module)
        }
        return String(localized: "\(profile) › \(cell)（\(target.address.page + 1)ページ目）", bundle: .module, locale: textLocale)
    }

    /// 長く掛かるマスを実行している間のトースト。止められるマスで、メニューバーのアイコンが見えていれば、そこで止められることを添える
    static func runningToast(_ cell: Cell, stopHint: Bool = false) -> ToastModel {
        ToastModel(
            title: String(localized: "「\(cell.displayTitle)」を実行中…", bundle: .module),
            detail: stopHint ? String(localized: "メニューバーの Nonet から止められます", bundle: .module) : nil,
            icon: cell.icon,
            style: .running
        )
    }

    /// メニューの「実行中の「◯◯」を止める」で止めたとき
    static func stoppedToast(_ cell: Cell) -> ToastModel {
        ToastModel(title: String(localized: "「\(cell.displayTitle)」を止めました", bundle: .module), icon: cell.icon, style: .info)
    }

    /// 止めた実行の記録の理由（最近の実行・設定のテスト実行に出す）
    static var stoppedMessage: String {
        String(localized: "止めました", bundle: .module)
    }

    /// 最近の実行で選んだ、失敗した実行の理由の全文（結果のパネルに出す。選んでコピーできる）
    static func failureResult(_ record: ExecutionRecord, message: String) -> ResultModel {
        let title = record.profileName.isEmpty
            ? record.cellTitle
            : String(localized: "\(record.profileName) › \(record.cellTitle)", bundle: .module)
        return ResultModel(title: title, text: message, icon: .symbol("exclamationmark.triangle"))
    }

    static func result(_ cell: Cell, output: String) -> ResultModel {
        ResultModel(title: cell.displayTitle, text: output, icon: cell.icon)
    }

    /// NonetCore の文言に実際に使われている言語に、今の地域を合わせたロケール。数の入る文の単数・複数を、文言の言語の規則で選ぶ
    /// （地域が日本でアプリだけ英語のときに「1 days」にしない）
    static var textLocale: Locale {
        guard let language = Bundle.module.preferredLocalizations.first, !language.isEmpty else { return .current }
        var components = Locale.Components(identifier: language)
        if components.region == nil {
            components.region = Locale.current.region
        }
        return Locale(components: components)
    }
}
