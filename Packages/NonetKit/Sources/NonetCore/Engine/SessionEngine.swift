// 担当: engine
// ボードを開いてから閉じるまで（セッション）の状態遷移。時間とタッチを入力として受け、
// HUD・触覚・実行などの出力を返す純粋なロジックにする（docs/architecture.md の「操作の仕様」）。
// 公開 API は engine 担当が決めてよい（NonetController だけが使う）。
import Foundation

// MARK: - 設定

/// 1回のセッションで使う設定。開くときに渡し、そのセッションの間は変わらない
public struct SessionConfiguration: Equatable, Sendable {
    /// 指が触れないままこの秒数が過ぎたら閉じる。ボードは閉じるまで出たまま（読んでから押せる）だが、
    /// 開いている間はポインタを止めているので、開いたまま忘れても Mac が固まったように見えないようにする。
    /// 9つの名前を読むのに 3〜5 秒。迷っても足りる長さ
    public static let defaultIdleTimeout: TimeInterval = 12
    /// これを超えたセッションは終える（指が離れたフレームを取りこぼしたときの安全装置）
    public static let defaultMaxDuration: TimeInterval = 60
    /// 置いた指がここまで動いたら、タップではなく「滑らせた」とみなす（トラックパッドを 1 とした割合。縦横それぞれ。
    /// 幅 13cm ほどで 6mm ほど）。タップでも指は少し滑る（2mm ほど）。滑らせた指は、離しても実行しない
    public static let defaultTapTravel = 0.05
    /// 2本指をここまで横に動かしたら、ページを送る（トラックパッドを 1 とした割合。幅 13cm ほどで 1.5cm ほど）
    public static let defaultSwipeTravel = 0.12
    /// 2本指の動きを「横」とみなす、縦に対する横の比（斜めのスワイプでは送らない）
    public static let swipeDominance = 1.5

    /// 前面アプリで使うページの数（resolvedPages の数）。1 未満は 1 とみなす
    public var pageCount: Int
    /// マスの境界で今のマスを保つ余裕（トラックパッド全体を 1 とした割合）
    public var hysteresis: Double
    /// タップしても実行しない、内側の境界の線の片側の幅（GridMapper.boundaryBand）
    public var boundaryBand: Double
    public var idleTimeout: TimeInterval
    public var maxDuration: TimeInterval
    /// ページごとの、中身のあるマス。nil や範囲外のページは、すべてのマスに中身があるとみなす。
    /// 空きマスをタップしても実行しない（rejected の触覚。ボードは開いたまま）
    public var occupiedCells: [Set<Int>]?
    /// ページごとの、もう一度タップして確かめてから実行するマス（`Cell.requiresHold`。送信・録画のように取り消せないもの）。
    /// nil や範囲外のページは、どのマスもふつう
    public var confirmCells: [Set<Int>]?
    /// ページごとの、マスの升目（ボタンの数。PageLayout.gridShape）。nil や範囲外のページは 3×3
    public var pageShapes: [GridShape]?
    public var tapTravel: Double
    public var swipeTravel: Double

    public init(
        pageCount: Int = 1,
        hysteresis: Double = GridMapper.defaultHysteresis,
        boundaryBand: Double = GridMapper.defaultBoundaryBand,
        idleTimeout: TimeInterval = SessionConfiguration.defaultIdleTimeout,
        maxDuration: TimeInterval = SessionConfiguration.defaultMaxDuration,
        occupiedCells: [Set<Int>]? = nil,
        confirmCells: [Set<Int>]? = nil,
        pageShapes: [GridShape]? = nil,
        tapTravel: Double = SessionConfiguration.defaultTapTravel,
        swipeTravel: Double = SessionConfiguration.defaultSwipeTravel
    ) {
        self.pageCount = pageCount
        self.hysteresis = hysteresis
        self.boundaryBand = boundaryBand
        self.idleTimeout = idleTimeout
        self.maxDuration = maxDuration
        self.occupiedCells = occupiedCells
        self.confirmCells = confirmCells
        self.pageShapes = pageShapes
        self.tapTravel = tapTravel
        self.swipeTravel = swipeTravel
    }

    /// 範囲外の値を直したもの。エンジンはセッションの開始時にこれを使う
    public var sanitized: SessionConfiguration {
        var result = self
        result.pageCount = max(pageCount, 1)
        result.maxDuration = maxDuration.isFinite && maxDuration > 0 ? maxDuration : Self.defaultMaxDuration
        result.idleTimeout = idleTimeout.isFinite && idleTimeout > 0 ? idleTimeout : Self.defaultIdleTimeout
        let grid = grid(forPage: 0)
        result.hysteresis = grid.hysteresis
        result.boundaryBand = grid.boundaryBand
        result.tapTravel = tapTravel.isFinite && tapTravel > 0 ? tapTravel : Self.defaultTapTravel
        result.swipeTravel = swipeTravel.isFinite && swipeTravel > 0 ? swipeTravel : Self.defaultSwipeTravel
        return result
    }

