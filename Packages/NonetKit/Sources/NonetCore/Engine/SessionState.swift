// 担当: engine
// SessionEngine の1セッション分の状態と、操作の仕様（docs/architecture.md の 5.）の規則
import Foundation

/// 1回のセッション。ボードを開いてから、閉じるまで。その間に、指は何度でも置いて離せる
struct SessionState: Sendable {
    private let configuration: SessionConfiguration
    private let start: TimeInterval
    private(set) var page = 0
    private var endReason: SessionEndReason?
    /// HUD を出している（開いてから、閉じるまで）
    private var isHUDVisible = false
    /// 最後に HUD に出した中身（変わったときだけ updateHUD を出す）
    private var shownState: SessionHUDState?
    /// いまのタッチ（最初の指が触れてから、すべての指が離れるまで）。触れていなければ nil
    private var touch: Touch?
    /// 1回押して、確かめを待っているマス（confirmCells のマス）
    private var armedCell: Int?
    /// 最後にページを送った向き（SessionHUDState.lastTurn）
    private var lastTurn: PageEdge?
    /// 触れていない時間を数え始めた時刻（開いた時刻か、最後にすべての指が離れた時刻）。触れている間は数えない
    private var idleSince: TimeInterval
    /// 指が触れている
    private var isTouching: Bool
    /// いまのタッチの最初の指が触れた時刻（遅れて届くクリックの判断に使う）
    private var touchStart: TimeInterval
    /// すべての指が離れた時刻（遅れて届くクリックの判断に使う）
    private var lastLiftAt: TimeInterval?
    /// 開いている間に、指を置き足した・一部の指を離した最後の時刻（遅れて届くクリックの判断に使う。
    /// その指のタップ（2本指なら副ボタンのクリック）が、抑止をやめた後に届くことがある）
    private var lastFingerChangeAt: TimeInterval?
    /// 直前のフレームで触れていた指の数（指が減ったことを見る）
    private var fingerCount: Int

    /// 1つのタッチ（最初の指が触れてから、すべての指が離れるまで）が何をしているか
    private enum Gesture: Equatable, Sendable {
        /// 1本の指を置いたまま、動かしていない。離すと landing のマスを押す
        case press
        /// 1本の指を滑らせた。光るマスはついてくるが、離しても押さない（押し込めば押す）
        case slide
        /// 2本の指（ページを送る）。turned は、このタッチでもう送ったか（1回のスワイプで送るのは1ページ）
        case swipe(originX: Double, originY: Double, turned: Bool)
        /// 数えない: 開いたときにもう触れていた・3本以上の指（呼ぶ合図など）・押し込んで押した後
        case ignored
    }

    private struct Touch: Sendable {
        var gesture: Gesture
        /// 最初に置いた指と、その位置（タップか滑らせたかを、ここからの動きで見分ける）
        var fingerID: Int
        var originX: Double
        var originY: Double
        /// 光っているマス（press の間は置いたマスのまま。slide ではついてくる）
        var cell: Int
        /// 指のいまの位置が、境目の線の上（press では置いた位置）
        var isOnBoundary: Bool
    }

    /// configuration は sanitized 済みのもの
    init(configuration: SessionConfiguration, start: TimeInterval, tracker: FingerTracker) {
        self.configuration = configuration
        self.start = start
        idleSince = start
        isTouching = tracker.isTouching
        touchStart = tracker.isTouching ? tracker.gestureStart : start
        fingerCount = tracker.count
        if let finger = tracker.fingers.first {
            // 開いたときに触れている指は、いったん離れるまで数えない（ボードを見る前に置いた指では押さない）
            touch = Touch(gesture: .ignored, fingerID: finger.id, originX: finger.x, originY: finger.y, cell: 0, isOnBoundary: false)
        }
    }

    var isEnded: Bool { endReason != nil }

    /// いまのページの升目（ボタンの数でページごとに違う）
    private var grid: GridMapper { configuration.grid(forPage: page) }

    var hudState: SessionHUDState {
        var state = SessionHUDState(page: page, armedCell: armedCell, lastTurn: lastTurn)
        guard let touch else { return state }
        switch touch.gesture {
        case .press:
            state.highlightedCell = touch.cell
            state.isPressed = !touch.isOnBoundary
            state.isOnBoundary = touch.isOnBoundary
        case .slide:
            state.highlightedCell = touch.cell
            state.isOnBoundary = touch.isOnBoundary
        case .swipe, .ignored:
            break
        }
        return state
    }

    private var timeoutAt: TimeInterval { start + configuration.maxDuration }

    /// 触れないまま閉じる時刻。触れている間は nil
    private var idleDeadline: TimeInterval? {
        isTouching ? nil : idleSince + configuration.idleTimeout
    }

    /// 次に tick がほしい時刻
    var nextDeadline: TimeInterval? {
        guard endReason == nil else { return nil }
        return [idleDeadline, timeoutAt].compactMap { $0 }.min()
    }

    // MARK: 開く・時間

