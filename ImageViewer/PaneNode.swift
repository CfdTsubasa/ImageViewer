import SwiftUI

indirect enum PaneContent {
    case leaf(URL?)
    case split(axis: Axis.Set, first: PaneNode, second: PaneNode, ratio: CGFloat)
}

class PaneNode: ObservableObject {
    @Published var content: PaneContent
    weak var parent: PaneNode?

    init(content: PaneContent = .leaf(nil)) {
        self.content = content
    }

    var rootNode: PaneNode {
        var current = self
        while let p = current.parent { current = p }
        return current
    }

    func collectLeafURLs() -> [URL] {
        switch content {
        case .leaf(let url):
            return url.map { [$0] } ?? []
        case .split(_, let first, let second, _):
            return first.collectLeafURLs() + second.collectLeafURLs()
        }
    }

    func splitHorizontally() {
        let currentContent = content
        let first = PaneNode(content: currentContent)
        let second = PaneNode(content: .leaf(nil))
        first.parent = self
        second.parent = self
        content = .split(axis: .horizontal, first: first, second: second, ratio: 0.5)
    }

    func splitVertically() {
        let currentContent = content
        let first = PaneNode(content: currentContent)
        let second = PaneNode(content: .leaf(nil))
        first.parent = self
        second.parent = self
        content = .split(axis: .vertical, first: first, second: second, ratio: 0.5)
    }

    func close() {
        guard let parent = parent else { return }
        guard case .split(_, let first, let second, _) = parent.content else { return }
        let sibling = (first === self) ? second : first
        parent.content = sibling.content
        if case .split(_, let newFirst, let newSecond, _) = parent.content {
            newFirst.parent = parent
            newSecond.parent = parent
        }
    }

    func applyEmptyLayout(pattern: LayoutPattern, count: Int) {
        guard count >= 1 else { return }
        if count == 1 { content = .leaf(nil); return }
        let newNode = pattern.buildEmptyNode(count: count)
        if case .split(let axis, let first, let second, let ratio) = newNode.content {
            first.parent = self
            second.parent = self
            content = .split(axis: axis, first: first, second: second, ratio: ratio)
        }
    }

    func loadImages(_ urls: [URL], pattern: LayoutPattern = .autoGrid) {
        guard !urls.isEmpty else { return }
        if urls.count == 1 {
            content = .leaf(urls[0])
            return
        }
        let newNode = pattern.buildNode(urls: urls)
        if case .split(let axis, let first, let second, let ratio) = newNode.content {
            first.parent = self
            second.parent = self
            content = .split(axis: axis, first: first, second: second, ratio: ratio)
        }
    }
}
