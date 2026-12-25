// 担当: ui-shell
import NonetCore
import Observation
import SwiftUI

/// ボード（HUD）の寸法。標準の値（HUDLayout）に、設定の「HUD の大きさ」の倍率を掛ける
struct HUDMetrics: Equatable {
    /// 寸法と文字に掛ける倍率（HUDModel.scale）
    var scale: CGFloat

    init(scale: CGFloat) {
        self.scale = scale.isFinite && scale > 0 ? scale : 1
    }

    /// 升目（トラックパッドと同じ横長）。ボタンの数が違っても大きさは同じで、マスの大きさが変わる
    var gridSize: CGSize { CGSize(width: HUDLayout.gridWidth * scale, height: HUDLayout.gridHeight * scale) }
    var cellGap: CGFloat { HUDLayout.cellGap * scale }
    var padding: CGFloat { HUDLayout.padding * scale }
    var headerHeight: CGFloat { HUDLayout.headerHeight * scale }
    var footerHeight: CGFloat { HUDLayout.footerHeight * scale }
    var bannerHeight: CGFloat { HUDLayout.bannerHeight * scale }
    var sectionGap: CGFloat { HUDLayout.sectionGap * scale }
    var cornerRadius: CGFloat { HUDLayout.cornerRadius * scale }
    var cellCornerRadius: CGFloat { HUDLayout.cellCornerRadius * scale }
    var titleFontSize: CGFloat { 13 * scale }
    var contextFontSize: CGFloat { 11 * scale }
    var tabFontSize: CGFloat { 11 * scale }
    var hintFontSize: CGFloat { 10 * scale }
    /// もう一度押して確かめるマスの印（HoldBadge）の大きさ
    var badgeSize: CGFloat { 10 * scale }
    /// ページの点（名前を並べきれないときの見出しと、メニューバーの早見表）
    var dotSize: CGFloat { 4.5 * scale }
    var dotSpacing: CGFloat { 6 * scale }
    /// アプリのページとグローバルのページの間に、さらに空ける幅
    var pageGroupGap: CGFloat { HUDLayout.pageGroupGap * scale }
    /// パネルの、ボードの外の余白（影が入る大きさ）。倍率に合わせる（1 より小さくはしない）
    var shadowMargin: CGFloat { HUDLayout.shadowMargin * max(scale, 1) }

    /// マス1つの大きさ（升目の列と行で割る）
    func cellSize(for layout: PageLayout) -> CGSize {
        let shape = layout.gridShape
        let columns = CGFloat(max(shape.columns, 1))
        let rows = CGFloat(max(shape.rows, 1))
        return CGSize(
            width: (gridSize.width - cellGap * (columns - 1)) / columns,
            height: (gridSize.height - cellGap * (rows - 1)) / rows
        )
    }

    /// 升目の中の、マスの枠（左上が原点。マスの番号は左上から右へ、上の行から）
    func cellFrame(_ index: Int, layout: PageLayout) -> CGRect {
        let shape = layout.gridShape
        let size = cellSize(for: layout)
        let column = CGFloat(index % max(shape.columns, 1))
        let row = CGFloat(index / max(shape.columns, 1))
        return CGRect(x: column * (size.width + cellGap), y: row * (size.height + cellGap), width: size.width, height: size.height)
    }

    /// アイコンの大きさ。ボタンの少ないページは大きく見せる
    func iconSize(for layout: PageLayout) -> CGFloat {
        switch layout {
        case .four: 34 * scale
        case .six: 28 * scale
        case .eight, .nine: 24 * scale
        case .twelve: 22 * scale
        }
    }

    /// ボタンの名前の文字の大きさ
    func nameFontSize(for layout: PageLayout) -> CGFloat {
        switch layout {
        case .four: 14 * scale
        case .six: 13 * scale
        case .eight, .nine: 12 * scale
        case .twelve: 11 * scale
        }
    }

    /// ボード全体の大きさ（影の余白を含まない）。注意書き（試用期間）があれば、その分だけ高い
    func size(for model: HUDModel) -> CGSize {
        var height = padding * 2 + headerHeight + sectionGap + gridSize.height + sectionGap + footerHeight
        if model.banner != nil {
            height += bannerHeight + sectionGap
        }
        return CGSize(width: gridSize.width + padding * 2, height: height)
    }
}

