// 担当: ui-shell。デモ動画の台本（App/DemoMode.swift の --demo-script・--demo-script-file）。テストできるように NonetUI に置く
import CoreGraphics
import Foundation

/// デモ動画で見せる指の動き。時刻（秒）と、そのとき触れている指の位置（x は左が 0、y は手前が 0。TouchPoint と同じ）の並びで、
/// 間は滑らかにつなぐ（指の数が同じ行の間だけ。数が変わる行では、そこで指を置き直す）。指の無い行からは、次の行まで離している。
/// デモはこの指をそのまま本物の操作のロジックに入れる（4本指のタップで開く・1本指のタップで押す・2本指の横スワイプでページを送る）。
///
/// 内蔵の台本（builtIn）は、1つのアプリ（--demo-app。既定は Xcode）のまま3回開き、1回に1つずつ見せる:
/// 1. 4本指のタップで開き、ボードを読む間を置いて、上の段の真ん中のボタンをタップして実行する
/// 2. 開いて、2本指を左へスワイプして次のページへ送り、左のボタンをタップして実行する
/// 3. 開いて、何も押さずに、もう一度4本指のタップで閉じる（何も実行しない）
/// どのボタンが何をするかは設定しだい。初回の設定のままなら、Xcode の上の段の真ん中は「実行」。
/// 直すときは、ShellDemoScriptTests が本物の操作のロジックに通して確かめる
public struct DemoScript: Equatable, Sendable {
    public struct Key: Equatable, Sendable {
        public var time: TimeInterval
        /// 触れている指（空なら離している）
        public var points: [CGPoint]

        public init(time: TimeInterval, points: [CGPoint] = []) {
            self.time = time
            self.points = points
        }

        /// 指1本（nil なら離している）
        public init(time: TimeInterval, point: CGPoint?) {
            self.init(time: time, points: point.map { [$0] } ?? [])
        }
    }

    /// 読めない・検査に落ちた台本の理由（デモは、これを標準エラーに書いて始めずに終える）
    public struct Problem: Error, Equatable, Sendable, CustomStringConvertible {
        public var description: String

        public init(_ description: String) {
            self.description = description
        }
    }

    public let keys: [Key]

    /// 並びをそのまま持つ（検査しない）。ファイルの台本は init(json:)・init(contentsOf:) で読み、検査を通す
    init(keys: [Key]) {
        self.keys = keys
    }

    /// 4本指のタップの指の位置（人差し指から小指までの、ゆるい弧）
    public static let fourFingers: [CGPoint] = [
        CGPoint(x: 0.3, y: 0.46), CGPoint(x: 0.43, y: 0.58), CGPoint(x: 0.56, y: 0.58), CGPoint(x: 0.69, y: 0.48),
    ]

    /// time 秒に points の指を置いて、duration 秒後に離す（タップ）
    static func tap(at time: TimeInterval, _ points: [CGPoint], duration: TimeInterval = 0.12) -> [Key] {
        [Key(time: time, points: points), Key(time: time + duration, points: points), Key(time: time + duration)]
    }

    public static let builtIn = DemoScript(keys:
        [Key(time: 0)]
        // 1. 開いて、読んで、上の段の真ん中のボタンをタップする
        + tap(at: 0.8, fourFingers)
        + tap(at: 2.6, [CGPoint(x: 0.5, y: 0.83)])
        // 2. 開いて、2本指を左へスワイプして次のページへ。左のボタンをタップする
        + tap(at: 4.2, fourFingers)
        + [
            Key(time: 5.4, points: [CGPoint(x: 0.62, y: 0.5), CGPoint(x: 0.74, y: 0.56)]),
            Key(time: 5.75, points: [CGPoint(x: 0.34, y: 0.5), CGPoint(x: 0.46, y: 0.56)]),
            Key(time: 5.75),
        ]
        + tap(at: 7.2, [CGPoint(x: 0.17, y: 0.5)])
        // 3. 開いて、何も押さずに、もう一度4本指のタップで閉じる
        + tap(at: 8.8, fourFingers)
        + tap(at: 10.4, fourFingers)
        + [Key(time: 11.4)]
    )

    // MARK: - ファイルの台本

