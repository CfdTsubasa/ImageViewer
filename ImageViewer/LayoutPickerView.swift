import SwiftUI

struct LayoutPickerState: Identifiable {
    let id = UUID()
    let urls: [URL]         // 空 = 空ペイン作成モード
    let defaultCount: Int
    let apply: (LayoutPattern, Int) -> Void
}

struct LayoutPickerView: View {
    let state: LayoutPickerState
    let onSelect: (LayoutPattern, Int) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var paneCount: Int

    init(state: LayoutPickerState, onSelect: @escaping (LayoutPattern, Int) -> Void) {
        self.state = state
        self.onSelect = onSelect
        _paneCount = State(initialValue: state.defaultCount)
    }

    private var isEmptyMode: Bool { state.urls.isEmpty }
    private var displayCount: Int { isEmptyMode ? paneCount : state.urls.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Select Layout")
                        .font(.headline)
                    if isEmptyMode {
                        Text("\(paneCount) empty panes")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    } else {
                        Text("\(state.urls.count) images")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
                if isEmptyMode {
                    HStack(spacing: 6) {
                        Text("Panes:")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Stepper("\(paneCount)", value: $paneCount, in: 2...9)
                            .fixedSize()
                    }
                }
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }

            ScrollView {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 108), spacing: 10)],
                    spacing: 10
                ) {
                    ForEach(LayoutPattern.allCases) { pattern in
                        LayoutCard(pattern: pattern) {
                            onSelect(pattern, displayCount)
                            dismiss()
                        }
                    }
                }
                .padding(.bottom, 4)
            }
        }
        .padding(20)
        .frame(minWidth: 480, minHeight: 340)
    }
}

struct LayoutCard: View {
    let pattern: LayoutPattern
    let onTap: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 6) {
                LayoutPreviewShape(rects: pattern.previewRects5)
                    .frame(height: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 3))
                Text(pattern.rawValue)
                    .font(.caption)
                    .lineLimit(1)
                    .foregroundColor(.primary)
            }
            .padding(8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isHovered
                          ? Color.accentColor.opacity(0.15)
                          : Color(NSColor.controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isHovered ? Color.accentColor : Color(NSColor.separatorColor),
                            lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

struct LayoutPreviewShape: View {
    let rects: [CGRect]
    private let colors: [Color] = [.blue, .teal, .orange, .purple, .pink]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack(alignment: .topLeading) {
                Color(NSColor.separatorColor).opacity(0.15)
                ForEach(rects.indices, id: \.self) { i in
                    let nr = rects[i]
                    let pad: CGFloat = 1.5
                    colors[i % colors.count]
                        .opacity(0.55)
                        .frame(
                            width: max(1, nr.width * w - pad),
                            height: max(1, nr.height * h - pad)
                        )
                        .offset(x: nr.minX * w + pad / 2,
                                y: nr.minY * h + pad / 2)
                }
            }
        }
    }
}
