import SwiftUI

struct ContentView: View {
    @StateObject private var rootNode = PaneNode(content: .leaf(nil))
    @StateObject private var appState = AppState()

    var body: some View {
        PaneView(node: rootNode)
            .frame(minWidth: 400, minHeight: 300)
            .environmentObject(appState)
            .sheet(item: $appState.layoutPickerState) { state in
                LayoutPickerView(state: state) { pattern, count in
                    state.apply(pattern, count)
                }
            }
    }
}
