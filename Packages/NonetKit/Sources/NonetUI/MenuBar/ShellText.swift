// 担当: ui-shell
import NonetCore

/// メニューバーと初回起動で使う文言。
/// 呼び方: ボタンの一覧は「ボード」（画面で最初に出すときだけ「ボタンのボード（HUD）」）。1つのセルは「ボタン」（設定の編集では「マス」）。
/// 開き方は「4本指で（軽く）タップ」（押し込まない。「押す」だけだと、クリックと区別できない）。
/// ボタンを実行するのは「トラックパッドの同じ場所を1本指でタップ」
enum ShellText {
    /// ようこその説明。設定の「Nonet」のタブの情報（SettingsAboutView）も同じ一行を使う
    static var tagline: String {
        String(localized: "トラックパッドを4本指でタップすると、アプリごとに変わるボタンのボードが開きます", bundle: .module)
    }

    // MARK: - 練習

    /// 1つ目の課題: 開いて、目標のボタンと同じ場所をタップする。もう一度タップして確かめるボタンばかりのページでは、その押し方も。
    /// 文をつなげずに、組み合わせごとに1つの文言にする（つなげると、英語で文と文の間の空白が抜ける）
    static func practiceRunInstruction(_ target: OnboardingPracticeTarget) -> String {
        guard target.requiresHold else {
            return String(localized: "トラックパッドを4本指で軽くタップすると（押し込みません）、画面の中央にボタンのボード（HUD）が開きます。ボードはトラックパッドと同じ形です。「\(target.title)」は\(target.positionName)にあるので、トラックパッドの\(target.positionName)を1本指でタップしてください。", bundle: .module)
        }
        return String(localized: "トラックパッドを4本指で軽くタップすると（押し込みません）、画面の中央にボタンのボード（HUD）が開きます。ボードはトラックパッドと同じ形です。「\(target.title)」は\(target.positionName)にあるので、トラックパッドの\(target.positionName)を1本指でタップしてください。このボタンは、1回目のタップで色が変わり、もう一度タップすると実行します。", bundle: .module)
    }

    /// 1つ目の課題の下に出す、開かないときの手がかり
    static var practiceOpenHint: String {
        String(localized: "うまく開かないときは、4本の指をそろえて同時に置き、すぐに離してください。押し込んだり、置いたまま動かしたりすると開きません。", bundle: .module)
    }

    /// 開いたが、何も実行せずに閉じた（reason 別に、どうすればよいかを知らせる）。
    /// whileCancelling は、閉じる課題の途中（4本指のタップで閉じる以外は、できたことにしない）
    static func practiceNotRun(_ reason: SessionEndReason, target: OnboardingPracticeTarget?, whileCancelling: Bool) -> String {
        if whileCancelling {
            switch reason {
            case .timeout:
                return String(localized: "しばらく触れなかったので、ボードを閉じました。もう一度4本指でタップして開き、続けてもう一度4本指でタップしてください。", bundle: .module)
            case .interrupted, .dismissed, .executed:
                return String(localized: "キーやクリックでも閉じますが、ここでは4本指のタップで閉じてみてください。もう一度4本指でタップして開き、続けてもう一度4本指でタップします。", bundle: .module)
            }
        }
        let position = target?.positionName ?? ""
        switch reason {
        case .dismissed, .executed:
            return String(localized: "ボタンを押す前に閉じました。もう一度4本指でタップして開き、トラックパッドの\(position)を1本指でタップしてください。", bundle: .module)
        case .interrupted:
            return String(localized: "キーかクリックでボードを閉じました。もう一度4本指でタップして開き、トラックパッドの\(position)を1本指で軽くタップしてください。", bundle: .module)
        case .timeout:
            return String(localized: "しばらく触れなかったので、ボードを閉じました。もう一度4本指でタップして開き、トラックパッドの\(position)を1本指でタップしてください。", bundle: .module)
        }
    }

    /// 2つ目の課題: 何も押さずに、4本指のタップで閉じる
    static var practiceCancelInstruction: String {
        String(localized: "もう一度4本指でタップしてボードを開き、今度は何も押さずに、もう一度4本指でタップしてください。何も実行せずに閉じます。", bundle: .module)
    }

    /// 1つ目の課題ができた
    static var practiceRunDone: String {
        String(localized: "できました。ボタンと同じ場所をタップすると実行します。", bundle: .module)
    }

    /// 2つの課題ができた後の一言: 練習では試さない、ページの送り方
    static var practicePagesTip: String {
        String(localized: "ページが2つ以上あるときは、ボードを開いたまま2本指で横にスワイプすると、次のページに変わります。", bundle: .module)
    }

    /// 2つ目の課題ができた
    static var practiceCancelDone: String {
        String(localized: "できました。迷ったら、4本指でタップするかキーを押せば、何も実行せずに閉じます。", bundle: .module)
    }

    /// 違うボタンを実行した（例: 「いまのは左下の「Finder」です。「Safari」は右上にあります」）
    static func practiceWrongCell(index: Int, title: String, target: OnboardingPracticeTarget) -> String {
        String(localized: "いまのは\(HUDAnnouncement.positionName(index, layout: target.layout))の「\(title)」です。「\(target.title)」は\(target.positionName)にあります。", bundle: .module)
    }

    /// 閉じる課題で、ボタンを実行した
    static func practiceRanInsteadOfCancelling(_ title: String) -> String {
        String(localized: "「\(title)」をタップしました。閉じるときは、何も押さずに4本指でタップしてください。", bundle: .module)
    }

    /// ボードの図の読み上げ（目標のボタン）
    static func practiceFigureLabel(_ target: OnboardingPracticeTarget) -> String {
        String(localized: "ボードの図。目標は\(target.positionName)の「\(target.title)」です。", bundle: .module)
    }

    /// ボードの図の読み上げ（閉じる課題）
    static var practiceFigureCancelLabel: String {
        String(localized: "ボードの図。4本指でタップして閉じます。", bundle: .module)
    }
}
