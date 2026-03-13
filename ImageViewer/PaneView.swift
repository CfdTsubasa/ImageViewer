import SwiftUI

struct PaneView: View {
    @ObservedObject var node: PaneNode

    var body: some View {
        switch node.content {
        case .leaf(let url):
            ImagePaneView(node: node, imageURL: url)
        case .split(let axis, let first, let second, _):
            SplitPaneView(node: node, axis: axis, first: first, second: second)
        }
    }
}