/// ボードの標準の寸法（倍率 1）。画面の中央に、トラックパッドと同じ横長の升目を出す。
/// どのボタンにもアイコンと名前を出す（見て分かる）。押すのは、トラックパッドの上の同じ場所
enum HUDLayout {
    /// 升目の幅と高さ（3:2。トラックパッドの形に近い）
    static let gridWidth: CGFloat = 444
    static let gridHeight: CGFloat = 296
    static let cellGap: CGFloat = 8
    static let padding: CGFloat = 14
    /// 題名（「Safari」）と、何に対する操作か・「練習中」の行
    static let headerHeight: CGFloat = 20
    /// ページの見出しと、操作の一言の行
    static let footerHeight: CGFloat = 20
    /// 注意書き（試用期間）の行
    static let bannerHeight: CGFloat = 22
    static let sectionGap: CGFloat = 10
    static let cornerRadius: CGFloat = 18
    static let cellCornerRadius: CGFloat = 10
    static let pageGroupGap: CGFloat = 6
    /// 名前を並べる見出しの数の上限。これより多ければ、いまのページだけ名前にして、ほかは点にする
    static let maxNamedTabs = 5
    /// ボードの外に描く影のための余白（倍率 1。倍率を掛けたものは HUDMetrics.shadowMargin）
    static let shadowMargin: CGFloat = 40

    /// model.scale の倍率を掛けた大きさ
    static func size(for model: HUDModel) -> CGSize {
        HUDMetrics(scale: model.scale).size(for: model)
    }
}

/// 表示中のボードの中身。update のたびにここだけを書き換え、ウィンドウやホスティングビューは作り直さない
@MainActor
@Observable
final class HUDStore {
    var model: HUDModel?
    /// システム設定の「コントラストを上げる」（出すたびに読み直す）
    var increasedContrast = false
    /// システム設定の「視差効果を減らす」（出すたびに読み直す）。ページを送るときに動かさない
    var reduceMotion = false
    /// システム設定の「透明度を下げる」（出すたびに読み直す）。ボードの面を不透明にする
    var reduceTransparency = false
}

/// パネルに置く根のビュー。影の余白の中にボードを描く
struct HUDRootView: View {
    let store: HUDStore

    var body: some View {
        ZStack {
            if let model = store.model {
                HUDView(
                    model: model,
                    increasedContrast: store.increasedContrast,
                    reduceMotion: store.reduceMotion,
                    reduceTransparency: store.reduceTransparency
                )
            }
        }
        .padding(store.model.map { HUDMetrics(scale: $0.scale).shadowMargin } ?? HUDLayout.shadowMargin)
    }
}

/// ボードの色。暗い面に白い文字（下の画面が明るくても暗くても読める）
enum HUDBoardPalette {
    /// 面の色（白の量）と不透明度。「透明度を下げる」「コントラストを上げる」では不透明
    static let surfaceWhite = 0.09
    static let surfaceOpacity = 0.94
    /// マスの面（面の上に重ねる白の不透明度）
    static let cellFill = 0.09
    static let cellFillIncreased = 0.14
    /// 空きマスの縁
    static let emptyBorder = 0.1
    static let emptyBorderIncreased = 0.3
    /// 名前の下の、送るキー（「⌘T」）
    static let detailOpacity = 0.6
    static let detailOpacityIncreased = 0.8
    /// 確かめ待ちのマスの色
    static let armed = Color(red: 1, green: 0.74, blue: 0.2)

    static func surface(reduceTransparency: Bool, increasedContrast: Bool) -> Color {
        Color(white: surfaceWhite).opacity(reduceTransparency || increasedContrast ? 1 : surfaceOpacity)
    }
}

/// ボード。上から、題名の行・（注意書き）・升目・ページの見出しの行
struct HUDView: View {
    let model: HUDModel
    var increasedContrast = false
    var reduceMotion = false
    var reduceTransparency = false

    private var metrics: HUDMetrics { HUDMetrics(scale: model.scale) }

