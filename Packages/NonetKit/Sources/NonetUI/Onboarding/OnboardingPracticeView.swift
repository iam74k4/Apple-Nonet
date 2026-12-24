// 担当: ui-shell
// 2. 試してみる: 4本指のタップで開いてボタンをタップする → 何も押さずに4本指のタップで閉じる の2つの課題。閉じる前に、ログイン時に起動を選ぶ
import NonetCore
import SwiftUI

struct OnboardingPracticeStep: View {
    let model: OnboardingModel

    var body: some View {
        let page = model.practicePage
        let blocker = model.practiceBlocker
        VStack(alignment: .leading, spacing: 16) {
            // 上の段の「試してみる」（Try It Out）とは別の文言（見出しは sentence case）
            Text("試してみましょう", bundle: .module)
                .font(.system(size: 22, weight: .bold))
                .onboardingHeading()
            HStack(alignment: .top, spacing: 28) {
                OnboardingTrackpadFigure(page: page, state: model.practice, feedback: model.practiceFeedback)
                    .frame(width: OnboardingTrackpadFigure.size.width, height: OnboardingTrackpadFigure.size.height)
                Group {
                    if let blocker {
                        OnboardingNotice(text: blocker.message) {
                            if let remedy = blocker.remedy {
                                Button { model.resolve(remedy) } label: { Text(remedy.title) }
                            }
                        }
                    } else if let page {
                        OnboardingPracticeTasks(model: model, page: page)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            Spacer(minLength: 0)
            OnboardingClosingOptions(model: model)
        }
        .padding(.horizontal, OnboardingLayout.horizontalPadding)
        .padding(.top, 6)
        .padding(.bottom, 18)
    }
}

/// 案内を閉じる前に決めておくこと: ログイン時に起動（初回起動では選んでおく）と、メニューバーのアイコンが見えないときの見つけ方
struct OnboardingClosingOptions: View {
    let model: OnboardingModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !model.isStatusItemVisible {
                // ノッチの陰などで見えないときは、「メニューバーのアイコン」と言っても見つけられない
                OnboardingNote(
                    symbol: "menubar.rectangle",
                    text: String(localized: "メニューバーにアイコンが見えないときは、アプリケーションフォルダから Nonet を開くと設定が開きます", bundle: .module)
                )
            }
            Toggle(isOn: Binding(get: { model.opensAtLogin }, set: { model.opensAtLogin = $0 })) {
                Text("Mac にログインしたら Nonet を自動で起動する", bundle: .module)
                    .font(.system(size: 13))
            }
            .toggleStyle(.checkbox)
            if let message = model.loginItemMessage {
                OnboardingNote(symbol: "exclamationmark.triangle", text: message)
            }
        }
    }
}

/// 練習の画面の下の短い一行
struct OnboardingNote: View {
    let symbol: String
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: symbol)
                .frame(width: 16)
                .accessibilityHidden(true)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.system(size: 12))
        .foregroundStyle(.secondary)
    }
}

/// 2つの課題。いまの課題だけ手順を出し、済んだ課題にはできたことを書く
struct OnboardingPracticeTasks: View {
    let model: OnboardingModel
    let page: OnboardingPracticePage

