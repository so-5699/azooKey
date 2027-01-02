import CustardKit
import Foundation
import SwiftUI

public struct UnifiedKeysView<Extension: ApplicationSpecificKeyboardViewExtension, Content: View>: View {
    private let contentGenerator: (UnifiedGenericKeyView<Extension>, UnifiedPositionSpecifier) -> (Content)
    private let models: [(position: UnifiedPositionSpecifier, model: any UnifiedKeyModelProtocol<Extension>)]
    private let tabDesign: TabDependentDesign
    @State private var activeSuggestKeys: Set<String> = []
    /// 左へ滑らせている削除キーの位置
    @State private var slidingPosition: UnifiedPositionSpecifier?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var variableStates: VariableStates

    private static func isVisible(_ position: UnifiedPositionSpecifier, tabDesign: TabDependentDesign) -> Bool {
        GridFitPositionSpecifier(
            x: Double(position.x),
            y: Double(position.y),
            width: Double(position.width),
            height: Double(position.height)
        ).intersects(
            .init(
                x: 0,
                y: 0,
                width: Double(tabDesign.horizontalKeyCount),
                height: Double(tabDesign.verticalKeyCount)
            )
        )
    }

    public init(models: [(position: UnifiedPositionSpecifier, model: any UnifiedKeyModelProtocol<Extension>)], tabDesign: TabDependentDesign, @ViewBuilder generator: @escaping (UnifiedGenericKeyView<Extension>, UnifiedPositionSpecifier) -> (Content)) {
        self.models = models.filter { Self.isVisible($0.position, tabDesign: tabDesign) }
        self.tabDesign = tabDesign
        self.contentGenerator = generator
    }

    @MainActor private func keyData(position: UnifiedPositionSpecifier) -> (position: CGPoint, size: CGSize, contentSize: CGSize, hitRect: CGRect) {
        let width = tabDesign.keyViewWidth(widthCount: position.width)
        let height = tabDesign.keyViewHeight(heightCount: position.height)
        let dx = width * 0.5 + tabDesign.keyViewWidth * position.x + tabDesign.horizontalSpacing * position.x
        let dy = height * 0.5 + tabDesign.keyViewHeight * position.y + tabDesign.verticalSpacing * position.y
        let contentWidth = width + tabDesign.horizontalSpacing
        let contentHeight = height + tabDesign.verticalSpacing
        let keyFrame = CGRect(x: dx - width / 2, y: dy - height / 2, width: width, height: height)
        let gridBounds = CGRect(x: 0, y: 0, width: tabDesign.keysWidth, height: tabDesign.keysHeight)
        // キーのタップ判定が上の候補バーにはみ出すことがあったので、ここで区切っています。
        let hitFrame = keyFrame
            .insetBy(dx: -tabDesign.horizontalSpacing / 2, dy: -tabDesign.verticalSpacing / 2)
            .intersection(gridBounds)
        let hitRect = hitFrame.isNull ? .zero : hitFrame.offsetBy(dx: -keyFrame.minX, dy: -keyFrame.minY)
        return (CGPoint(x: dx, y: dy), CGSize(width: width, height: height), CGSize(width: contentWidth, height: contentHeight), hitRect)
    }

    private static func isSameRow(_ lhs: UnifiedPositionSpecifier, _ rhs: UnifiedPositionSpecifier) -> Bool {
        lhs.y == rhs.y && lhs.height == rhs.height
    }

    /// 同じ段で一番左にあるキーの、左端の位置
    private func rowMinX(_ position: UnifiedPositionSpecifier) -> CGFloat {
        let edges: [CGFloat] = models.filter { Self.isSameRow($0.position, position) }.map {
            let info = keyData(position: $0.position)
            return info.position.x - info.size.width / 2
        }
        return edges.min() ?? 0
    }

    /// 滑らせる溝の、上へ折れた部分の長さ。上に段があればその段まで、なければバーの範囲に収める。
    /// つまみが元の段へはみ出さずに収まる長さにする。
    private func trackRise(_ position: UnifiedPositionSpecifier) -> CGFloat {
        let info = keyData(position: position)
        let rowPitch: CGFloat = tabDesign.keyViewHeight + tabDesign.verticalSpacing
        if info.position.y - info.size.height / 2 > rowPitch - 1 {
            return rowPitch
        }
        let barAreaHeight: CGFloat = Design.keyboardBarHeight(interfaceHeight: variableStates.interfaceSize.height, context: variableStates.layoutContext)
        return min(info.size.height - SlidingDeletionTrack<Extension>.knobInset, barAreaHeight - 4)
    }

    private func isSliding(_ position: UnifiedPositionSpecifier) -> Binding<Bool> {
        Binding(
            get: { slidingPosition == position },
            set: { newValue in
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.12)) {
                    if newValue {
                        slidingPosition = position
                    } else if slidingPosition == position {
                        slidingPosition = nil
                    }
                }
            }
        )
    }

    /// 滑らせている間は、溝に重なるほかのキーを隠す
    private func isHidden(_ position: UnifiedPositionSpecifier) -> Bool {
        guard let slidingPosition else {
            return false
        }
        guard slidingPosition != position else {
            return false
        }
        if Self.isSameRow(slidingPosition, position) {
            return true
        }
        let sliding = keyData(position: slidingPosition)
        let other = keyData(position: position)
        let rise: CGFloat = trackRise(slidingPosition)
        let branch = CGRect(x: sliding.position.x - sliding.size.width / 2, y: sliding.position.y - sliding.size.height / 2 - rise, width: sliding.size.width, height: rise)
        let otherFrame = CGRect(x: other.position.x - other.size.width / 2, y: other.position.y - other.size.height / 2, width: other.size.width, height: other.size.height)
        let overlap = branch.intersection(otherFrame)
        // 縁がわずかに重なるだけのキーは残す
        return !overlap.isNull && overlap.width > 3 && overlap.height > 3
    }

    public var body: some View {
        ZStack {
            ForEach(models, id: \.position) { item in
                let info = keyData(position: item.position)
                let keyID = "\(item.position.x)-\(item.position.y)"
                let keyView = UnifiedGenericKeyView<Extension>(model: item.model, tabDesign: tabDesign, size: info.size, isSuggesting: Binding(
                    get: { activeSuggestKeys.contains(keyID) },
                    set: { newValue in if newValue { activeSuggestKeys.insert(keyID) } else { activeSuggestKeys.remove(keyID) } }
                ), hitRect: info.hitRect, minY: info.position.y - info.size.height / 2, maxX: info.position.x + info.size.width / 2, isSliding: isSliding(item.position), trackWidth: info.position.x + info.size.width / 2 - rowMinX(item.position), trackRise: trackRise(item.position))
                contentGenerator(keyView, item.position)
                    .opacity(isHidden(item.position) ? 0 : 1)
                    .zIndex(activeSuggestKeys.contains(keyID) ? 1 : 0)
                    .frame(width: info.contentSize.width, height: info.contentSize.height)
                    .contentShape(Rectangle())
                    .position(x: info.position.x, y: info.position.y)
            }
        }
        .frame(width: tabDesign.keysWidth, height: tabDesign.keysHeight)
    }
}
