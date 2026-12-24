// 担当: core-model（公開 API は契約）
import Foundation

public enum HapticStrength: String, Codable, CaseIterable, Sendable {
    case off, light, medium, strong
}

/// ボードを開いている間のポインタの扱い（KeyboardMonitor の設定。利用者には見せず、automatic だけを使う: ポインタはその場に止め、マスはトラックパッドの上の指の場所で押す）
public enum CursorLockMethod: String, Codable, CaseIterable, Sendable {
    /// 移動イベントを捨て、それでもずれたら元の位置に戻す
    case automatic
    /// 移動イベントを捨てるだけ
    case dropEvents
    /// カーソルとマウスの動きを切り離す（CGAssociateMouseAndMouseCursorPosition）
    case decouple
    /// 何もしない（カーソルは動く）
    case none
}

/// HUD とトーストの大きさ（文字の小さい HUD を読みにくい人のため）
public enum HUDScale: String, Codable, CaseIterable, Sendable {
    case standard
    case large
    case extraLarge

    /// HUD とトーストの寸法と文字に掛ける倍率
    public var factor: Double {
        switch self {
        case .standard: 1
        case .large: 1.25
        case .extraLarge: 1.5
        }
    }
}

/// 「ターミナルで実行」のスクリプトを開くアプリ。.command のファイルを開くと、そのまま実行するアプリだけを選べる
public enum TerminalApp: String, Codable, CaseIterable, Sendable {
    /// macOS のターミナル
    case terminal
    /// iTerm2（入っているときだけ選べる。無くなっていればターミナルで開く）
    case iTerm2

    public var bundleID: String {
        switch self {
        case .terminal: "com.apple.Terminal"
        case .iTerm2: "com.googlecode.iterm2"
        }
    }
}

public struct GlobalSettings: Codable, Equatable, Sendable {
    public var isEnabled: Bool
    /// 触覚。設定の画面ではオン（medium）とオフだけを選ぶ（前の版の light・strong はそのまま読む）
    public var haptics: HapticStrength
    /// HUD とトーストの大きさ。既定は標準
    public var hudScale: HUDScale
    /// 「ターミナルで実行」のスクリプトを開くアプリ。既定はターミナル
    public var terminalApp: TerminalApp
    /// 撮ったスクリーンショットと画面の収録を、画面の右下のトレイに残す（消すまで出したまま）。
    /// スクリーンショットの保存先（ふつうはデスクトップ）を読む許可が要るので、既定はオフ
    public var screenshotShelf: Bool

    public init(
        isEnabled: Bool = true,
        haptics: HapticStrength = .medium,
        hudScale: HUDScale = .standard,
        terminalApp: TerminalApp = .terminal,
        screenshotShelf: Bool = false
    ) {
        self.isEnabled = isEnabled
        self.haptics = haptics
        self.hudScale = hudScale
        self.terminalApp = terminalApp
        self.screenshotShelf = screenshotShelf
    }
}

// MARK: - Codable
// 無い項目や知らない値は既定値にする（版の違う Nonet で書いた設定も読めるように）。
// 前の版の項目（トリガーキーで開いていた版の trigger・fireMode・hudDelay・passTriggerToApps・touchActivation と、
// 設定から外した autoSwitchProfiles・appendGlobalPages・showExecutionToast・cursorLock・hudPosition・adaptiveHUDInk・openGesture・openSensitivity）は、書いてあっても読み飛ばし、
// もう書かない（前の版はそれらが無ければ既定値で読む）

extension GlobalSettings {
    /// 前の版の項目。読み飛ばし、もう書かない
    static let retiredKeys: Set<String> = [
        "trigger", "fireMode", "hudDelay", "passTriggerToApps", "touchActivation",
        "autoSwitchProfiles", "appendGlobalPages", "showExecutionToast", "cursorLock",
        // HUD はポインタのすぐ下に出すだけになり、置く場所の設定が無くなった
        "hudPosition",
        // アイコンを暗い台に白で載せるようになり、下の画面に合わせて色を変える（画面収録の許可で下を撮る）設定が要らなくなった
        "adaptiveHUDInk",
        // ボードは4本指のタップで呼ぶだけになり、開き方（強く押し込む・上の縁から滑らせる）と開きやすさの設定が無くなった
        "openGesture", "openSensitivity",
    ]

    /// 設定ファイル（JSONSerialization で読んだもの）から、settings の retiredKeys を除いたもの。
    /// 読み飛ばした項目を、保存すると失われる中身とみなさない（その原本を configuration.lossy-… に残さない）
    static func removingRetiredKeys(from object: Any) -> Any {
        guard var root = object as? [String: Any], let settings = root["settings"] as? [String: Any] else { return object }
        root["settings"] = settings.filter { !retiredKeys.contains($0.key) }
        return root
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled, haptics, hudScale, terminalApp, screenshotShelf
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = GlobalSettings()
        self.init(
            isEnabled: container.decodeLossy(Bool.self, forKey: .isEnabled, default: defaults.isEnabled),
            haptics: container.decodeLossy(HapticStrength.self, forKey: .haptics, default: defaults.haptics),
            hudScale: container.decodeLossy(HUDScale.self, forKey: .hudScale, default: defaults.hudScale),
            terminalApp: container.decodeLossy(TerminalApp.self, forKey: .terminalApp, default: defaults.terminalApp),
            screenshotShelf: container.decodeLossy(Bool.self, forKey: .screenshotShelf, default: defaults.screenshotShelf)
        )
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(isEnabled, forKey: .isEnabled)
        try container.encode(haptics, forKey: .haptics)
        // 標準（既定）なら書かない。この設定より前の版と同じ書式のままにする（無ければ標準として読む）
        if hudScale != .standard {
            try container.encode(hudScale, forKey: .hudScale)
        }
        if terminalApp != .terminal {
            try container.encode(terminalApp, forKey: .terminalApp)
        }
        if screenshotShelf {
            try container.encode(screenshotShelf, forKey: .screenshotShelf)
        }
    }
}
