import SwiftUI

class AppState: ObservableObject {
    @Published var layoutPickerState: LayoutPickerState? = nil
    @Published var selectedNodes: Set<ObjectIdentifier> = []

    private var nodeRefs: [ObjectIdentifier: WeakRef] = [:]

    private class WeakRef {
        weak var node: PaneNode?
        init(_ node: PaneNode) { self.node = node }
    }

    // MARK: - Layout Picker

    func showLayoutPicker(for urls: [URL], target: PaneNode) {
        layoutPickerState = LayoutPickerState(
            urls: urls,
            defaultCount: urls.count
        ) { [weak self] pattern, _ in
            target.loadImages(urls, pattern: pattern)
            self?.layoutPickerState = nil
        }
    }

    func showEmptyLayoutPicker(target: PaneNode, defaultCount: Int = 4) {
        layoutPickerState = LayoutPickerState(
            urls: [],
            defaultCount: defaultCount
        ) { [weak self] pattern, count in
            target.applyEmptyLayout(pattern: pattern, count: count)
            self?.layoutPickerState = nil
        }
    }

    // MARK: - Selection

    func toggleSelection(_ node: PaneNode) {
        let id = ObjectIdentifier(node)
        if selectedNodes.contains(id) {
            selectedNodes.remove(id)
            nodeRefs.removeValue(forKey: id)
        } else {
            selectedNodes.insert(id)
            nodeRefs[id] = WeakRef(node)
        }
    }

    func clearSelection() {
        selectedNodes.removeAll()
        nodeRefs.removeAll()
    }

    func isSelected(_ node: PaneNode) -> Bool {
        selectedNodes.contains(ObjectIdentifier(node))
    }

    func closeSelected() {
        let nodes = nodeRefs.values.compactMap { $0.node }
        clearSelection()
        nodes.filter { $0.parent != nil }.forEach { $0.close() }
    }
}