    /// 開いた: ポインタの抑止を始め、HUD をすぐに出し、触覚で知らせる
    mutating func open(effects: inout [SessionEffect]) {
        effects.append(.beginPointerSuppression)
        isHUDVisible = true
        shownState = hudState
        effects.append(.showHUD(hudState))
        effects.append(.haptic(.activation))
    }

    /// HUD の中身が変わっていれば updateHUD を出す。変わったら true
    @discardableResult
    private mutating func refreshHUD(effects: inout [SessionEffect]) -> Bool {
        let state = hudState
        guard isHUDVisible, state != shownState else { return false }
        shownState = state
        effects.append(.updateHUD(state))
        return true
    }

    private mutating func hideHUD(effects: inout [SessionEffect]) {
        guard isHUDVisible else { return }
        isHUDVisible = false
        shownState = nil
        effects.append(.hideHUD)
    }

    /// now までに期限が来たものを処理する。期限ちょうどは「来た」とみなす
    mutating func fireDeadlines(now: TimeInterval, effects: inout [SessionEffect]) {
        guard endReason == nil else { return }
        if now >= timeoutAt {
            end(.timeout, now: now, effects: &effects)
        } else if let deadline = idleDeadline, now >= deadline {
            end(.timeout, now: now, effects: &effects)
        }
    }

    /// HUD を閉じ、ポインタの抑止をやめて終える
    mutating func end(_ reason: SessionEndReason, now: TimeInterval, effects: inout [SessionEffect]) {
        guard endReason == nil else { return }
        hideHUD(effects: &effects)
        effects.append(.endPointerSuppression(dropsLateClicks: mayClickLate(at: now)))
        effects.append(.sessionEnded(reason))
        endReason = reason
    }

    /// now に終えると、指の「タップでクリック」が抑止の後に届きうるか（SessionEngine.lateClickWindow）。
    /// まだ触れている指は、置いてから長ければタップにならない
    private func mayClickLate(at now: TimeInterval) -> Bool {
        let window = SessionEngine.lateClickWindow
        if isTouching, now - touchStart < window { return true }
        if let lastLiftAt, now - lastLiftAt < window { return true }
        if let lastFingerChangeAt, now - lastFingerChangeAt < window { return true }
        return false
    }

    // MARK: トラックパッド

    mutating func apply(_ change: FingerTracker.Change, tracker: FingerTracker, now: TimeInterval, effects: inout [SessionEffect]) {
        guard endReason == nil else { return }
        switch change {
        case .none:
            return
        case .began:
            begin(tracker, now: now, effects: &effects)
        case .restarted:
            // 離すと同時に置いた指: 前のタッチを終え（押していれば実行して閉じる）、開いたままなら新しいタッチを始める
            lift(now: now, effects: &effects)
            if endReason == nil {
                begin(tracker, now: now, effects: &effects)
            }
        case .moved:
            if tracker.count < fingerCount || !tracker.placedInLastFrame.isEmpty {
                lastFingerChangeAt = now
            }
            fingerCount = tracker.count
            follow(tracker, effects: &effects)
        case .ended:
            lift(now: now, effects: &effects)
        }
    }

    /// 新しいタッチが始まった。1本なら、その下のマスを光らせる
    private mutating func begin(_ tracker: FingerTracker, now: TimeInterval, effects: inout [SessionEffect]) {
        guard let finger = tracker.fingers.first else { return }
        isTouching = true
        touchStart = now
        fingerCount = tracker.count
        var next = Touch(gesture: .ignored, fingerID: finger.id, originX: finger.x, originY: finger.y, cell: 0, isOnBoundary: false)
        switch tracker.count {
        case 1:
            next.gesture = .press
            next.cell = grid.cell(x: finger.x, y: finger.y)
            next.isOnBoundary = grid.isInBoundaryBand(x: finger.x, y: finger.y)
        case 2:
            let center = Self.center(of: tracker.fingers)
            next.gesture = .swipe(originX: center.x, originY: center.y, turned: false)
        default:
            break
        }
        touch = next
        refreshHUD(effects: &effects)
    }

    /// タッチが続いている: 指の数と動きで、押す・滑らせる・ページを送るを見分ける
    private mutating func follow(_ tracker: FingerTracker, effects: inout [SessionEffect]) {
        guard var current = touch else { return }
        let haptic = advance(&current, tracker: tracker)
        touch = current
        refreshHUD(effects: &effects)
        if let haptic {
            effects.append(.haptic(haptic))
        }
    }