    var body: some View {
        let metrics = self.metrics
        VStack(spacing: metrics.sectionGap) {
            header
            if let banner = model.banner {
                HUDBanner(text: banner, style: model.bannerStyle, metrics: metrics)
            }
            ZStack {
                HUDBoardGrid(model: model, metrics: metrics, increasedContrast: increasedContrast)
                    .id(model.pageIndex)
                    .transition(turnTransition)
            }
            .frame(width: metrics.gridSize.width, height: metrics.gridSize.height)
            .clipped()
            .animation(reduceMotion ? nil : .easeOut(duration: HUDMotion.turnDuration), value: model.pageIndex)
            footer
        }
        .padding(metrics.padding)
        .frame(width: metrics.size(for: model).width, height: metrics.size(for: model).height)
        .background(
            RoundedRectangle(cornerRadius: metrics.cornerRadius, style: .continuous)
                .fill(HUDBoardPalette.surface(reduceTransparency: reduceTransparency, increasedContrast: increasedContrast))
                .shadow(color: .black.opacity(0.35), radius: 18 * metrics.scale, y: 6 * metrics.scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: metrics.cornerRadius, style: .continuous)
                .strokeBorder(Color.white.opacity(increasedContrast ? 0.5 : 0.14), lineWidth: 1)
        )
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(HUDAnnouncement.frameTitle(for: model)))
    }

    /// 次のページは送った側から入る（右へ送ったら右から）。前のページはその場で消える
    private var turnTransition: AnyTransition {
        guard !reduceMotion, let turn = model.lastTurn else { return .opacity }
        let edge: Edge = turn == .left ? .leading : .trailing
        return .asymmetric(insertion: .move(edge: edge).combined(with: .opacity), removal: .opacity)
    }

    private var header: some View {
        let metrics = self.metrics
        return HStack(spacing: 8 * metrics.scale) {
            Text(model.title)
                .font(.system(size: metrics.titleFontSize, weight: .semibold))
                .foregroundStyle(Color.white)
                .lineLimit(1)
            if let context = model.context, !context.isEmpty {
                Text(context)
                    .font(.system(size: metrics.contextFontSize))
                    .foregroundStyle(Color.white.opacity(increasedContrast ? 0.85 : 0.6))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            if let note = HUDAnnouncement.topNote(for: model) {
                Text(note)
                    .font(.system(size: metrics.contextFontSize, weight: .semibold))
                    .foregroundStyle(HUDKeyPalette.onSelection)
                    .padding(.horizontal, 7 * metrics.scale)
                    .padding(.vertical, 2 * metrics.scale)
                    .background(Capsule().fill(Color.white))
            }
        }
        .frame(height: metrics.headerHeight)
    }

    /// ページの見出しと、操作の一言。ボードの幅に入りきらなければ、はみ出させずに、まず一言を「閉じる」だけに短くし、
    /// 次に見出しをいまのページだけ名前にして（ほかは点）、最後は一言を出さない
    private var footer: some View {
        ViewThatFits(in: .horizontal) {
            footerRow(namesAllTabs: true, hint: HUDAnnouncement.hint(for: model))
            footerRow(namesAllTabs: true, hint: HUDAnnouncement.closeHint)
            footerRow(namesAllTabs: false, hint: HUDAnnouncement.hint(for: model))
            footerRow(namesAllTabs: false, hint: HUDAnnouncement.closeHint)
            footerRow(namesAllTabs: false, hint: nil)
        }
        .frame(height: metrics.footerHeight)
    }

    private func footerRow(namesAllTabs: Bool, hint: String?) -> some View {
        let metrics = self.metrics
        return HStack(spacing: 8 * metrics.scale) {
            HUDPageTabs(model: model, metrics: metrics, increasedContrast: increasedContrast, namesAllTabs: namesAllTabs)
            Spacer(minLength: 0)
            if let hint {
                Text(hint)
                    .font(.system(size: metrics.hintFontSize))
                    .foregroundStyle(Color.white.opacity(increasedContrast ? 0.8 : 0.5))
                    .lineLimit(1)
                    .fixedSize()
                    .accessibilityHidden(true)
            }
        }
    }
}