    var body: some View {
        let state = model.practice
        let cancelDetail: String? = switch state {
        case .run: nil
        case .cancel: ShellText.practiceCancelInstruction
        case .succeeded: ShellText.practiceCancelDone
        }
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTaskRow(
                number: 1,
                // この画面で HUD と言うのは手順が最初（「ボタンのボード（HUD）」）
                title: Text("開いて、ボタンをタップする", bundle: .module),
                status: state == .run ? .current : .done,
                detail: state == .run ? ShellText.practiceRunInstruction(page.runTarget) : ShellText.practiceRunDone
            )
            OnboardingTaskRow(
                number: 2,
                title: Text("何も押さずに、閉じる", bundle: .module),
                status: state == .run ? .upcoming : state == .cancel ? .current : .done,
                detail: cancelDetail
            )
            if let feedback = model.practiceFeedback {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "arrow.uturn.backward.circle")
                        .font(.system(size: 15))
                        .accessibilityHidden(true)
                    Text(Self.text(for: feedback, page: page))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(.system(size: 12))
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: SettingsMetrics.largeRadius, style: .continuous).strokeBorder(Color.secondary.opacity(0.4)))
                .accessibilityElement(children: .combine)
            }
            if state == .succeeded {
                // 練習の2つの課題では試さない、ページの送り方を一言で教える
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "arrow.left.and.right")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    Text(ShellText.practicePagesTip)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(.system(size: 12))
                .accessibilityElement(children: .combine)
            }
            if state == .run {
                Text(ShellText.practiceOpenHint)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    static func text(for feedback: OnboardingPracticeFeedback, page: OnboardingPracticePage) -> String {
        switch feedback {
        case .wrongCell(let index, let title): ShellText.practiceWrongCell(index: index, title: title, target: page.runTarget)
        case .ranInsteadOfCancelling(let title): ShellText.practiceRanInsteadOfCancelling(title)
        case .notRun(let reason, let whileCancelling):
            ShellText.practiceNotRun(reason, target: page.runTarget, whileCancelling: whileCancelling)
        }
    }
}

enum OnboardingTaskStatus: Equatable {
    case current
    case done
    case upcoming
}

/// 課題の1行。番号（済んだらチェック）・見出し・手順かできたこと
struct OnboardingTaskRow: View {
    let number: Int
    let title: Text
    let status: OnboardingTaskStatus
    let detail: String?

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                switch status {
                case .current:
                    Circle().fill(Color.primary)
                    Text(verbatim: "\(number)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color(nsColor: .windowBackgroundColor))
                case .done:
                    Circle().strokeBorder(Color.primary, lineWidth: 1)
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .bold))
                case .upcoming:
                    Circle().strokeBorder(Color.secondary.opacity(0.6), lineWidth: 1)
                    Text(verbatim: "\(number)")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 20, height: 20)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                title
                    .font(.system(size: 14, weight: status == .current ? .bold : .semibold))
                    .foregroundStyle(status == .upcoming ? Color.secondary : Color.primary)
                if let detail {
                    Text(detail)
                        .font(.system(size: 12))
                        .foregroundStyle(status == .done ? Color.secondary : Color.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(accessibilityValue)
    }

    private var accessibilityValue: Text {
        switch status {
        case .current: Text("いまの課題", bundle: .module)
        case .done: Text("済み", bundle: .module)
        case .upcoming: Text("この後の課題", bundle: .module)
        }
    }
}

/// ボードの図。トラックパッドと同じ形の枠に、いまボードに出るページのボタンの名前を、同じ並びで出す。
/// いまの課題の場所（タップするボタン。閉じる課題では、4本の指）に印を付ける
struct OnboardingTrackpadFigure: View {
    let page: OnboardingPracticePage?
    let state: OnboardingPracticeState
    let feedback: OnboardingPracticeFeedback?

    private var currentTarget: OnboardingPracticeTarget? {
        state == .run ? page?.runTarget : nil
    }

    /// 閉じる課題（4本指でタップ）
    private var isCloseTarget: Bool { state == .cancel }

    private var doneIndices: Set<Int> {
        guard let page, state != .run else { return [] }
        return [page.runTarget.index]
    }

    /// 図の大きさ（トラックパッドと同じ 3:2 に近い横長）
    static let size = CGSize(width: 312, height: 222)
    /// 枠の内側の余白と、ボタンの間
    static let padding: CGFloat = 8
    static let spacing: CGFloat = 5

