import SwiftUI

struct PickerView: View {
    @EnvironmentObject private var controller: PickerController

    private let iconSize: CGFloat = 96
    private let cellSize: CGFloat = 112
    private let highlightInset: CGFloat = 6

    private var selectedBrowser: Browser? {
        controller.browsers.first { $0.id == controller.highlightedID }
    }

    var body: some View {
        VStack(spacing: 18) {
            iconRow
            labels
        }
        .padding(.horizontal, 28)
        .padding(.top, 28)
        .padding(.bottom, 24)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(.white.opacity(0.18), lineWidth: 0.5)
                }
                .shadow(color: .black.opacity(0.35), radius: 40, y: 18)
        }
        .preferredColorScheme(.dark)
        .focusable()
        .onKeyPress(.escape) {
            controller.cancel()
            return .handled
        }
    }

    private var iconRow: some View {
        HStack(spacing: 10) {
            ForEach(controller.browsers) { browser in
                let selected = browser.id == controller.highlightedID
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(.white.opacity(selected ? 0.22 : 0))
                        .frame(width: cellSize - highlightInset, height: cellSize - highlightInset)
                        .animation(.easeOut(duration: 0.12), value: selected)

                    Image(nsImage: browser.icon)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: iconSize, height: iconSize)
                        .shadow(color: .black.opacity(0.35), radius: 8, y: 4)
                        .scaleEffect(selected ? 1.04 : 1.0)
                        .animation(.spring(response: 0.22, dampingFraction: 0.72), value: selected)
                }
                .frame(width: cellSize, height: cellSize)
                .contentShape(Rectangle())
                .onTapGesture {
                    controller.selectBrowser(browser)
                }
                .onHover { hovering in
                    if hovering {
                        controller.highlightedID = browser.id
                    }
                }
            }
        }
    }

    private var labels: some View {
        VStack(spacing: 6) {
            Text(selectedBrowser?.name ?? " ")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)
                .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
                .frame(maxWidth: .infinity)
                .animation(.easeOut(duration: 0.1), value: controller.highlightedID)

            if let subtitle = subtitleText {
                Text(subtitle)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: 420)
            }
        }
        .frame(minHeight: 40)
    }

    private var subtitleText: String? {
        let host = controller.url?.host
        let source = controller.sourceAppName
        switch (host, source) {
        case let (h?, s?): return "\(h) · from \(s)"
        case let (h?, nil): return h
        case let (nil, s?): return "from \(s)"
        default: return nil
        }
    }
}
