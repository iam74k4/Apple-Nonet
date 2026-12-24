// 担当: ui-settings
// 一般のタブ: 全体の設定（項目名は docs/user-guide.md の「設定（一般）」と同じ）
import NonetCore
import SwiftUI

struct SettingsGeneralView: View {
    let model: SettingsModel

    var body: some View {
        Form {
            Section {
                Toggle(isOn: binding(\.isEnabled)) {
                    Text("Nonet を有効にする", bundle: .module)
                    // この画面で最初に出す呼び方は「ボード（HUD）」、次からは「ボード」
                    Text("オフにすると、トラックパッドを4本指でタップしても、ボタンのボード（HUD）が開きません", bundle: .module)
                }
                LabeledContent {
                    SettingsOpenGestureFigure()
                        .frame(width: 92, height: 62)
                } label: {
                    Text(SettingsText.openGestureTitle)
                    Text(SettingsText.openGestureDetail)
                    // くわしい使い方（Nonet のウインドウが前面では開かないことなど）は利用ガイドに任せる
                    if let guide = model.links.support {
                        Button {
                            model.openURL(guide)
                        } label: {
                            Text("くわしくは利用ガイドへ", bundle: .module)
                        }
                        .buttonStyle(.link)
                    }
                }
                // 前の版の「特大」は、大きく表示のオンとして見せる（オフにすると標準に戻る）
                Toggle(isOn: Binding(get: { model.settings.hudScale != .standard }, set: { model.setSetting(\.hudScale, $0 ? .large : .standard) })) {
                    Text(SettingsText.hudLargeTitle)
                    Text(SettingsText.hudLargeDetail)
                }
                // 前の版の「弱」「強」は、オンとして見せる（オフにするとオフ、オンにすると中）
                Toggle(isOn: Binding(get: { model.settings.haptics != .off }, set: { model.setSetting(\.haptics, $0 ? .medium : .off) })) {
                    Text("触覚", bundle: .module)
                    Text(SettingsText.hapticsDetail)
                }
            } header: {
                Text("使い方とボード", bundle: .module)
            }

            // iTerm2 が入っているときだけ出す（選べるのがターミナルだけなら、選ぶものが無い）。
            // 選んだ後に iTerm2 を消したときは、選んだまま見せる（実行はターミナルで開く）
            let terminals = SettingsText.terminalChoices(current: model.settings.terminalApp) { model.services.installedApps.isInstalled(bundleID: $0) }
            if terminals.count > 1 {
                Section {
                    Picker(selection: binding(\.terminalApp)) {
                        ForEach(terminals, id: \.self) { app in
                            Text(SettingsText.name(app)).tag(app)
                        }
                    } label: {
                        Text(SettingsText.terminalAppTitle)
                        Text(SettingsText.terminalAppDetail)
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("スクリプト", bundle: .module)
                }
            }

            Section {
                Toggle(isOn: binding(\.screenshotShelf)) {
                    Text("撮ったスクショを右下に残す", bundle: .module)
                    Text("スクリーンショットと画面の収録を撮るたびに、画面の右下のトレイに積みます。✕ か「すべて消す」で外すまで出したままです。クリックでコピー、ドラッグで添付できます。初めてオンにすると、macOS がスクリーンショットの保存先（ふつうはデスクトップ）を読む許可を求めます", bundle: .module)
                }
                if model.settings.screenshotShelf {
                    // macOS のサムネイルはトレイを使っている間は切る（ScreenshotThumbnailSetting）。そのことと、元に戻ることを知らせる
                    SettingsNote(
                        text: String(localized: "トレイを使っている間は、macOS のフローティングサムネール（⇧⌘5 の「オプション」）を出しません。撮ったものはすぐにトレイに置かれます。オフにするか Nonet を終了すると、元の設定に戻ります", bundle: .module),
                        symbol: "info.circle"
                    )
                }
            } header: {
                Text("スクリーンショット", bundle: .module)
            }

            Section {
                Toggle(isOn: Binding(get: { model.loginItemEnabled }, set: { model.setLoginItemEnabled($0) })) {
                    Text("ログイン時に起動", bundle: .module)
                    Text("Mac にログインしたときに Nonet を起動します", bundle: .module)
                }
                if let error = model.loginItemError {
                    SettingsNote(text: error, symbol: "exclamationmark.triangle", isWarning: true)
                }
            } header: {
                Text("起動", bundle: .module)
            }
        }
        .formStyle(.grouped)
    }

    private func binding<Value: Equatable>(_ keyPath: WritableKeyPath<GlobalSettings, Value>) -> Binding<Value> {
        Binding(get: { model.settings[keyPath: keyPath] }, set: { model.setSetting(keyPath, $0) })
    }
}

/// 「使い方」の小さな図。トラックパッドと、その上に並べて置いた4本の指。
/// 説明は横の文が言うので、VoiceOver には読ませない
struct SettingsOpenGestureFigure: View {
    /// 指の場所（図の幅と高さに対する割合）。人差し指から小指までの、ゆるい弧
    static let fingers: [CGPoint] = [
        CGPoint(x: 0.26, y: 0.56), CGPoint(x: 0.42, y: 0.42), CGPoint(x: 0.58, y: 0.42), CGPoint(x: 0.74, y: 0.54),
    ]

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: SettingsMetrics.smallRadius, style: .continuous)
                    .fill(Color.primary.opacity(0.07))
                RoundedRectangle(cornerRadius: SettingsMetrics.smallRadius, style: .continuous)
                    .strokeBorder(Color.secondary.opacity(0.6), lineWidth: 1)
                ForEach(Array(Self.fingers.enumerated()), id: \.offset) { _, finger in
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: 11, height: 11)
                        .position(x: size.width * finger.x, y: size.height * finger.y)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
