// 担当: ui-shell。デモ動画の台本（DemoScript）を、本物の操作のロジック（MultiFingerTapRecognizer・SessionEngine）に通して確かめる
import CoreGraphics
import Foundation
import NonetCore
@testable import NonetUI
import Testing

@Suite("デモ動画の台本")
struct ShellDemoScriptTests {
    struct Replay {
        /// 実行したマス（「ページ:マス」）
        var executions: [String] = []
        var haptics: [HapticEvent] = []
        var ends: [SessionEndReason] = []
        /// 4本指のタップでボードを開いた時刻（指が離れたフレーム）
        var openedAt: [TimeInterval] = []
        /// 開いている間に、もう一度4本指でタップして閉じた時刻
        var closedAt: [TimeInterval] = []
        /// 開くたびに、その間に見せたページの移り変わり（どれも最初のページから）
        var pages: [[Int]] = []
    }

    /// 台本の指を 120Hz で入れ、呼ぶ合図（4本指のタップ）の判定と SessionEngine を NonetController と同じ順でつなぐ。
    /// フレームの作り方はデモ（App/DemoMode.swift）と同じ: 指の番号は並び順で、指が離れたら空のフレームを1回入れる。
    /// ページはどれも 3×3 で、全部のマスに中身があるものとする
    static func replay(_ script: DemoScript, pageCount: Int = 4) -> Replay {
        var engine = SessionEngine()
        var recognizer = MultiFingerTapRecognizer()
        let configuration = SessionConfiguration(pageCount: pageCount)
        var result = Replay()
        var nextTick: TimeInterval?
        var wasTouching = false

        func collect(_ effects: [SessionEffect]) {
            for effect in effects {
                switch effect {
                case .execute(let page, let cell): result.executions.append("\(page):\(cell)")
                case .haptic(let event): result.haptics.append(event)
                case .sessionEnded(let reason):
                    result.ends.append(reason)
                    nextTick = nil
                case .requestTick(let at): nextTick = at
                case .showHUD(let state): result.pages.append([state.page])
                case .updateHUD(let state):
                    if let shown = result.pages.indices.last, result.pages[shown].last != state.page {
                        result.pages[shown].append(state.page)
                    }
                default: break
                }
            }
        }

        var time = 0.0
        while time <= script.duration + 0.5 {
            if let due = nextTick, due <= time {
                nextTick = nil
                collect(engine.handle(.tick(at: time)))
            }
            var frame: TouchFrame?
            let points = script.sample(at: time)
            if !points.isEmpty {
                wasTouching = true
                frame = TouchFrame(timestamp: time, points: points.enumerated().map { index, point in
                    TouchPoint(id: index + 1, x: point.x, y: point.y, isTouching: true, majorAxis: 12)
                })
            } else if wasTouching {
                wasTouching = false
                frame = TouchFrame(timestamp: time, points: [])
            }
            if let frame {
                collect(engine.handle(.touches(frame)))
                // エンジンに渡した後で合図を見る（NonetController と同じ）。開いていれば何もせずに閉じ、閉じていれば開く
                if recognizer.apply(frame) {
                    if engine.isInSession {
                        result.closedAt.append(time)
                        collect(engine.handle(.close(at: time)))
                    } else {
                        result.openedAt.append(time)
                        collect(engine.handle(.open(at: time, configuration: configuration)))
                    }
                }
            }
            time += 1.0 / 120
        }
        return result
    }

    /// 指を置いた時刻（離していた後に、指のある行が来たところ）。fingers を渡せば、その本数で置いたものだけ
    static func touchStarts(_ script: DemoScript, fingers: Int? = nil) -> [TimeInterval] {
        script.keys.indices
            .filter { !script.keys[$0].points.isEmpty && ($0 == 0 || script.keys[$0 - 1].points.isEmpty) }
            .filter { fingers == nil || script.keys[$0].points.count == fingers }
            .map { script.keys[$0].time }
    }

