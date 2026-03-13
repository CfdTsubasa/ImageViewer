import SwiftUI
import UniformTypeIdentifiers

// MARK: - NSView helpers

struct ScrollWheelHandler: NSViewRepresentable {
    let onScroll: (CGFloat) -> Void
    func makeNSView(context: Context) -> ScrollView { let v = ScrollView(); v.onScroll = onScroll; return v }
    func updateNSView(_ nsView: ScrollView, context: Context) {}
    class ScrollView: NSView {
        var onScroll: ((CGFloat) -> Void)?
        override func scrollWheel(with event: NSEvent) { onScroll?(event.deltaY) }
    }
}

/// Command+クリックを捕捉する透過オーバーレイ
struct CmdClickHandler: NSViewRepresentable {
    let onCmdClick: () -> Void
    func makeNSView(context: Context) -> ClickView { let v = ClickView(); v.onCmdClick = onCmdClick; return v }
    func updateNSView(_ nsView: ClickView, context: Context) { nsView.onCmdClick = onCmdClick }

    class ClickView: NSView {
        var onCmdClick: (() -> Void)?

        // Commandが押されているときだけヒットテストに応答する
        override func hitTest(_ point: NSPoint) -> NSView? {
            NSEvent.modifierFlags.contains(.command) ? self : nil
        }

        override func mouseDown(with event: NSEvent) {
            if event.modifierFlags.contains(.command) {
                onCmdClick?()
            } else {
                super.mouseDown(with: event)
            }
        }
    }
}

// MARK: - ImagePaneView

struct ImagePaneView: View {
    @ObservedObject var node: PaneNode
    let imageURL: URL?
    @EnvironmentObject var appState: AppState
    @State private var isTargeted = false
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    private var isSelected: Bool { appState.isSelected(node) }
    private var selectionCount: Int { appState.selectedNodes.count }

    var body: some View {
        ZStack {
            Color(NSColor.windowBackgroundColor)

            if let url = imageURL, let nsImage = NSImage(contentsOf: url) {
                GeometryReader { geo in
                    let baseWidth = geo.size.height * (nsImage.size.width / max(nsImage.size.height, 1))
                    ZStack {
                        Image(nsImage: nsImage)
                            .resizable()
                            .frame(width: baseWidth, height: geo.size.height)
                            .scaleEffect(scale, anchor: .center)
                            .offset(offset)
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    .contentShape(Rectangle())
                    .gesture(
                        MagnificationGesture()
                            .onChanged { value in scale = max(0.1, lastScale * value) }
                            .onEnded { _ in lastScale = scale }
                    )
                    .simultaneousGesture(
                        DragGesture()
                            .onChanged { value in
                                offset = CGSize(
                                    width: lastOffset.width + value.translation.width,
                                    height: lastOffset.height + value.translation.height
                                )
                            }
                            .onEnded { _ in lastOffset = offset }
                    )
                    .onTapGesture(count: 2) { resetZoom() }
                    .background(
                        ScrollWheelHandler { delta in
                            let factor = delta > 0 ? 0.95 : 1.05
                            scale = max(0.1, min(20.0, scale * factor))
                            lastScale = scale
                        }
                    )
                }
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "photo")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)
                    Text("Drop image(s) here\nor click to open")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
            }

            // ドロップターゲット枠
            if isTargeted {
                RoundedRectangle(cornerRadius: 4)
                    .strokeBorder(Color.accentColor, lineWidth: 2)
                    .padding(2)
            }

            // 選択中の強調枠
            if isSelected {
                Rectangle()
                    .stroke(Color.accentColor, lineWidth: 3)
                    .allowsHitTesting(false)
            }
        }
        .clipped()
        .contentShape(Rectangle())
        .onTapGesture {
            guard imageURL == nil else { return }
            openFilePicker(multiple: false)
        }
        .overlay(
            CmdClickHandler { appState.toggleSelection(node) }
        )
        .onDrop(of: [UTType.fileURL], isTargeted: $isTargeted) { providers in
            handleDrop(providers: providers)
        }
        .contextMenu {
            // 複数選択中の操作
            if isSelected && selectionCount > 1 {
                Button("Close Selected (\(selectionCount))") {
                    appState.closeSelected()
                }
                Button("Deselect All") {
                    appState.clearSelection()
                }
                Divider()
            }

            Button("Split Horizontally") { node.splitHorizontally() }
            Button("Split Vertically")   { node.splitVertically() }

            Divider()
            Button("Open Image...")            { openFilePicker(multiple: false) }
            Button("Open Multiple Images...") { openFilePicker(multiple: true) }
            Button("Layout...") {
                let root = node.rootNode
                let urls = root.collectLeafURLs()
                if urls.count > 1 {
                    appState.showLayoutPicker(for: urls, target: root)
                } else {
                    appState.showEmptyLayoutPicker(target: root, defaultCount: 4)
                }
            }

            if node.parent != nil {
                Divider()
                Button("Close Pane") { node.close() }
            }
            if imageURL != nil {
                Divider()
                Button("Reset Zoom") { resetZoom() }
            }
        }
        .onChange(of: imageURL) { resetZoom() }
    }

    // MARK: - Actions

    private func resetZoom() {
        withAnimation(.easeOut(duration: 0.2)) {
            scale = 1.0; lastScale = 1.0
            offset = .zero; lastOffset = .zero
        }
    }

    private func openFilePicker(multiple: Bool) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = multiple
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.image]
        guard panel.runModal() == .OK else { return }
        let urls = panel.urls
        if urls.count > 1 {
            appState.showLayoutPicker(for: urls, target: node)
        } else if let url = panel.url {
            node.content = .leaf(url)
        }
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard !providers.isEmpty else { return false }

        if providers.count == 1 {
            providers[0].loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                DispatchQueue.main.async {
                    if let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) {
                        node.content = .leaf(url)
                    } else if let url = item as? URL {
                        node.content = .leaf(url)
                    }
                }
            }
            return true
        }

        var urls = [URL?](repeating: nil, count: providers.count)
        let group = DispatchGroup()
        for (i, provider) in providers.enumerated() {
            group.enter()
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                if let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) {
                    urls[i] = url
                } else if let url = item as? URL {
                    urls[i] = url
                }
                group.leave()
            }
        }
        group.notify(queue: .main) {
            let validURLs = urls.compactMap { $0 }
            guard !validURLs.isEmpty else { return }
            appState.showLayoutPicker(for: validURLs, target: node)
        }
        return true
    }
}