    /// page（resolvedPages での位置）の升目。ボードはトラックパッドの全面に重なる（外側に使わない枠は無い）
    public func shape(forPage page: Int) -> GridShape {
        pageShapes.flatMap { $0.indices.contains(page) ? $0[page] : nil } ?? .nine
    }

    /// page の升目で、指の位置をマスに分けるもの
    func grid(forPage page: Int) -> GridMapper {
        GridMapper(hysteresis: hysteresis, insets: .zero, boundaryBand: boundaryBand, shape: shape(forPage: page))
    }
}

// MARK: - 入力と出力

/// エンジンへの入力。時刻はすべて Scheduler.now と同じ時計の秒
public enum SessionInput: Equatable, Sendable {
    /// ボードを開く（呼ぶ合図を NonetController が見つけ、開いてよいと決めた）。
    /// セッション中なら、そのセッションを何も実行せずに終えてから開く。
    /// 開いたときに触れている指は、いったん離れるまで無視する（ボードを見る前に置いた指では押さない）
    case open(at: TimeInterval, configuration: SessionConfiguration)
    /// 開いている間に、呼ぶ合図をもう一度した（何もせずに閉じる）
    case close(at: TimeInterval)
    /// 開いている間に、キーや修飾キーが押された・マウスやホイールを使った
    case interrupted(at: TimeInterval)
    /// 開いている間に、トラックパッドを押し込んだ（クリック）。指の下のマスを押す（滑らせた後でも）
    case click(at: TimeInterval)
    /// トラックパッドのフレーム。セッションの外でも渡す（開いたときに触れている指を知っておくため）
    case touches(TouchFrame)
    /// requestTick で頼まれた時刻が来た。多少早くても遅くてもよい
    case tick(at: TimeInterval)
}

public enum SessionEndReason: Equatable, Sendable {
    /// マスを押して実行した
    case executed
    /// 呼ぶ合図をもう一度して閉じた
    case dismissed
    /// キーや修飾キーが押された・マウスやホイールを使った・開いている間にもう一度開いた
    case interrupted
    /// 触れないまま idleTimeout が過ぎた・maxDuration を超えた
    case timeout
}

/// 表示中の HUD の中身
public struct SessionHUDState: Equatable, Sendable {
    /// resolvedPages での位置
    public var page: Int
    /// 指の下のマス。指が触れていない・2本以上の指が触れているときは nil
    public var highlightedCell: Int?
    /// 指を置いたまま動かしていない（いま離すと highlightedCell を押す）。滑らせた後は false（離しても押さない。
    /// 押すには、押し込むか、離してからタップする）
    public var isPressed: Bool
    /// 置いた指が、マスとマスの境目の線の上にある（どちらを狙ったか分からないので、離しても押さない）
    public var isOnBoundary: Bool
    /// 1回押して、確かめを待っているマス（confirmCells のマス。もう一度押すと実行する）。無ければ nil
    public var armedCell: Int?
    /// 最後にページを送った向き（右は次、左は前のページ）。HUD は、切り替わったときにこの向きへボードを送る。
    /// このセッションでまだ送っていなければ nil
    public var lastTurn: PageEdge?

    public init(
        page: Int,
        highlightedCell: Int? = nil,
        isPressed: Bool = false,
        isOnBoundary: Bool = false,
        armedCell: Int? = nil,
        lastTurn: PageEdge? = nil
    ) {
        self.page = page
        self.highlightedCell = highlightedCell
        self.isPressed = isPressed
        self.isOnBoundary = isOnBoundary
        self.armedCell = armedCell
        self.lastTurn = lastTurn
    }
}

/// エンジンからの出力。並び順どおりに処理する
public enum SessionEffect: Equatable, Sendable {
    /// セッションが始まった。ポインタの抑止を始め（ポインタはその場に止める）、キーボードを見始める
    case beginPointerSuppression
    /// ポインタの抑止をやめる。必ず sessionEnded の直前に来る。dropsLateClicks なら、やめた直後の短い間に届く
    /// クリックの「押す」も捨ててもらう（終わる直前に指が離れた・置いたばかりの指がまだ触れているとき。
    /// その指の「タップでクリック」が抑止の後に届くことがある。SessionEngine.lateClickWindow）
    case endPointerSuppression(dropsLateClicks: Bool)
    /// HUD を出す
    case showHUD(SessionHUDState)
    /// 表示中の HUD のページ・ハイライト・確かめ待ちが変わった
    case updateHUD(SessionHUDState)
    case hideHUD
    /// activation（開いた）・boundary（滑らせた指がマスの境目をまたいだ）・pageChange・holdReady（確かめ待ちになった）・
    /// rejected（押せない場所を押した・送る先のページが無い）だけを出す。execute の触覚は、実際に何かを実行したときに controller が鳴らす
    case haptic(HapticEvent)
    /// マスを実行する。occupiedCells で空きと分かっているマスには出さない。
    /// それ以外の空きマス・ライセンス・練習モード・トーストの判断は controller がする
    case execute(page: Int, cell: Int)
    /// この時刻に tick を渡してほしい。前の依頼を置き換える（タイマーは常に1つでよい）
    case requestTick(at: TimeInterval)
    /// セッションが終わった。待っている tick は取り消してよい
    case sessionEnded(SessionEndReason)
}

