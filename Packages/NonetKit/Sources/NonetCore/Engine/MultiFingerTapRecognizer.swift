// 担当: engine
// ボードを呼ぶ合図（数本の指で軽くタップ）を、トラックパッドのフレームから見分ける純粋なロジック
import Foundation

/// 数本の指（標準は4本）でトラックパッドを軽くタップしたかを見分ける。ボードを呼ぶ合図と、開いているボードを閉じる合図に使う。
///
/// ふだんの操作と形が重ならないことを大事にする: 1本指の移動・2本指のスクロール・3〜4本指のスワイプ（Mission Control など）は、
/// 指の数か動きで外れる。置いたままの手（手のひら・休ませた指）は、時間で外れる。
/// 開きやすさの設定は持たない（合図がふだんの操作と重ならないので、調整が要らない）。
///
/// 使い方: すべてのフレームを `apply(_:)` に渡す。最初の指が触れてから、すべての指が離れるまでを1つの「タッチ」として見て、
/// すべての指が離れたフレームで、タップだったかを返す
public struct MultiFingerTapRecognizer: Equatable, Sendable {
    public struct Thresholds: Equatable, Sendable {
        /// 合図の指の数
        public var fingers: Int
        /// 最初の指が触れてから、すべての指が離れるまでの上限（秒）。4本の指は同時には触れず（0.05〜0.1 秒ずれる）、
        /// 離れるのも同じだけずれるので、軽いタップでも 0.2〜0.35 秒かかる。置いたままの手は、これより長い
        public var maxDuration: TimeInterval
        /// それぞれの指が、触れた位置から動いてよい距離（トラックパッドを 1 とした割合。幅 13cm ほどで 8mm ほど）。
        /// タップでも指は少し滑る。スワイプ（Mission Control・操作スペースの切り替え）は、これより大きく動く
        public var maxTravel: Double

        public init(fingers: Int = 4, maxDuration: TimeInterval = 0.45, maxTravel: Double = 0.06) {
            self.fingers = min(max(fingers, 2), 5)
            self.maxDuration = maxDuration.isFinite && maxDuration > 0 ? maxDuration : 0.45
            self.maxTravel = maxTravel.isFinite && maxTravel > 0 ? maxTravel : 0.06
        }

        /// 同時に触れていてよい指の数の上限。4本の合図は、親指も触れた5本でも受け付ける（4本のつもりで手を置くと、親指が触れることがある）。
        /// 3本の合図は3本だけ（4本は別の合図）
        var maxFingers: Int { fingers >= 4 ? 5 : fingers }
    }

    public var thresholds: Thresholds

    /// いまのタッチが始まった時刻（触れていなければ nil）
    private var start: TimeInterval?
    /// それぞれの指が触れた位置
    private var origins: [Int: Origin] = [:]
    /// いまのタッチで同時に触れていた指の最大数
    private var peak = 0
    /// いまのタッチは、もうタップではない（動きすぎた・指が多すぎた）
    private var isSpoiled = false

    private struct Origin: Equatable, Sendable {
        var x: Double
        var y: Double
    }

    public init(thresholds: Thresholds = Thresholds()) {
        self.thresholds = thresholds
    }

    /// フレームを渡す。すべての指が離れたフレームで、そのタッチが合図のタップだったら true
    public mutating func apply(_ frame: TouchFrame) -> Bool {
        let touching = frame.touching
        guard !touching.isEmpty else {
            defer { reset() }
            guard let start, !frame.isSynthesizedLift, !isSpoiled else { return false }
            let duration = frame.timestamp - start
            return peak >= thresholds.fingers && peak <= thresholds.maxFingers
                && duration >= 0 && duration <= thresholds.maxDuration
        }
        if start == nil {
            start = frame.timestamp
        }
        for point in touching {
            if let origin = origins[point.id] {
                if abs(point.x - origin.x) > thresholds.maxTravel || abs(point.y - origin.y) > thresholds.maxTravel {
                    isSpoiled = true
                }
            } else {
                origins[point.id] = Origin(x: point.x, y: point.y)
            }
        }
        peak = max(peak, touching.count)
        if peak > thresholds.maxFingers {
            isSpoiled = true
        }
        return false
    }

    /// いまのタッチを忘れる（開始と停止のとき）
    public mutating func reset() {
        start = nil
        origins = [:]
        peak = 0
        isSpoiled = false
    }
}
