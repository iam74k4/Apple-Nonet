// 契約（変更は統合担当だけ）
import Foundation

public struct HUDCell: Equatable, Sendable {
    public var title: String
    public var icon: CellIcon
    /// "⌘B" など。出さないなら nil
    public var detail: String?
    /// もう一度押して確かめてから実行するマス（Cell.requiresHold）。小さな印を付ける
    public var requiresHold: Bool

    public init(title: String, icon: CellIcon, detail: String? = nil, requiresHold: Bool = false) {
        self.title = title
        self.icon = icon
        self.detail = detail
        self.requiresHold = requiresHold
    }
}

/// HUD の上部の帯の見た目
public enum HUDBannerStyle: Equatable, Sendable {
    /// 注意（試用期間の終了など）
    case warning
    /// 知らせ（試用期間の残り日数など）。注意の印を付けない
    case info
}

/// ページのまとまり。前面のアプリのページ・グローバルのページ・下のページ（Page.isBelow。グローバルの「ユーティリティ」など）
public enum HUDLayer: Equatable, Sendable {
    case app
    case global
    /// 下のページ（グローバルの「ユーティリティ」など）
    case below
}

/// ボードの上に並べる、ページの見出し（1ページ分）
public struct HUDPageTab: Equatable, Sendable {
    /// ページの名前（「デバッグ」）。名前が無ければプロファイルの名前（「Xcode」。同じプロファイルに何ページもあれば「Xcode 2」）
    public var title: String
    /// どのアプリの前でも出るページ（グローバル）。前面のアプリのページと並んでいるときだけ true
    public var isGlobal: Bool

    public init(title: String, isGlobal: Bool = false) {
        self.title = title
        self.isGlobal = isGlobal
    }
}

/// HUD（ボード）に出すもの。ボードはトラックパッドと同じ形で、マスの並びはトラックパッドの上の場所と同じ
public struct HUDModel: Equatable, Sendable {
    /// いまのページの題名（「Xcode · デバッグ」）
    public var title: String
    /// すべてのページ（前面のアプリのページの後ろに、グローバルのページ）の中での、いまのページの番号と数
    public var pageIndex: Int
    public var pageCount: Int
    /// すべてのページの見出し（pageCount 個）。2本指のスワイプで、この並びを左右に送る
    public var tabs: [HUDPageTab]
    /// ボタンの数（layout.slotCount）だけある。升目（layout.gridShape）の左上から右へ、上の行から。nil は空きマス
    public var cells: [HUDCell?]
    /// ボタンの数（升目の列と行）
    public var layout: PageLayout
    /// 指の下にあるマス。指が触れていない・2本以上の指が触れていれば nil
    public var highlightedIndex: Int?
    /// 指を置いたまま動かしていない（いま離すと highlightedIndex を押す）。滑らせた後は false: 光るマスはついてくるが、離しても押さない
    public var isPressed: Bool
    /// 置いた指が境目の線の上にあり、離しても押さない。HUD は光っているマスを塗らず、枠だけで示す
    public var isHighlightOnBoundary: Bool
    /// 1回押して、確かめを待っているマス（HUDCell.requiresHold のマス。もう一度押すと実行する）。無ければ nil
    public var armedIndex: Int?
    /// 何に対する操作かの帯（「Safari のウインドウ」など）。題名の下に出す。無ければ出さない
    public var context: String?
    /// 練習中（初回の案内の練習。実行しない）。HUD は題名の横に「練習中」を出す
    public var isPractice: Bool
    /// 上部の注意書き（例: 試用期間の終了）
    public var banner: String?
    public var bannerStyle: HUDBannerStyle
    /// 最後にページを送った向き（SessionHUDState.lastTurn。右は次、左は前のページ）。HUD は切り替わったときに、この向きへボードを送る
    public var lastTurn: PageEdge?
    /// 寸法と文字に掛ける倍率（設定の「HUD の大きさ」。HUDScale.factor）
    public var scale: Double

    public init(
        title: String,
        pageIndex: Int,
        pageCount: Int,
        tabs: [HUDPageTab] = [],
        cells: [HUDCell?],
        layout: PageLayout = .nine,
        highlightedIndex: Int?,
        isPressed: Bool = false,
        isHighlightOnBoundary: Bool = false,
        armedIndex: Int? = nil,
        context: String? = nil,
        isPractice: Bool = false,
        banner: String? = nil,
        bannerStyle: HUDBannerStyle = .warning,
        lastTurn: PageEdge? = nil,
        scale: Double = 1
    ) {
        self.title = title
        self.pageIndex = pageIndex
        self.pageCount = pageCount
        self.tabs = tabs
        self.cells = cells
        self.layout = layout
        self.highlightedIndex = highlightedIndex
        self.isPressed = isPressed
        self.isHighlightOnBoundary = isHighlightOnBoundary
        self.armedIndex = armedIndex
        self.context = context
        self.isPractice = isPractice
        self.banner = banner
        self.bannerStyle = bannerStyle
        self.lastTurn = lastTurn
        self.scale = scale
    }
}

/// 実行結果を一瞬だけ出す小さな表示
public struct ToastModel: Equatable, Sendable {
    public enum Style: Equatable, Sendable {
        case info, success, failure
        /// 長く掛かるマスを実行している。時間では消えず、終わったときに置き換えるか消す（HUDPresenting.hideToast）
        case running
    }

    public var title: String
    public var detail: String?
    public var icon: CellIcon?
    public var style: Style
    /// 寸法と文字に掛ける倍率（設定の「HUD の大きさ」。HUDScale.factor）
    public var scale: Double

    public init(title: String, detail: String? = nil, icon: CellIcon? = nil, style: Style = .info, scale: Double = 1) {
        self.title = title
        self.detail = detail
        self.icon = icon
        self.style = style
        self.scale = scale
    }
}

/// AI の「結果を表示」などで出す文。利用者が読み、コピーして閉じる
public struct ResultModel: Equatable, Sendable {
    /// マスの名前
    public var title: String
    public var text: String
    public var icon: CellIcon?

    public init(title: String, text: String, icon: CellIcon? = nil) {
        self.title = title
        self.text = text
        self.icon = icon
    }
}

/// 利用者に見せられる失敗。errorDescription はローカライズ済みの文
public enum NonetError: Error, Equatable, LocalizedError, Sendable {
    /// 必要な権限が無い。値は権限の名前
    case permissionDenied(String)
    /// アプリが見つからない。値はアプリ名か bundleID
    case appNotFound(String)
    /// メニュー項目が見つからない。値は「編集 > コピー」のようなパス
    case menuItemNotFound(String)
    /// 実行に失敗した。値は理由
    case actionFailed(String)
    case timedOut
    /// この Mac では使えない。値は理由
    case unavailable(String)
    /// ライセンスが必要
    case licenseRequired

    public var errorDescription: String? {
        switch self {
        case .permissionDenied(let name):
            String(localized: "\(name)の許可が必要です", bundle: .module)
        case .appNotFound(let name):
            String(localized: "\(name) が見つかりません", bundle: .module)
        case .menuItemNotFound(let path):
            String(localized: "メニュー項目「\(path)」が見つかりません", bundle: .module)
        case .actionFailed(let reason):
            reason
        case .timedOut:
            String(localized: "時間内に終わりませんでした", bundle: .module)
        case .unavailable(let reason):
            reason
        case .licenseRequired:
            // HUD は押せないので、次にすることのある場所（メニューバーの Nonet）を言う
            String(localized: "試用期間が終了しました。メニューバーの Nonet から購入・登録できます。", bundle: .module)
        }
    }
}