    /// 収録に使う台本（scripts/demo/）
    static func recorded(_ name: String) throws -> DemoScript {
        try DemoScript(contentsOf: ShellInfoPlistTests.repositoryRoot.appending(path: "scripts/demo/\(name).json"))
    }

    /// JSON の台本を読めなかった理由。読めたら nil
    static func problem(_ json: String) -> String? {
        do {
            _ = try DemoScript(json: Data(json.utf8))
            return nil
        } catch {
            return "\(error)"
        }
    }

    // MARK: - 内蔵の台本

    @Test("内蔵の台本は3回開く: 上の段の真ん中のボタンを実行・2本指で次のページへ送って左のボタンを実行・何も押さずに、もう一度4本指のタップで閉じる")
    func theBuiltInScriptShowsTheThreeSessions() {
        let result = Self.replay(.builtIn)
        #expect(result.openedAt.count == 3)
        // 1回目は最初のページの上の段の真ん中（1）、2回目は次のページの左（3）。3回目は何も実行しない
        #expect(result.executions == ["0:1", "1:3"])
        #expect(result.ends == [.executed, .executed, .dismissed])
        // 開くたびに最初のページから。送るのは2回目の1回だけで、1回のスワイプで1ページ（指を左へ送ると次のページ）
        #expect(result.pages == [[0], [0, 1], [0]])
        // エンジンが鳴らすのは、開いた3回と、ページを送った1回だけ（押せない場所を押したり、送れなかったりはしない）
        #expect(result.haptics == [.activation, .activation, .pageChange, .activation])
        // 閉じるのは、3回目に開いた後の4本指のタップ
        #expect(result.closedAt.count == 1)
        if let closed = result.closedAt.first, let opened = result.openedAt.last {
            #expect(closed > opened)
        }
    }

    @Test("呼ぶ合図は、4本の指を動かさずに置いてすぐ離すタップ。指が離れたフレームで開く（開いていれば閉じる）")
    func opensWithAQuickFourFingerTap() {
        let script = DemoScript.builtIn
        let result = Self.replay(script)
        // 4本指を置くのは4回（3回開き、最後の1回は開いているボードを閉じる）。その間に、ボタンのタップが2回と、2本指のスワイプが1回
        let taps = Self.touchStarts(script, fingers: 4)
        #expect(taps == [0.8, 4.2, 8.8, 10.4])
        #expect(Self.touchStarts(script, fingers: 1) == [2.6, 7.2])
        #expect(Self.touchStarts(script, fingers: 2) == [5.4])
        #expect(Self.touchStarts(script) == [0.8, 2.6, 4.2, 5.4, 7.2, 8.8, 10.4])
        // 4本の指は、置いてから離すまで動かさない
        #expect(script.keys.filter { $0.points.count == 4 }.allSatisfy { $0.points == DemoScript.fourFingers })
        let toggled = (result.openedAt + result.closedAt).sorted()
        #expect(toggled.count == taps.count)
        for (start, toggledAt) in zip(taps, toggled) {
            // 置いてから離すまでは、合図の上限（置いたままの手と見分ける時間）よりずっと短い
            #expect(toggledAt > start)
            #expect(toggledAt - start < MultiFingerTapRecognizer.Thresholds().maxDuration / 2)
        }
    }

    @Test("内蔵の台本は、ファイルの台本と同じ検査に通る。位置はトラックパッドの中で、離している間は指が無い")
    func theBuiltInScriptIsValid() {
        let script = DemoScript.builtIn
        #expect(DemoScript.problem(in: script.keys) == nil)
        var time = 0.0
        while time < script.duration {
            for point in script.sample(at: time) {
                #expect((0...1).contains(point.x) && (0...1).contains(point.y))
            }
            time += 0.01
        }
        #expect(script.sample(at: 0.3).isEmpty)
        #expect(script.sample(at: 3.5).isEmpty)
        #expect(script.sample(at: script.duration).isEmpty)
        #expect(script.sample(at: -1).isEmpty)
        // 呼ぶ合図の間は4本、ボタンのタップは1本、ページを送る間は2本
        #expect(script.sample(at: 0.85) == DemoScript.fourFingers)
        #expect(script.sample(at: 2.65) == [CGPoint(x: 0.5, y: 0.83)])
        #expect(script.sample(at: 5.5).count == 2)
    }

