// SessionEngine のテストを仕様のように読めるようにする台本と補助
import Foundation
import NonetCore

/// トラックパッドの上の位置（x は左が 0、y は手前が 0）
enum Pad {
    /// マスの中央。ボードはトラックパッドの全面に重なり、升目（shape）の左上から右へ、上の行から並ぶ
    static func center(_ cell: Int, in shape: GridShape = .nine) -> (x: Double, y: Double) {
        let column = Double(cell % shape.columns)
        let row = Double(cell / shape.columns)
        return ((column + 0.5) / Double(shape.columns), 1 - (row + 0.5) / Double(shape.rows))
    }

    /// 外側を残した 3×3 の升目（GridMapper の計算を試すとき）の、マスの中央
    static func center(_ cell: Int, in frame: GridInsets) -> (x: Double, y: Double) {
        let width = 1 - frame.left - frame.right
        let height = 1 - frame.bottom - frame.top
        let column = Double(cell % 3)
        let row = Double(cell / 3)
        return (frame.left + width * (column + 0.5) / 3, 1 - frame.top - height * (row + 0.5) / 3)
    }

    /// 3×3 の、マス 0 と 1 の間の縦の線の上（境目の帯の中）
    static let boundary = (x: 1.0 / 3, y: 0.8)
}

/// 時刻つきの操作を順にエンジンへ流す。各操作はその入力で出た出力を返す
struct SessionScenario {
    var engine = SessionEngine()
    var configuration: SessionConfiguration
    /// これまでのすべての出力
    private(set) var log: [SessionEffect] = []
    /// いま触れている指
    private(set) var fingers: [Int: (x: Double, y: Double)] = [:]

    init(_ configuration: SessionConfiguration = SessionConfiguration()) {
        self.configuration = configuration
    }

    init(pageCount: Int) {
        self.init(SessionConfiguration(pageCount: pageCount))
    }

    @discardableResult
    mutating func send(_ input: SessionInput) -> [SessionEffect] {
        let effects = engine.handle(input)
        log += effects
        return effects
    }

    /// 開く（コントローラーが呼ぶ合図を見分けた）
    @discardableResult
    mutating func open(at time: TimeInterval) -> [SessionEffect] {
        send(.open(at: time, configuration: configuration))
    }

    /// 呼ぶ合図をもう一度した
    @discardableResult
    mutating func close(at time: TimeInterval) -> [SessionEffect] {
        send(.close(at: time))
    }

    @discardableResult
    mutating func interrupt(at time: TimeInterval) -> [SessionEffect] {
        send(.interrupted(at: time))
    }

    /// トラックパッドを押し込んだ
    @discardableResult
    mutating func click(at time: TimeInterval) -> [SessionEffect] {
        send(.click(at: time))
    }

    @discardableResult
    mutating func tick(at time: TimeInterval) -> [SessionEffect] {
        send(.tick(at: time))
    }

    /// マスをタップする（time に置き、0.08 秒後に離す）。置いたときと離したときの出力をまとめて返す
    @discardableResult
    mutating func tap(_ cell: Int, in shape: GridShape = .nine, at time: TimeInterval) -> [SessionEffect] {
        touch(on: cell, in: shape, at: time) + lift(at: time + 0.08)
    }

    /// 2本指を横に滑らせて離す（dx が負なら左へ。time から 0.2 秒）
    @discardableResult
    mutating func swipe(dx: Double, dy: Double = 0, at time: TimeInterval) -> [SessionEffect] {
        var effects = setFingers([(1, 0.4, 0.5), (2, 0.6, 0.5)], at: time)
        effects += setFingers([(1, 0.4 + dx / 2, 0.5 + dy / 2), (2, 0.6 + dx / 2, 0.5 + dy / 2)], at: time + 0.05)
        effects += setFingers([(1, 0.4 + dx, 0.5 + dy), (2, 0.6 + dx, 0.5 + dy)], at: time + 0.1)
        effects += liftAll(at: time + 0.2)
        return effects
    }

    /// 指を置く・動かす（マスの中央へ）
    @discardableResult
    mutating func touch(_ id: Int = 1, on cell: Int, in shape: GridShape = .nine, at time: TimeInterval) -> [SessionEffect] {
        let point = Pad.center(cell, in: shape)
        return touch(id, x: point.x, y: point.y, at: time)
    }

    @discardableResult
    mutating func touch(_ id: Int = 1, x: Double, y: Double, at time: TimeInterval) -> [SessionEffect] {
        fingers[id] = (x, y)
        return sendFrame(at: time)
    }

    /// 触れている指をまとめて置き換える（2本指のスワイプなど）
    @discardableResult
    mutating func setFingers(_ points: [(id: Int, x: Double, y: Double)], at time: TimeInterval) -> [SessionEffect] {
        fingers = [:]
        for point in points {
            fingers[point.id] = (point.x, point.y)
        }
        return sendFrame(at: time)
    }

    @discardableResult
    mutating func lift(_ id: Int = 1, at time: TimeInterval) -> [SessionEffect] {
        fingers[id] = nil
        return sendFrame(at: time)
    }

    @discardableResult
    mutating func liftAll(at time: TimeInterval) -> [SessionEffect] {
        fingers.removeAll()
        return sendFrame(at: time)
    }

    /// いまの指をそのまま送り直す（トラックパッドは触れている間フレームを送り続ける）
    @discardableResult
    mutating func sendFrame(at time: TimeInterval) -> [SessionEffect] {
        let points = fingers.keys.sorted().compactMap { id in
            fingers[id].map { TouchPoint(id: id, x: $0.x, y: $0.y) }
        }
        return send(.touches(TouchFrame(timestamp: time, points: points)))
    }
}

extension Array where Element == SessionEffect {
    /// requestTick を除いたもの（タイマーの依頼を気にしないテスト用）
    var visible: [SessionEffect] {
        filter {
            if case .requestTick = $0 { return false }
            return true
        }
    }

    var executions: [SessionEffect] {
        filter {
            if case .execute = $0 { return true }
            return false
        }
    }

    var tickRequests: [TimeInterval] {
        compactMap {
            if case .requestTick(let time) = $0 { return time }
            return nil
        }
    }

    var showsHUD: Bool {
        contains {
            if case .showHUD = $0 { return true }
            return false
        }
    }

    /// showHUD と updateHUD で出した HUD の中身（並び順）
    var hudStates: [SessionHUDState] {
        compactMap {
            switch $0 {
            case .showHUD(let state), .updateHUD(let state): state
            default: nil
            }
        }
    }

    var hapticEvents: [HapticEvent] {
        compactMap {
            if case .haptic(let event) = $0 { return event }
            return nil
        }
    }

    var endReason: SessionEndReason? {
        compactMap {
            if case .sessionEnded(let reason) = $0 { return reason }
            return nil
        }.last
    }
}