// MARK: - エンジン

/// 1回のセッション（ボードを開いてから、閉じるまで）の状態遷移。docs/architecture.md の「操作の仕様」を受け持つ。
/// 時刻はすべて入力で受け取り、タイマーも持たない（同じ入力には必ず同じ出力を返す）。
///
/// 操作の決まり（覚えることは3つ: 呼ぶ・読む・押す）:
/// - ボードは、閉じるまで出たまま。開いている間、トラックパッドの全面がボードに重なる（左上のマスは、トラックパッドの左上）
/// - 1本の指を置くと、その下のマスが光る。動かさずに離す（タップ）と、そのマスを実行して閉じる
/// - 置いた指を滑らせると、光るマスがついてくるが、離しても実行しない（押すには、押し込むか、離してからタップする）
/// - 2本の指を横に滑らせると、ページを送る（すべてのページが1つの輪）
/// - 呼ぶ合図をもう一度する・キーを押す・マウスを使う・触れないまま時間が過ぎると、何もせずに閉じる
///
/// NonetController からの使い方:
/// - トラックパッド・キーボード・tick を `handle(_:)` に渡し、返ってきた出力を並び順どおりに処理する
/// - トラックパッドのフレームはセッションの外でも渡す。セッションの外では何も出力しない
/// - 呼ぶ合図（MultiFingerTapRecognizer）を見つけたら、開いてよければ `.open` を、開いていれば `.close` を渡す
/// - `requestTick(at:)` を受けたら、その時刻に `.tick` を渡す。時刻を過ぎた入力が来れば、エンジンはその時刻までに起きるべきことを先に処理する
public struct SessionEngine: Sendable {
    /// セッションの終わりの前のこの秒数のうちに指が離れた（一部の指を含む）か、この秒数より新しい指がまだ触れていれば、
    /// その指の「タップでクリック」が抑止の後に届きうるとみなす（endPointerSuppression の dropsLateClicks）
    public static let lateClickWindow: TimeInterval = 0.5

    /// 入力で受け取った最新の時刻。時刻が戻った入力は、この時刻に起きたものとして扱う
    private var clock: TimeInterval = -.infinity
    private var tracker = FingerTracker()
    private var session: SessionState?
    private var requestedTick: TimeInterval?

    public init() {}

    /// セッション中
    public var isInSession: Bool { session != nil }

    /// いまのページ（resolvedPages での位置）。セッション外は nil
    public var pageIndex: Int? { session?.page }

    /// 表示中の HUD。セッション外は nil
    public var hud: SessionHUDState? { session?.hudState }

    public mutating func handle(_ input: SessionInput) -> [SessionEffect] {
        var effects: [SessionEffect] = []
        var isTick = false
        switch input {
        case .open(let time, let configuration):
            advance(to: time, effects: &effects)
            if session != nil {
                session?.end(.interrupted, now: clock, effects: &effects)
                finishIfEnded()
            }
            if !clock.isFinite { clock = 0 }
            session = SessionState(configuration: configuration.sanitized, start: clock, tracker: tracker)
            session?.open(effects: &effects)
        case .close(let time):
            advance(to: time, effects: &effects)
            session?.end(.dismissed, now: clock, effects: &effects)
        case .interrupted(let time):
            advance(to: time, effects: &effects)
            session?.end(.interrupted, now: clock, effects: &effects)
        case .click(let time):
            advance(to: time, effects: &effects)
            session?.click(now: clock, effects: &effects)
        case .touches(let frame):
            advance(to: frame.timestamp, effects: &effects)
            let change = tracker.apply(frame.points, at: clock)
            session?.apply(change, tracker: tracker, now: clock, effects: &effects)
        case .tick(let time):
            isTick = true
            advance(to: time, effects: &effects)
        }
        session?.fireDeadlines(now: clock, effects: &effects)
        finishIfEnded()
        requestNextTick(force: isTick, effects: &effects)
        return effects
    }

    /// 時刻を進め、その時刻までに期限が来たもの（時間切れ）を入力より先に処理する
    private mutating func advance(to time: TimeInterval, effects: inout [SessionEffect]) {
        if time.isFinite, !(time < clock) {
            clock = time
        }
        session?.fireDeadlines(now: clock, effects: &effects)
        finishIfEnded()
    }

    private mutating func finishIfEnded() {
        guard session?.isEnded == true else { return }
        session = nil
        requestedTick = nil
    }

    /// 期限が変わったときだけ頼む。tick を受けたときは、タイマーを使い切ったので必ず頼み直す
    private mutating func requestNextTick(force: Bool, effects: inout [SessionEffect]) {
        guard let deadline = session?.nextDeadline else {
            requestedTick = nil
            return
        }
        guard force || deadline != requestedTick else { return }
        requestedTick = deadline
        effects.append(.requestTick(at: deadline))
    }
}