    // MARK: - ファイルの台本

    @Test("収録に使う台本（scripts/demo/）は検査に通り、狙った場面になる")
    func theRecordedScriptsShowTheirSessions() throws {
        // ページは 0 が前面のアプリ、1・2 がグローバル、3 が最後のページ（どれも 3×3）。
        // 指を左へスワイプすると次のページ、右へスワイプすると前のページ（最初のページの前は、最後のページ）
        // Xcode: 開いて、上の段の真ん中のボタンをタップする
        let xcode = Self.replay(try Self.recorded("xcode"))
        #expect(xcode.openedAt.count == 1)
        #expect(xcode.executions == ["0:1"])
        #expect(xcode.ends == [.executed])
        #expect(xcode.pages == [[0]])
        // Zoom: 開いて真ん中・左へ1回送って左・左へ2回送って右上・右へ1回送って（最後のページへ回る）真ん中・
        // 開いて、何も押さずに、もう一度4本指のタップで閉じる
        let zoom = Self.replay(try Self.recorded("zoom"))
        #expect(zoom.openedAt.count == 5)
        #expect(zoom.executions == ["0:4", "1:3", "2:2", "3:4"])
        #expect(zoom.haptics.filter { $0 == .pageChange }.count == 4)
        // 押せない場所（境目の線の上）を押したり、送れなかったりして知らせることは無い
        #expect(!zoom.haptics.contains(.rejected))
        #expect(zoom.pages == [[0], [0, 1], [0, 1, 2], [0, 3], [0]])
        #expect(zoom.ends == [.executed, .executed, .executed, .executed, .dismissed])
        #expect(zoom.closedAt.count == 1)
    }

