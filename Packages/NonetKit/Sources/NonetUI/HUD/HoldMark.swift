// 担当: ui-shell
// もう一度押して確かめてから実行するマス（Cell.requiresHold）の印。HUD と設定のグリッドで同じ記号と読み上げを使う
import SwiftUI

enum HoldMark {
    /// マスの右上に付ける記号（SF Symbols）。2回押すことを表す
    static let symbol = "2.circle.fill"

    /// VoiceOver でマスの値として読む（設定のチェックボックスと同じ文言）
    static var accessibilityValue: String {
        String(localized: "もう一度タップして実行", bundle: .module)
    }

    /// 印の無いマスは値を読まない
    static func accessibilityValue(requiresHold: Bool) -> String {
        requiresHold ? accessibilityValue : ""
    }
}

/// マスの右上の小さな印。マスの読み上げは accessibilityValue で言うので、印そのものは読ませない
struct HoldBadge: View {
    var size: CGFloat
    var style: AnyShapeStyle

    init(size: CGFloat, style: AnyShapeStyle) {
        self.size = size
        self.style = style
    }

    init(size: CGFloat, color: Color) {
        self.init(size: size, style: AnyShapeStyle(color))
    }

    var body: some View {
        Image(systemName: HoldMark.symbol)
            .font(.system(size: size, weight: .semibold))
            .foregroundStyle(style)
            .accessibilityHidden(true)
    }
}