    /// ボタンの枠（図の左上が原点。ボードと同じ並び: 左上から右へ、上の行から）
    static func cellFrame(_ index: Int, layout: PageLayout = .nine, in size: CGSize) -> CGRect {
        let shape = layout.gridShape
        let columns = CGFloat(shape.columns)
        let rows = CGFloat(shape.rows)
        let width = (size.width - padding * 2 - spacing * (columns - 1)) / columns
        let height = (size.height - padding * 2 - spacing * (rows - 1)) / rows
        return CGRect(
            x: padding + CGFloat(index % shape.columns) * (width + spacing),
            y: padding + CGFloat(index / shape.columns) * (height + spacing),
            width: width,
            height: height
        )
    }

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let layout = page?.layout ?? .nine
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.primary.opacity(0.05))
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.secondary.opacity(0.5), lineWidth: 1)
                ForEach(0..<layout.slotCount, id: \.self) { index in
                    let frame = Self.cellFrame(index, layout: layout, in: size)
                    key(index)
                        .frame(width: frame.width, height: frame.height)
                        .opacity(isCloseTarget ? 0.45 : 1)
                        .offset(x: frame.minX, y: frame.minY)
                }
                if isCloseTarget {
                    // 閉じ方: 4本の指を置いてすぐ離す
                    ForEach(Array(SettingsOpenGestureFigure.fingers.enumerated()), id: \.offset) { _, finger in
                        Circle()
                            .fill(Color.primary)
                            .frame(width: 16, height: 16)
                            .position(x: size.width * finger.x, y: size.height * finger.y)
                    }
                    Text("4本指でタップ", bundle: .module)
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color(nsColor: .controlBackgroundColor)))
                        .position(x: size.width / 2, y: size.height - 18)
                }
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }

    private var accessibilityLabel: Text {
        if let currentTarget {
            Text(ShellText.practiceFigureLabel(currentTarget))
        } else if isCloseTarget {
            Text(ShellText.practiceFigureCancelLabel)
        } else {
            Text("ボードの図", bundle: .module)
        }
    }

    /// 1つのボタン: 印と名前。目標のボタンは濃い枠で囲む
    private func key(_ index: Int) -> some View {
        let title = page.flatMap { $0.titles.indices.contains(index) ? $0.titles[index] : nil }
        let isTarget = currentTarget?.index == index
        let isDone = doneIndices.contains(index)
        let isWrong = feedback == .wrongCell(index: index, title: Self.title(of: feedback))
        let shape = RoundedRectangle(cornerRadius: 7, style: .continuous)
        return VStack(spacing: 2) {
            marker(isTarget: isTarget, isDone: isDone, isWrong: isWrong, isEmpty: title == nil)
                .frame(height: 20)
            label(title, isTarget: isTarget, isDone: isDone)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(shape.fill(Color.primary.opacity(title == nil ? 0 : (isTarget ? 0.12 : 0.05))))
        .overlay(shape.strokeBorder(isTarget ? Color.primary.opacity(0.8) : Color.secondary.opacity(title == nil ? 0.2 : 0), lineWidth: isTarget ? 1.5 : 1))
    }

    @ViewBuilder
    private func label(_ title: String?, isTarget: Bool, isDone: Bool) -> some View {
        if let title {
            Text(title)
                .font(.system(size: 10, weight: isTarget ? .bold : .regular))
                .foregroundStyle(isTarget || isDone ? Color.primary : Color.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 4)
        }
    }

    /// 違うボタンの知らせに入っている名前（位置だけを比べるため）
    private static func title(of feedback: OnboardingPracticeFeedback?) -> String {
        guard case .wrongCell(_, let title)? = feedback else { return "" }
        return title
    }

    @ViewBuilder
    private func marker(isTarget: Bool, isDone: Bool, isWrong: Bool, isEmpty: Bool) -> some View {
        if isTarget {
            ZStack {
                Circle()
                    .strokeBorder(Color.primary.opacity(0.25), lineWidth: 1)
                    .frame(width: 20, height: 20)
                Circle()
                    .fill(Color.primary)
                    .frame(width: 11, height: 11)
            }
        } else if isDone {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 14))
        } else if isWrong {
            Circle()
                .strokeBorder(Color.secondary, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                .frame(width: 16, height: 16)
        } else if isEmpty {
            // 空きマス: 小さな点
            Circle()
                .fill(Color.secondary.opacity(0.5))
                .frame(width: 5, height: 5)
        } else {
            Circle()
                .fill(Color.secondary.opacity(0.25))
                .frame(width: 12, height: 12)
        }
    }
}
