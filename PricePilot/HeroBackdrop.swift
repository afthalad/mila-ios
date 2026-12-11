import SwiftUI

struct HeroBackdrop: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var floating = false

    private struct Sticker {
        enum Kind { case symbol(String), coin, dot }
        let kind: Kind
        let color: Color
        let x: CGFloat
        let y: CGFloat
        let size: CGFloat
        let angle: Double
    }

    private let stickers: [Sticker] = [
        Sticker(kind: .symbol("bag.fill"), color: PilotColor.leaf, x: 0.08, y: 0.3, size: 32, angle: -14),
        Sticker(kind: .symbol("tag.fill"), color: PilotColor.hot, x: 0.07, y: 0.55, size: 24, angle: 18),
        Sticker(kind: .coin, color: PilotColor.sunny, x: 0.22, y: 0.2, size: 16, angle: 0),
        Sticker(kind: .symbol("gift.fill"), color: PilotColor.sunny, x: 0.1, y: 0.88, size: 26, angle: -8),
        Sticker(kind: .symbol("bolt.fill"), color: PilotColor.grape, x: 0.3, y: 0.9, size: 20, angle: 12),
        Sticker(kind: .dot, color: PilotColor.hot, x: 0.38, y: 0.19, size: 9, angle: 0),
        Sticker(kind: .coin, color: PilotColor.sunny, x: 0.05, y: 0.7, size: 13, angle: 0),
        Sticker(kind: .symbol("cart.fill"), color: PilotColor.cobalt, x: 0.92, y: 0.3, size: 30, angle: 10),
        Sticker(kind: .symbol("heart.fill"), color: PilotColor.hot, x: 0.78, y: 0.36, size: 20, angle: -12),
        Sticker(kind: .symbol("gamecontroller.fill"), color: PilotColor.cobalt, x: 0.93, y: 0.58, size: 24, angle: -16),
        Sticker(kind: .symbol("star.fill"), color: PilotColor.tangerine, x: 0.72, y: 0.9, size: 20, angle: 14),
        Sticker(kind: .coin, color: PilotColor.sunny, x: 0.9, y: 0.88, size: 15, angle: 0),
        Sticker(kind: .dot, color: PilotColor.grape, x: 0.96, y: 0.43, size: 9, angle: 0),
        Sticker(kind: .dot, color: PilotColor.tangerine, x: 0.5, y: 0.92, size: 7, angle: 0)
    ]

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(
                    stops: [.init(color: .white, location: 0.4), .init(color: PilotColor.sky, location: 1)],
                    startPoint: .top, endPoint: .bottom
                )
                Starburst(points: 12)
                    .fill(PilotColor.lime.opacity(0.3))
                    .frame(width: 170, height: 150)
                    .position(x: proxy.size.width * 0.08, y: proxy.size.height * 0.55)
                Starburst(points: 12)
                    .fill(PilotColor.lime.opacity(0.3))
                    .frame(width: 170, height: 150)
                    .position(x: proxy.size.width * 0.93, y: proxy.size.height * 0.45)
                ForEach(Array(stickers.enumerated()), id: \.offset) { index, sticker in
                    stickerView(sticker)
                        .padding(4)
                        .drawingGroup()
                        .rotationEffect(.degrees(sticker.angle))
                        .offset(y: floating ? 5 : -5)
                        .animation(
                            reduceMotion ? nil : .easeInOut(duration: 1.8 + Double(index % 4) * 0.3).repeatForever(autoreverses: true),
                            value: floating
                        )
                        .position(x: proxy.size.width * sticker.x, y: proxy.size.height * sticker.y)
                }
            }
        }
        .onAppear { floating = true }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func stickerView(_ sticker: Sticker) -> some View {
        switch sticker.kind {
        case .symbol(let name):
            outlined(Image(systemName: name).font(.system(size: sticker.size, weight: .bold)), color: sticker.color)
        case .coin:
            Circle()
                .fill(sticker.color)
                .overlay(Circle().strokeBorder(PilotColor.tangerine.opacity(0.6), lineWidth: sticker.size * 0.14).padding(sticker.size * 0.16))
                .frame(width: sticker.size * 1.6, height: sticker.size * 1.6)
                .overlay(Circle().strokeBorder(.white, lineWidth: 2.5))
        case .dot:
            Circle().fill(sticker.color).frame(width: sticker.size, height: sticker.size)
        }
    }

    private func outlined(_ image: some View, color: Color) -> some View {
        ZStack {
            ForEach(0..<12, id: \.self) { step in
                let angle = Double(step) / 12 * 2 * .pi
                image.foregroundStyle(.white).offset(x: cos(angle) * 3, y: sin(angle) * 3)
            }
            image.foregroundStyle(color)
        }
    }
}

struct SkyWash: View {
    var body: some View {
        LinearGradient(
            stops: [.init(color: .white, location: 0.25), .init(color: PilotColor.sky.opacity(0.35), location: 1)],
            startPoint: .top, endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

struct Starburst: Shape {
    let points: Int

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        let inner = outer * 0.62
        var path = Path()
        for index in 0..<(points * 2) {
            let radius = index.isMultiple(of: 2) ? outer : inner
            let angle = Double(index) / Double(points * 2) * 2 * .pi - .pi / 2
            let point = CGPoint(x: center.x + cos(angle) * radius * rect.width / (outer * 2),
                                y: center.y + sin(angle) * radius * rect.height / (outer * 2))
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}