/// ページを送るときの動き
enum HUDMotion {
    static let turnDuration: TimeInterval = 0.18
}

/// 升目。マスをトラックパッドと同じ並びに置く
struct HUDBoardGrid: View {
    let model: HUDModel
    let metrics: HUDMetrics
    var increasedContrast = false

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(0..<model.layout.slotCount, id: \.self) { index in
                let frame = metrics.cellFrame(index, layout: model.layout)
                HUDCellView(
                    cell: model.cells.indices.contains(index) ? model.cells[index] : nil,
                    index: index,
                    layout: model.layout,
                    state: HUDCellState(model: model, index: index),
                    metrics: metrics,
                    increasedContrast: increasedContrast
                )
                .frame(width: frame.width, height: frame.height)
                .offset(x: frame.minX, y: frame.minY)
            }
        }
        .frame(width: metrics.gridSize.width, height: metrics.gridSize.height, alignment: .topLeading)
    }
}

/// マスの見せ方
enum HUDCellState: Equatable {
    /// 指が乗っていない
    case idle
    /// 指を置いたまま動かしていない（いま離すと押す）
    case pressed
    /// 滑らせた指が乗っている（離しても押さない。押し込めば押す）
    case hovered
    /// 置いた指が境目の線の上（離しても押さない）
    case onBoundary
    /// 1回押して、確かめを待っている（もう一度押すと実行する）
    case armed

    init(model: HUDModel, index: Int) {
        if model.highlightedIndex == index {
            if model.isHighlightOnBoundary {
                self = .onBoundary
            } else if model.isPressed {
                self = .pressed
            } else {
                self = .hovered
            }
        } else if model.armedIndex == index {
            self = .armed
        } else {
            self = .idle
        }
    }
}

