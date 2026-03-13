import SwiftUI

enum LayoutPattern: String, CaseIterable, Identifiable {
    case autoGrid          = "Auto Grid"
    case horizontal        = "Horizontal"
    case vertical          = "Vertical"
    case twoColumns        = "2 Columns"
    case threeColumns      = "3 Columns"
    case mainLeft          = "Main Left"
    case mainTop           = "Main Top"
    case mainRight         = "Main Right"
    case mainBottom        = "Main Bottom"
    case twoLargePlusStrip = "2 + Strip"

    var id: String { rawValue }

    // 5枚のときの正規化プレビュー矩形 (0-1座標)
    var previewRects5: [CGRect] {
        switch self {
        case .autoGrid:
            return [r(0,0,1/3,1/2), r(1/3,0,1/3,1/2), r(2/3,0,1/3,1/2),
                    r(0,1/2,1/2,1/2), r(1/2,1/2,1/2,1/2)]
        case .horizontal:
            return (0..<5).map { r(CGFloat($0)/5, 0, 1/5, 1) }
        case .vertical:
            return (0..<5).map { r(0, CGFloat($0)/5, 1, 1/5) }
        case .twoColumns:
            return [r(0,0,1/2,1/3), r(0,1/3,1/2,1/3), r(0,2/3,1/2,1/3),
                    r(1/2,0,1/2,1/2), r(1/2,1/2,1/2,1/2)]
        case .threeColumns:
            return [r(0,0,1/3,1/2), r(0,1/2,1/3,1/2),
                    r(1/3,0,1/3,1/2), r(1/3,1/2,1/3,1/2),
                    r(2/3,0,1/3,1)]
        case .mainLeft:
            return [r(0,0,0.6,1),
                    r(0.6,0,0.4,1/4), r(0.6,1/4,0.4,1/4),
                    r(0.6,2/4,0.4,1/4), r(0.6,3/4,0.4,1/4)]
        case .mainTop:
            return [r(0,0,1,0.6),
                    r(0,0.6,1/4,0.4), r(1/4,0.6,1/4,0.4),
                    r(2/4,0.6,1/4,0.4), r(3/4,0.6,1/4,0.4)]
        case .mainRight:
            return [r(0,0,0.4,1/4), r(0,1/4,0.4,1/4),
                    r(0,2/4,0.4,1/4), r(0,3/4,0.4,1/4),
                    r(0.4,0,0.6,1)]
        case .mainBottom:
            return [r(0,0,1/4,0.4), r(1/4,0,1/4,0.4),
                    r(2/4,0,1/4,0.4), r(3/4,0,1/4,0.4),
                    r(0,0.4,1,0.6)]
        case .twoLargePlusStrip:
            return [r(0,0,1/2,0.55), r(1/2,0,1/2,0.55),
                    r(0,0.55,1/3,0.45), r(1/3,0.55,1/3,0.45), r(2/3,0.55,1/3,0.45)]
        }
    }

    func buildEmptyNode(count: Int) -> PaneNode {
        let dummies = (0..<max(count, 1)).map { _ in URL(fileURLWithPath: "/tmp/dummy") }
        let node = buildNode(urls: dummies)
        clearLeafURLs(node)
        return node
    }

    private func clearLeafURLs(_ node: PaneNode) {
        switch node.content {
        case .leaf:
            node.content = .leaf(nil)
        case .split(_, let first, let second, _):
            clearLeafURLs(first)
            clearLeafURLs(second)
        }
    }