    @Test("JSON の台本: [秒, x, y] は指を置く行、[秒] は指を離す行。間は滑らかにつなぐ")
    func readsJSON() throws {
        let script = try DemoScript(json: Data("[[0], [0.5, 0.25, 1], [1.5, 0.75, 0], [1.5], [2]]".utf8))
        #expect(script.keys == [
            DemoScript.Key(time: 0),
            DemoScript.Key(time: 0.5, point: CGPoint(x: 0.25, y: 1)),
            DemoScript.Key(time: 1.5, point: CGPoint(x: 0.75, y: 0)),
            DemoScript.Key(time: 1.5, point: nil),
            DemoScript.Key(time: 2),
        ])
        #expect(script.duration == 2)
        #expect(script.sample(at: 0.25).isEmpty)
        #expect(script.sample(at: 0.5) == [CGPoint(x: 0.25, y: 1)])
        // ゆっくり動き出して、ゆっくり止まる（4分の1の時刻では、道のりの 16% ほど。真ん中の時刻で、道のりの真ん中）
        #expect(script.sample(at: 0.75) == [CGPoint(x: 0.328125, y: 0.84375)])
        #expect(script.sample(at: 1.0) == [CGPoint(x: 0.5, y: 0.5)])
        #expect(script.sample(at: 1.5).isEmpty)
        #expect(script.sample(at: 2).isEmpty)
    }

    @Test("JSON の台本: 指が2本以上の行は [秒, x1, y1, x2, y2, …]。指の数が同じ行の間だけ滑らかにつなぎ、数が変わる行へはつながない")
    func readsRowsWithSeveralFingers() throws {
        // 2本指を左へ動かして離し、1本指を置き、そのまま2本指に置き直して離す
        let script = try DemoScript(json: Data(
            "[[0, 0.5, 0.5, 0.75, 0.5], [1, 0.25, 0.5, 0.5, 0.5], [1], [2, 0.5, 0.25], [3, 0.25, 0.5, 0.75, 0.5], [4]]".utf8
        ))
        #expect(script.keys.map(\.points.count) == [2, 2, 0, 1, 2, 0])
        #expect(script.keys[0] == DemoScript.Key(time: 0, points: [CGPoint(x: 0.5, y: 0.5), CGPoint(x: 0.75, y: 0.5)]))
        // 同じ本数の行の間は、それぞれの指をつなぐ
        #expect(script.sample(at: 0.5) == [CGPoint(x: 0.375, y: 0.5), CGPoint(x: 0.625, y: 0.5)])
        #expect(script.sample(at: 1.5).isEmpty)
        // 指の数が変わる行へは、次の行の時刻まで、いまの指のまま。次の行で指を置き直す
        #expect(script.sample(at: 2.5) == [CGPoint(x: 0.5, y: 0.25)])
        #expect(script.sample(at: 2.99) == [CGPoint(x: 0.5, y: 0.25)])
        #expect(script.sample(at: 3) == [CGPoint(x: 0.25, y: 0.5), CGPoint(x: 0.75, y: 0.5)])
        // 指を離す行へも、つながない
        #expect(script.sample(at: 3.9) == [CGPoint(x: 0.25, y: 0.5), CGPoint(x: 0.75, y: 0.5)])
        #expect(script.sample(at: 4).isEmpty)
    }

    @Test("時刻 0 から始まらない台本は、最初の行まで指を離している")
    func nothingBeforeTheFirstRow() throws {
        let script = try DemoScript(json: Data("[[1, 0.5, 0.9], [2, 0.5, 0.5], [2]]".utf8))
        #expect(script.sample(at: 0).isEmpty)
        #expect(script.sample(at: 0.99).isEmpty)
        #expect(script.sample(at: 1) == [CGPoint(x: 0.5, y: 0.9)])
    }

    @Test("検査に落ちる台本は、理由（分かるときは何行目か）を添えて読まない", arguments: [
        ("[]", "行がありません"),
        ("[[0], [1]]", "指を置く行（[秒, x, y]）がありません"),
        ("[[0], [1, 0.5, 0.5]]", "最後の行は [秒] にして、指を離して終える"),
        // 秒の後ろは x と y の組。数が偶数の行（x か y が欠けている・1つも無い）は読まない
        ("[[0], [1, 0.5], [2]]", "2 行目: [秒, x, y, …] か [秒] で書く（数が 2 個あります）"),
        ("[[0], [1, 0.5, 0.5, 0.5], [2]]", "2 行目: [秒, x, y, …] か [秒] で書く（数が 4 個あります）"),
        ("[[0], [], [2]]", "2 行目: [秒, x, y, …] か [秒] で書く（数が 0 個あります）"),
        ("[[-1], [1, 0.5, 0.5], [2]]", "1 行目: 時刻は 0 以上の秒で書く"),
        ("[[0], [2, 0.5, 0.5], [1.5, 0.5, 0.5], [3]]", "3 行目: 時刻（1.5 秒）が前の行（2.0 秒）より戻っています"),
        ("[[0], [1, 1.01, 0.5], [2]]", "2 行目: x と y は 0〜1 で書く（x は左が 0、y は手前が 0）"),
        ("[[0], [1, 0.5, -0.01], [2]]", "2 行目: x と y は 0〜1 で書く（x は左が 0、y は手前が 0）"),
        // 2本目から後の指も見る
        ("[[0], [1, 0.5, 0.5, 0.5, 1.5], [2]]", "2 行目: x と y は 0〜1 で書く（x は左が 0、y は手前が 0）"),
        ("[[0], [1, 0.1, 0.5, 0.2, 0.5, 0.3, 0.5, 0.4, 0.5, 0.5, 0.5, 0.6, 0.5], [2]]", "2 行目: 指は 5 本まで"),
        ("[[0], [1, \"0.5\", 0.5], [2]]", "JSON を [[秒, x, y], [秒], …] の形（数だけ）で読めません（2 行目）"),
        ("[[0], [1, true, 0.5], [2]]", "JSON を [[秒, x, y], [秒], …] の形（数だけ）で読めません（2 行目）"),
        ("[[0], [1, 0.5, 0.5], 2]", "JSON を [[秒, x, y], [秒], …] の形（数だけ）で読めません（3 行目）"),
        ("{\"keys\": [[0]]}", "JSON を [[秒, x, y], [秒], …] の形（数だけ）で読めません"),
        ("[[0], [1, 0.5, 0.5], [2]", "JSON を [[秒, x, y], [秒], …] の形（数だけ）で読めません"),
        ("", "JSON を [[秒, x, y], [秒], …] の形（数だけ）で読めません"),
    ])
    func rejectsScriptsThatCannotRun(json: String, problem: String) {
        #expect(Self.problem(json) == problem)
    }

    @Test("検査（problem(in:)）: 時刻は 0 以上で戻らない・位置は 0〜1・指は5本まで・指を置く行がある・最後の行は指を離す")
    func problemsInKeys() {
        typealias Key = DemoScript.Key
        let finger = CGPoint(x: 0.5, y: 0.5)
        #expect(DemoScript.problem(in: [Key(time: 0), Key(time: 1, point: finger), Key(time: 2)]) == nil)
        #expect(DemoScript.problem(in: []) == "行がありません")
        // JSON には書けない時刻（無限大・数でない）も落とす
        #expect(DemoScript.problem(in: [Key(time: .infinity)]) == "1 行目: 時刻は 0 以上の秒で書く")
        #expect(DemoScript.problem(in: [Key(time: .nan, point: finger), Key(time: 1)]) == "1 行目: 時刻は 0 以上の秒で書く")
        #expect(DemoScript.problem(in: [Key(time: 1, point: finger), Key(time: 0.5)])
            == "2 行目: 時刻（0.5 秒）が前の行（1.0 秒）より戻っています")
        #expect(DemoScript.maxFingers == 5)
        #expect(DemoScript.problem(in: [Key(time: 0, points: Array(repeating: finger, count: 5)), Key(time: 1)]) == nil)
        #expect(DemoScript.problem(in: [Key(time: 0, points: Array(repeating: finger, count: 6)), Key(time: 1)]) == "1 行目: 指は 5 本まで")
        #expect(DemoScript.problem(in: [Key(time: 0, points: [finger, CGPoint(x: 0.5, y: 1.2)]), Key(time: 1)])
            == "1 行目: x と y は 0〜1 で書く（x は左が 0、y は手前が 0）")
        #expect(DemoScript.problem(in: [Key(time: 0), Key(time: 1)]) == "指を置く行（[秒, x, y]）がありません")
        #expect(DemoScript.problem(in: [Key(time: 0, point: finger)]) == "最後の行は [秒] にして、指を離して終える")
    }

    @Test("同じ時刻の行は並べてよい（指を離す瞬間）。x と y は端の 0 と 1 まで、指は5本まで")
    func acceptsTheEdges() {
        #expect(Self.problem("[[0, 0, 1], [0, 1, 0], [0]]") == nil)
        #expect(Self.problem("[[0.5, 0.5, 0.5], [0.5]]") == nil)
        #expect(Self.problem("[[0, 0.1, 0.5, 0.2, 0.5, 0.3, 0.5, 0.4, 0.5, 0.5, 0.5], [1]]") == nil)
    }

    @Test("無いファイルの台本は、理由を添えて読まない")
    func rejectsAMissingFile() {
        let missing = FileManager.default.temporaryDirectory.appending(path: "nonet-demo-\(UUID().uuidString).json")
        do {
            _ = try DemoScript(contentsOf: missing)
            Issue.record("無いファイルを読めたことになっている")
        } catch {
            #expect("\(error)".hasPrefix("ファイルを読めません（"))
            #expect(error is DemoScript.Problem)
        }
    }
}
