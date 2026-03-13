import SwiftUI

struct SplitPaneView: View {
    @ObservedObject var node: PaneNode
    let axis: Axis.Set
    let first: PaneNode
    let second: PaneNode

    private let dividerThickness: CGFloat = 4

    var body: some View {
        GeometryReader { geometry in
            let ratio = currentRatio
            if axis == .horizontal {
                let total = geometry.size.width
                let firstWidth = (total - dividerThickness) * ratio
                HStack(spacing: 0) {
                    PaneView(node: first)
                        .frame(width: firstWidth)
                    DividerHandle(
                        axis: axis,
                        totalSize: total,
                        dividerThickness: dividerThickness,
                        currentRatio: ratio,
                        onRatioChange: updateRatio
                    )
                    PaneView(node: second)
                        .frame(maxWidth: .infinity)
                }
            } else {
                let total = geometry.size.height
                let firstHeight = (total - dividerThickness) * ratio
                VStack(spacing: 0) {
                    PaneView(node: first)
                        .frame(height: firstHeight)
                    DividerHandle(
                        axis: axis,
                        totalSize: total,
                        dividerThickness: dividerThickness,
                        currentRatio: ratio,
                        onRatioChange: updateRatio
                    )
                    PaneView(node: second)
                        .frame(maxHeight: .infinity)
                }
            }
        }
    }

    private var currentRatio: CGFloat {
        if case .split(_, _, _, let ratio) = node.content {
            return ratio
        }
        return 0.5
    }

    private func updateRatio(_ newRatio: CGFloat) {
        if case .split(let axis, let first, let second, _) = node.content {
            node.content = .split(axis: axis, first: first, second: second, ratio: newRatio)
        }
    }
}

struct DividerHandle: View {
    let axis: Axis.Set
    let totalSize: CGFloat
    let dividerThickness: CGFloat
    let currentRatio: CGFloat
    let onRatioChange: (CGFloat) -> Void

    @State private var dragStartRatio: CGFloat = 0
    @State private var isDragging = false

    var body: some View {
        Rectangle()
            .fill(Color(NSColor.separatorColor))
            .frame(
                width: axis == .horizontal ? dividerThickness : nil,
                height: axis == .vertical ? dividerThickness : nil
            )
            .contentShape(Rectangle())
            .onHover { inside in
                if inside {
                    if axis == .horizontal {
                        NSCursor.resizeLeftRight.push()
                    } else {
                        NSCursor.resizeUpDown.push()
                    }
                } else {
                    NSCursor.pop()
                }
            }
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { value in
                        let total = totalSize - dividerThickness
                        guard total > 0 else { return }
                        if !isDragging {
                            isDragging = true
                            dragStartRatio = currentRatio
                        }
                        let delta = axis == .horizontal ? value.translation.width : value.translation.height
                        let newRatio = max(0.1, min(0.9, dragStartRatio + delta / total))
                        onRatioChange(newRatio)
                    }
                    .onEnded { _ in
                        isDragging = false
                    }
            )
    }
}