/// マス1つ。アイコンの下に名前（と、送るキー）。空きマスは薄い縁だけ
struct HUDCellView: View {
    let cell: HUDCell?
    let index: Int
    let layout: PageLayout
    let state: HUDCellState
    let metrics: HUDMetrics
    var increasedContrast = false

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: metrics.cellCornerRadius, style: .continuous)
    }

    var body: some View {
        ZStack {
            background
            if let cell {
                content(cell)
                    .padding(.horizontal, 6 * metrics.scale)
                    .padding(.vertical, 5 * metrics.scale)
            }
        }
        .overlay(alignment: .topTrailing) {
            if cell?.requiresHold == true {
                HoldBadge(size: metrics.badgeSize, color: state == .pressed ? HUDKeyPalette.onSelection : badgeColor)
                    .padding(6 * metrics.scale)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(HUDAnnouncement.cellDescription(cell, index: index, layout: layout)))
        .accessibilityValue(Text(HUDAnnouncement.cellValue(cell)))
    }

    private var badgeColor: Color {
        state == .armed ? HUDBoardPalette.armed : Color.white.opacity(0.7)
    }

    @ViewBuilder
    private var background: some View {
        switch state {
        case .pressed:
            shape.fill(Color.white)
        case .hovered:
            shape.fill(Color.white.opacity(cell == nil ? 0.06 : 0.2))
                .overlay(shape.strokeBorder(Color.white.opacity(0.9), lineWidth: 1.5 * metrics.scale))
        case .onBoundary:
            shape.fill(Color.white.opacity(cell == nil ? 0 : fillOpacity))
                .overlay(shape.strokeBorder(
                    Color.white.opacity(0.6),
                    style: StrokeStyle(lineWidth: 1.5 * metrics.scale, dash: [4 * metrics.scale, 3 * metrics.scale])
                ))
        case .armed:
            shape.fill(HUDBoardPalette.armed.opacity(0.22))
                .overlay(shape.strokeBorder(HUDBoardPalette.armed, lineWidth: 2 * metrics.scale))
        case .idle:
            if cell == nil {
                shape.strokeBorder(Color.white.opacity(increasedContrast ? HUDBoardPalette.emptyBorderIncreased : HUDBoardPalette.emptyBorder), lineWidth: 1)
            } else {
                shape.fill(Color.white.opacity(fillOpacity))
            }
        }
    }

    private var fillOpacity: Double {
        increasedContrast ? HUDBoardPalette.cellFillIncreased : HUDBoardPalette.cellFill
    }

    private func content(_ cell: HUDCell) -> some View {
        let isPressed = state == .pressed
        let ink = isPressed ? HUDKeyPalette.onSelection : Color.white
        let detailOpacity = increasedContrast ? HUDBoardPalette.detailOpacityIncreased : HUDBoardPalette.detailOpacity
        return VStack(spacing: 4 * metrics.scale) {
            HUDGlyph(icon: cell.icon, size: metrics.iconSize(for: layout), onSelection: isPressed)
                .frame(height: metrics.iconSize(for: layout) * 1.15)
            Text(cell.title)
                .font(.system(size: metrics.nameFontSize(for: layout), weight: .medium))
                .foregroundStyle(ink)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            if state == .armed {
                Text(HUDAnnouncement.armedNote)
                    .font(.system(size: metrics.hintFontSize, weight: .semibold))
                    .foregroundStyle(HUDBoardPalette.armed)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            } else if let detail = cell.detail, !detail.isEmpty {
                Text(detail)
                    .font(.system(size: metrics.hintFontSize, weight: .regular, design: .rounded))
                    .foregroundStyle(ink.opacity(detailOpacity))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// アイコン。暗い面の上では白、押しているマス（白い面）の上では濃い色
struct HUDGlyph: View {
    let icon: CellIcon
    let size: CGFloat
    /// 白い面の上
    var onSelection = false

    var body: some View {
        CellIconView(icon, size: size)
            .fontWeight(.medium)
            .foregroundStyle(onSelection ? HUDKeyPalette.onSelection : Color.white)
            .accessibilityHidden(true)
    }
}

/// アイコンの下の暗い丸い台（設定の画面とメニューバーの早見表で使う）。半透明の暗い面に細い明るい縁と薄い影（濃さは HUDPlateStyle）。
/// radius が nil なら置かれた枠いっぱい（印の台）
struct HUDPlate: View {
    let radius: CGFloat?
    let scale: CGFloat
    var style = HUDPlateStyle()

    var body: some View {
        let circle = Circle()
            .fill(style.fill)
            .overlay(Circle().strokeBorder(Color.white.opacity(style.borderOpacity), lineWidth: scale))
            .shadow(color: .black.opacity(0.25), radius: 3 * scale, y: scale)
        if let radius {
            circle.frame(width: radius * 2, height: radius * 2)
        } else {
            circle
        }
    }
}

/// 注意書き（試用期間の終わり・残り日数）
private struct HUDBanner: View {
    let text: String
    let style: HUDBannerStyle
    let metrics: HUDMetrics

    var body: some View {
        Text(text)
            .font(.system(size: metrics.contextFontSize, weight: .medium))
            .foregroundStyle(style == .warning ? HUDKeyPalette.onSelection : Color.white)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 10 * metrics.scale)
            .frame(maxWidth: .infinity)
            .frame(height: metrics.bannerHeight)
            .background(
                Capsule().fill(style == .warning ? HUDBoardPalette.armed : Color.white.opacity(0.14))
            )
    }
}

/// ページの見出し。いまのページは白い帯。ページが少なければ名前を並べ、多ければ、いまのページだけ名前にして、ほかは点にする。
/// グローバルのページ（前面のアプリのページと並んでいるとき）の前は、少し空ける
private struct HUDPageTabs: View {
    let model: HUDModel
    let metrics: HUDMetrics
    var increasedContrast = false
    /// false なら、ページが少なくても、いまのページだけ名前にする（ボードの幅に入りきらないとき）
    var namesAllTabs = true

    var body: some View {
        let tabs = model.tabs
        let showsNames = namesAllTabs && tabs.count <= HUDLayout.maxNamedTabs
        HStack(spacing: 0) {
            ForEach(Array(tabs.enumerated()), id: \.offset) { index, tab in
                tabView(tab, isCurrent: index == model.pageIndex, showsName: showsNames)
                    .padding(.leading, HUDPageDots.leadingSpace(before: index, globalPagesStart: HUDPageDots.globalStart(of: tabs), metrics: metrics))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("ページ", bundle: .module))
        .accessibilityValue(Text(HUDAnnouncement.pageDescription(pageIndex: model.pageIndex, pageCount: model.pageCount)))
    }

    @ViewBuilder
    private func tabView(_ tab: HUDPageTab, isCurrent: Bool, showsName: Bool) -> some View {
        if isCurrent || showsName {
            Text(tab.title)
                .font(.system(size: metrics.tabFontSize, weight: isCurrent ? .semibold : .regular))
                .foregroundStyle(isCurrent ? HUDKeyPalette.onSelection : Color.white.opacity(increasedContrast ? 0.85 : 0.6))
                .lineLimit(1)
                .frame(maxWidth: 92 * metrics.scale)
                .fixedSize()
                .padding(.horizontal, 7 * metrics.scale)
                .padding(.vertical, 2 * metrics.scale)
                .background(Capsule().fill(isCurrent ? Color.white : Color.clear))
        } else {
            Circle()
                .fill(Color.white.opacity(0.4))
                .frame(width: metrics.dotSize, height: metrics.dotSize)
        }
    }
}

/// ページの点・見出しの並べ方
enum HUDPageDots {
    /// page 番目の点の前に空ける幅。グローバルの最初のページと最後に置くページの前は pageGroupGap だけ広い
    static func leadingSpace(before page: Int, globalPagesStart: Int?, belowPageStart: Int? = nil, metrics: HUDMetrics) -> CGFloat {
        guard page > 0 else { return 0 }
        return page == globalPagesStart || page == belowPageStart ? metrics.dotSpacing + metrics.pageGroupGap : metrics.dotSpacing
    }

    /// グローバルの最初の見出しの番号。前面のアプリのページと並んでいなければ nil
    static func globalStart(of tabs: [HUDPageTab]) -> Int? {
        guard let first = tabs.firstIndex(where: \.isGlobal), first > 0 else { return nil }
        return first
    }
}

/// VoiceOver に読ませる文と、ボードに出す一言
enum HUDAnnouncement {
    /// マスの位置の呼び方。9 のページは 3×3（左上・上・右上…）、4 のページは四隅。ほかは、段と左からの番号（「上の段の左から 2 番目」）
    static func positionName(_ index: Int, layout: PageLayout) -> String {
        guard layout != .nine else { return positionName(index) }
        let shape = layout.gridShape
        guard (0..<layout.slotCount).contains(index) else { return "" }
        if layout == .four {
            return positionName([0, 2, 6, 8][index])
        }
        let row = index / shape.columns
        let column = index % shape.columns
        let rowName: String
        if row == 0 {
            rowName = String(localized: "上の段", bundle: .module)
        } else if row == shape.rows - 1 {
            rowName = String(localized: "下の段", bundle: .module)
        } else {
            rowName = String(localized: "中の段", bundle: .module)
        }
        return String(localized: "\(rowName)の左から \(column + 1) 番目", bundle: .module)
    }

    /// マスの位置の呼び方（左上から右へ、上の行から）
    static func positionName(_ index: Int) -> String {
        switch index {
        case 0: String(localized: "左上", bundle: .module)
        case 1: String(localized: "上", bundle: .module)
        case 2: String(localized: "右上", bundle: .module)
        case 3: String(localized: "左", bundle: .module)
        case 4: String(localized: "中央", bundle: .module)
        case 5: String(localized: "右", bundle: .module)
        case 6: String(localized: "左下", bundle: .module)
        case 7: String(localized: "下", bundle: .module)
        case 8: String(localized: "右下", bundle: .module)
        default: ""
        }
    }

    /// 名詞の前に置くときの位置の呼び方（英語では「top-right corner」のようにハイフンでつなぐ）。
    /// 角の4つだけ別の訳が要る。ほかは positionName と同じ
    static func attributivePositionName(_ index: Int) -> String {
        switch index {
        case 0: String(localized: "attributivePosition.topLeft", defaultValue: "左上", bundle: .module)
        case 2: String(localized: "attributivePosition.topRight", defaultValue: "右上", bundle: .module)
        case 6: String(localized: "attributivePosition.bottomLeft", defaultValue: "左下", bundle: .module)
        case 8: String(localized: "attributivePosition.bottomRight", defaultValue: "右下", bundle: .module)
        default: positionName(index)
        }
    }

    static func pageDescription(pageIndex: Int, pageCount: Int) -> String {
        String(localized: "\(pageCount) ページ中 \(pageIndex + 1) ページ目", bundle: .module)
    }

    static func cellDescription(_ cell: HUDCell?, index: Int, layout: PageLayout = .nine) -> String {
        let position = positionName(index, layout: layout)
        guard let cell else {
            return String(localized: "空きマス、\(position)", bundle: .module)
        }
        if let detail = cell.detail, !detail.isEmpty {
            return String(localized: "\(cell.title)、\(detail)、\(position)", bundle: .module)
        }
        return String(localized: "\(cell.title)、\(position)", bundle: .module)
    }

    /// マスの VoiceOver の値。もう一度押して確かめてから実行するマスなら、それを言う
    static func cellValue(_ cell: HUDCell?) -> String {
        HoldMark.accessibilityValue(requiresHold: cell?.requiresHold == true)
    }

    /// ボード全体の呼び方: プロファイル名と、何に対する操作か（「Safari のウインドウ」。画面に置くページだけ）
    static func frameTitle(for model: HUDModel) -> String {
        guard let context = model.context, !context.isEmpty else { return model.title }
        return [model.title, context].joined(separator: String(localized: "、", bundle: .module))
    }

    /// 題名の行の右に出す一言。練習中だけ「練習中」。無ければ nil
    static func topNote(for model: HUDModel) -> String? {
        model.isPractice ? String(localized: "練習中", bundle: .module) : nil
    }

    /// ボードの右下に出す、操作の一言。ページが2つ以上あれば、ページの送り方も言う
    static func hint(for model: HUDModel) -> String {
        model.pageCount > 1
            ? String(localized: "2本指で横にスワイプ: ページ　4本指でタップ: 閉じる", bundle: .module)
            : closeHint
    }

    /// 閉じ方だけの一言（ページが1つのときと、長い一言がボードの幅に入りきらないとき）
    static var closeHint: String {
        String(localized: "4本指でタップ: 閉じる", bundle: .module)
    }

    /// 1回押して確かめを待っているマスに出す一言
    static var armedNote: String {
        String(localized: "もう一度タップ", bundle: .module)
    }

    /// 確かめるマスを1回押したとき（VoiceOver）
    static var armedAnnouncement: String {
        String(localized: "もう一度タップすると実行", bundle: .module)
    }

    /// 指の下のマス。指が触れていなければ nil。もう一度押して確かめるマスなら、そう言い添える
    static func highlighted(in model: HUDModel) -> String? {
        guard let index = model.highlightedIndex, (0..<model.layout.slotCount).contains(index) else { return nil }
        let cell = model.cells.indices.contains(index) ? model.cells[index] : nil
        let description = cellDescription(cell, index: index, layout: model.layout)
        guard cell?.requiresHold == true else { return description }
        return String(localized: "\(description)、\(HoldMark.accessibilityValue)", bundle: .module)
    }

    /// 前の表示から読み上げる内容が変わったときだけ文を返す（同じ文を何度も読ませない）。
    /// 開いた・ページを送ったら題名とページ、指の下のマスが変わったらそのマス、確かめるマスを1回押したら「もう一度タップすると実行」
    static func announcement(from previous: HUDModel?, to model: HUDModel) -> String? {
        let isNewPage = previous == nil || previous?.pageIndex != model.pageIndex || previous?.title != model.title
        let current = highlighted(in: model)
        if isNewPage {
            let page = model.pageCount > 1
                ? String(localized: "\(model.title)、\(pageDescription(pageIndex: model.pageIndex, pageCount: model.pageCount))", bundle: .module)
                : model.title
            return [page, current].compactMap { $0 }.joined(separator: String(localized: "、", bundle: .module))
        }
        if let armed = model.armedIndex, previous?.armedIndex != armed {
            return armedAnnouncement
        }
        let before = previous.flatMap { highlighted(in: $0) }
        guard before != current else { return nil }
        return current
    }
}