    /// タッチを1フレーム進める。鳴らす触覚があれば返す
    private mutating func advance(_ current: inout Touch, tracker: FingerTracker) -> HapticEvent? {
        if tracker.gestureMaxFingers >= 3 {
            // 3本以上は数えない（呼ぶ合図・Mission Control など）。指が減っても、このタッチでは何もしない
            current.gesture = .ignored
            return nil
        }
        switch current.gesture {
        case .ignored:
            return nil
        case .press, .slide:
            if tracker.count >= 2 {
                let center = Self.center(of: tracker.fingers)
                current.gesture = .swipe(originX: center.x, originY: center.y, turned: false)
                return nil
            }
            guard let finger = tracker.fingers.first(where: { $0.id == current.fingerID }) else {
                current.gesture = .ignored
                return nil
            }
            if current.gesture == .press,
               abs(finger.x - current.originX) > configuration.tapTravel || abs(finger.y - current.originY) > configuration.tapTravel {
                current.gesture = .slide
            }
            guard current.gesture == .slide else { return nil }
            let cell = grid.cell(x: finger.x, y: finger.y, current: current.cell)
            current.isOnBoundary = grid.isInBoundaryBand(x: finger.x, y: finger.y)
            guard cell != current.cell else { return nil }
            current.cell = cell
            // 滑らせた指がマスの境目をまたいだ
            return .boundary
        case .swipe(let originX, let originY, let turned):
            // 1本が先に離れた後は送らない（2本そろって動かしたときだけ）
            guard !turned, tracker.count == 2 else { return nil }
            let center = Self.center(of: tracker.fingers)
            let dx = center.x - originX
            let dy = center.y - originY
            guard abs(dx) >= configuration.swipeTravel, abs(dx) >= abs(dy) * SessionConfiguration.swipeDominance else { return nil }
            current.gesture = .swipe(originX: originX, originY: originY, turned: true)
            // 指を左へ送ると、ボードも左へ動いて次のページが出る（紙を指で送るのと同じ向き）
            return turn(dx < 0 ? .right : .left)
        }
    }

    private static func center(of fingers: [FingerTracker.Finger]) -> (x: Double, y: Double) {
        guard !fingers.isEmpty else { return (0.5, 0.5) }
        let count = Double(fingers.count)
        return (fingers.reduce(0) { $0 + $1.x } / count, fingers.reduce(0) { $0 + $1.y } / count)
    }

    /// 右なら次、左なら前のページへ送る（すべてのページが1つの輪。最後の右は最初）。ページが1つなら、送れないと知らせる
    private mutating func turn(_ edge: PageEdge) -> HapticEvent {
        guard let next = edge.neighbor(of: page, in: 0..<configuration.pageCount) else { return .rejected }
        page = next
        lastTurn = edge
        armedCell = nil
        return .pageChange
    }

    // MARK: 押す・実行

    /// すべての指が離れた。1本の指を置いて、動かさずに離した（タップ）なら、そのマスを押す
    private mutating func lift(now: TimeInterval, effects: inout [SessionEffect]) {
        let ended = touch
        touch = nil
        isTouching = false
        fingerCount = 0
        lastLiftAt = now
        idleSince = now
        guard let ended, ended.gesture == .press else {
            refreshHUD(effects: &effects)
            return
        }
        press(ended.cell, isOnBoundary: ended.isOnBoundary, now: now, effects: &effects)
    }

    /// トラックパッドを押し込んだ（クリック）: 1本の指の下のマスを押す（滑らせた後でも）。
    /// 閉じなかったとき（空き・境目・確かめ待ち）は、その指を離しても、もう一度は押さない
    mutating func click(now: TimeInterval, effects: inout [SessionEffect]) {
        guard endReason == nil, var current = touch, current.gesture == .press || current.gesture == .slide else { return }
        current.gesture = .ignored
        touch = current
        press(current.cell, isOnBoundary: current.isOnBoundary, now: now, effects: &effects)
    }

    /// マスを押した。ふつうのマスは実行して閉じる。押せない場所（境目の線の上・空きマス）は、知らせるだけで開いたまま。
    /// 確かめるマス（confirmCells）は、1回目で確かめ待ちにして、同じマスをもう一度押したら実行する
    private mutating func press(_ cell: Int, isOnBoundary: Bool, now: TimeInterval, effects: inout [SessionEffect]) {
        if isOnBoundary || isEmptyCell(cell) {
            armedCell = nil
            refreshHUD(effects: &effects)
            effects.append(.haptic(.rejected))
            return
        }
        if isConfirmCell(cell), armedCell != cell {
            armedCell = cell
            refreshHUD(effects: &effects)
            effects.append(.haptic(.holdReady))
            return
        }
        hideHUD(effects: &effects)
        effects.append(.execute(page: page, cell: cell))
        end(.executed, now: now, effects: &effects)
    }

    /// 今のページで中身が無いと分かっているマス。分からなければ false（controller が判断する）
    private func isEmptyCell(_ cell: Int) -> Bool {
        guard let occupied = configuration.occupiedCells, occupied.indices.contains(page) else { return false }
        return !occupied[page].contains(cell)
    }

    /// 今のページで、もう一度押して確かめてから実行するマス（Cell.requiresHold）。分からなければ false
    private func isConfirmCell(_ cell: Int) -> Bool {
        guard let confirms = configuration.confirmCells, confirms.indices.contains(page) else { return false }
        return confirms[page].contains(cell)
    }
}