    /// JSON の台本を読む（--demo-script-file。見本は scripts/demo/）。形は [[秒, x, y], [秒, x1, y1, x2, y2], [秒], …] で、
    /// x・y は指の数だけ並べる。x・y の無い行は指を離す。
    /// 読めない・検査（problem(in:)）に落ちたら、理由を投げる
    public init(json data: Data) throws {
        let rows: [[Double]]
        do {
            rows = try JSONDecoder().decode([[Double]].self, from: data)
        } catch {
            throw Problem("JSON を [[秒, x, y], [秒], …] の形（数だけ）で読めません\(Self.place(of: error))")
        }
        var keys: [Key] = []
        for (index, row) in rows.enumerated() {
            guard row.count % 2 == 1 else {
                throw Problem("\(index + 1) 行目: [秒, x, y, …] か [秒] で書く（数が \(row.count) 個あります）")
            }
            let points = stride(from: 1, to: row.count, by: 2).map { CGPoint(x: row[$0], y: row[$0 + 1]) }
            keys.append(Key(time: row[0], points: points))
        }
        if let problem = Self.problem(in: keys) {
            throw Problem(problem)
        }
        self.keys = keys
    }

    public init(contentsOf url: URL) throws {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw Problem("ファイルを読めません（\(error.localizedDescription)）")
        }
        try self.init(json: data)
    }

    /// JSON のどの行で読めなくなったか（分かるときだけ。「（3 行目）」）
    private static func place(of error: any Error) -> String {
        let context: DecodingError.Context? = switch error {
        case DecodingError.typeMismatch(_, let context), DecodingError.valueNotFound(_, let context): context
        default: nil
        }
        guard let row = context?.codingPath.first?.intValue else { return "" }
        return "（\(row + 1) 行目）"
    }

    /// 1つの行に置ける指の数の上限
    static let maxFingers = 5

    /// 台本として流せない並びなら、その理由（最初に見つけた1つ）。流せるなら nil
    /// - 時刻は 0 以上で、前の行より戻らない（同じ時刻は並べてよい: 指を離す瞬間）
    /// - x・y は 0〜1（トラックパッドの中）。指は maxFingers 本まで
    /// - 指を置く行が1つはあり、最後の行は指を離している（触れたままで終わると、台本の後も指が残る）
    static func problem(in keys: [Key]) -> String? {
        guard !keys.isEmpty else { return "行がありません" }
        var previous = 0.0
        for (index, key) in keys.enumerated() {
            let row = "\(index + 1) 行目"
            guard key.time.isFinite, key.time >= 0 else { return "\(row): 時刻は 0 以上の秒で書く" }
            guard key.time >= previous else { return "\(row): 時刻（\(key.time) 秒）が前の行（\(previous) 秒）より戻っています" }
            previous = key.time
            guard key.points.count <= maxFingers else { return "\(row): 指は \(maxFingers) 本まで" }
            if key.points.contains(where: { !(0...1).contains($0.x) || !(0...1).contains($0.y) }) {
                return "\(row): x と y は 0〜1 で書く（x は左が 0、y は手前が 0）"
            }
        }
        guard keys.contains(where: { !$0.points.isEmpty }) else { return "指を置く行（[秒, x, y]）がありません" }
        guard keys.last?.points.isEmpty == true else { return "最後の行は [秒] にして、指を離して終える" }
        return nil
    }

    // MARK: - 流す

    public var duration: TimeInterval { keys.last?.time ?? 0 }

    /// time 秒に触れている指の位置。離している間と、最初の行より前・最後の行から後は空
    public func sample(at time: TimeInterval) -> [CGPoint] {
        guard let first = keys.first, time >= first.time, time < duration else { return [] }
        // 同じ時刻の Key が並ぶとき（指を離す瞬間）は、後ろのものが次の区間の始まり
        var index = 0
        for (i, key) in keys.enumerated() where key.time <= time {
            index = i
        }
        guard index + 1 < keys.count else { return [] }
        let start = keys[index].points
        let end = keys[index + 1]
        // 指の数が変わる行へは、つながない（次の行の時刻まで、いまの指のまま）
        guard !start.isEmpty, end.points.count == start.count else { return start }
        let span = end.time - keys[index].time
        guard span > 0 else { return start }
        let progress = (time - keys[index].time) / span
        // ゆっくり動き出して、ゆっくり止まる
        let eased = progress * progress * (3 - 2 * progress)
        return zip(start, end.points).map { from, to in
            CGPoint(x: from.x + (to.x - from.x) * eased, y: from.y + (to.y - from.y) * eased)
        }
    }
}
