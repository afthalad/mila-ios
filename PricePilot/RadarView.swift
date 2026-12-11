import SwiftUI

struct RadarView: View {
    let stores: [Retailer]
    let pending: [Retailer]
    let offers: [LaptopOffer]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let size: CGFloat = 290

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let sweep = (time * 140).truncatingRemainder(dividingBy: 360)
            ZStack {
                ForEach(1...3, id: \.self) { ring in
                    Circle()
                        .strokeBorder(.white, lineWidth: 1.5)
                        .frame(width: size * CGFloat(ring) / 3, height: size * CGFloat(ring) / 3)
                }
                ForEach(0..<3, id: \.self) { wave in
                    let progress = (time / 2.4 + Double(wave) / 3).truncatingRemainder(dividingBy: 1)
                    Circle()
                        .stroke(PilotColor.sky.opacity(0.6 * (1 - progress)), lineWidth: 2)
                        .frame(width: size * progress, height: size * progress)
                }
                Circle()
                    .fill(AngularGradient(
                        gradient: Gradient(stops: [
                            .init(color: .clear, location: 0),
                            .init(color: .clear, location: 0.72),
                            .init(color: PilotColor.sky.opacity(0.4), location: 1)
                        ]),
                        center: .center
                    ))
                    .rotationEffect(.degrees(sweep))
                ForEach(Array(stores.enumerated()), id: \.element) { index, store in
                    storeIcon(store, index: index, sweep: sweep)
                }
                MilaLogo(size: 20)
                    .frame(width: 78, height: 78)
                    .background(.white, in: Circle())
                    .overlay(Circle().strokeBorder(PilotColor.sky, lineWidth: 2))
            }
            .frame(width: size, height: size)
            .sensoryFeedback(trigger: Int(time * 140 / 360)) { _, _ in
                pending.isEmpty ? nil : .impact(flexibility: .soft, intensity: 0.6)
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: offers.count)
        .accessibilityHidden(true)
    }

    private func storeIcon(_ store: Retailer, index: Int, sweep: Double) -> some View {
        let crowded = stores.count > 20
        let rings: [CGFloat] = crowded ? [0.9, 0.68, 0.46] : [0.84, 0.56]
        let angle = Double(index) / Double(max(stores.count, 1)) * 360 - 90
        let radius = size / 2 * rings[index % rings.count]
        let found = offers.contains { $0.retailer == store }
        let searching = pending.contains(store)
        let passed = (sweep - angle + 720).truncatingRemainder(dividingBy: 360)
        let glow = max(0, 1 - passed / 240)
        let opacity = searching ? (reduceMotion ? 1 : 0.35 + 0.65 * glow) : (found ? 1 : 0.35)
        let scale = searching && !reduceMotion ? 0.8 + 0.3 * glow : 1
        return StoreFavicon(store: store, size: crowded ? 24 : 36)
            .overlay(alignment: .bottomTrailing) {
                if found {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(PilotColor.savings)
                        .background(.white, in: Circle())
                        .offset(x: 3, y: 3)
                }
            }
            .scaleEffect(scale)
            .opacity(opacity)
            .offset(x: cos(angle * .pi / 180) * radius, y: sin(angle * .pi / 180) * radius)
    }
}

private struct StoreFavicon: View {
    let store: Retailer
    let size: CGFloat
    var body: some View {
        StoreLogo(store: store, letterFont: size < 30 ? PilotFont.label : PilotFont.callout)
            .frame(width: size * 0.62, height: size * 0.62)
            .frame(width: size, height: size)
            .background(.white, in: Circle())
            .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
    }
}