    func buildNode(urls: [URL]) -> PaneNode {
        guard !urls.isEmpty else { return PaneNode(content: .leaf(nil)) }
        if urls.count == 1 { return PaneNode(content: .leaf(urls[0])) }

        switch self {
        case .autoGrid:
            let cols = Int(ceil(sqrt(Double(urls.count))))
            var chunks: [[URL]] = []
            var i = 0
            while i < urls.count {
                chunks.append(Array(urls[i..<min(i + cols, urls.count)]))
                i += cols
            }
            return buildVChunks(chunks)

        case .horizontal:
            return buildHRow(urls)

        case .vertical:
            return buildVCol(urls)

        case .twoColumns:
            let mid = (urls.count + 1) / 2
            return hLink(buildVCol(Array(urls[0..<mid])),
                         buildVCol(Array(urls[mid...])), ratio: 0.5)

        case .threeColumns:
            let size = Int(ceil(Double(urls.count) / 3.0))
            var cols: [[URL]] = []
            var i = 0
            while i < urls.count {
                cols.append(Array(urls[i..<min(i + size, urls.count)]))
                i += size
            }
            return buildHCols(cols)

        case .mainLeft:
            return hLink(PaneNode(content: .leaf(urls[0])),
                         buildVCol(Array(urls.dropFirst())), ratio: 0.6)

        case .mainTop:
            return vLink(PaneNode(content: .leaf(urls[0])),
                         buildHRow(Array(urls.dropFirst())), ratio: 0.6)

        case .mainRight:
            return hLink(buildVCol(Array(urls.dropLast())),
                         PaneNode(content: .leaf(urls.last!)), ratio: 0.4)

        case .mainBottom:
            return vLink(buildHRow(Array(urls.dropLast())),
                         PaneNode(content: .leaf(urls.last!)), ratio: 0.4)

        case .twoLargePlusStrip:
            if urls.count == 2 {
                return hLink(PaneNode(content: .leaf(urls[0])),
                             PaneNode(content: .leaf(urls[1])), ratio: 0.5)
            }
            let top = hLink(PaneNode(content: .leaf(urls[0])),
                            PaneNode(content: .leaf(urls[1])), ratio: 0.5)
            let bottom = buildHRow(Array(urls.dropFirst(2)))
            return vLink(top, bottom, ratio: 0.55)
        }
    }

    // MARK: - Private helpers

    private func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
        CGRect(x: x, y: y, width: w, height: h)
    }

    private func buildHRow(_ urls: [URL]) -> PaneNode {
        if urls.count == 1 { return PaneNode(content: .leaf(urls[0])) }
        let mid = (urls.count + 1) / 2
        let left = buildHRow(Array(urls[0..<mid]))
        let right = buildHRow(Array(urls[mid...]))
        return hLink(left, right, ratio: CGFloat(mid) / CGFloat(urls.count))
    }

    private func buildVCol(_ urls: [URL]) -> PaneNode {
        if urls.count == 1 { return PaneNode(content: .leaf(urls[0])) }
        let mid = (urls.count + 1) / 2
        let top = buildVCol(Array(urls[0..<mid]))
        let bottom = buildVCol(Array(urls[mid...]))
        return vLink(top, bottom, ratio: CGFloat(mid) / CGFloat(urls.count))
    }

    private func buildVChunks(_ chunks: [[URL]]) -> PaneNode {
        if chunks.count == 1 { return buildHRow(chunks[0]) }
        let mid = (chunks.count + 1) / 2
        let top = buildVChunks(Array(chunks[0..<mid]))
        let bottom = buildVChunks(Array(chunks[mid...]))
        return vLink(top, bottom, ratio: CGFloat(mid) / CGFloat(chunks.count))
    }

    private func buildHCols(_ cols: [[URL]]) -> PaneNode {
        if cols.count == 1 { return buildVCol(cols[0]) }
        let mid = (cols.count + 1) / 2
        let left = buildHCols(Array(cols[0..<mid]))
        let right = buildHCols(Array(cols[mid...]))
        return hLink(left, right, ratio: CGFloat(mid) / CGFloat(cols.count))
    }

    private func hLink(_ a: PaneNode, _ b: PaneNode, ratio: CGFloat) -> PaneNode {
        let node = PaneNode(content: .split(axis: .horizontal, first: a, second: b, ratio: ratio))
        a.parent = node
        b.parent = node
        return node
    }

    private func vLink(_ a: PaneNode, _ b: PaneNode, ratio: CGFloat) -> PaneNode {
        let node = PaneNode(content: .split(axis: .vertical, first: a, second: b, ratio: ratio))
        a.parent = node
        b.parent = node
        return node
    }
}
