import SwiftUI

struct OfflineGate: View {
    let monitor: NetworkMonitor
    @State private var visible = false
    @State private var reconnected = false

    var body: some View {
        ZStack {
            if visible {
                OfflineView(reconnected: reconnected, monitor: monitor)
                    .transition(.opacity)
            }
        }
        .onAppear { visible = !monitor.isOnline }
        .onChange(of: monitor.isOnline) { _, online in
            if online {
                guard visible else { return }
                withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { reconnected = true }
            } else {
                reconnected = false
                withAnimation(PilotMotion.standard) { visible = true }
            }
        }
        .task(id: reconnected) {
            guard reconnected else { return }
            do { try await Task.sleep(for: .seconds(1.8)) } catch { return }
            withAnimation(PilotMotion.standard) { visible = false }
            reconnected = false
        }
        .sensoryFeedback(.warning, trigger: visible) { old, new in !old && new }
        .sensoryFeedback(.success, trigger: reconnected) { old, new in !old && new }
    }
}

private struct OfflineView: View {
    let reconnected: Bool
    let monitor: NetworkMonitor
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var spinning = false
    @State private var wobbling = false
    @State private var retries = 0
    @State private var failedRetries = 0

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            LinearGradient(
                stops: [.init(color: .white, location: 0.15), .init(color: PilotColor.sky.opacity(reconnected ? 0.7 : 0.4), location: 1)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()
            VStack(spacing: PilotSpacing.extraLarge) {
                Spacer()
                badge
                VStack(spacing: PilotSpacing.small) {
                    Text(reconnected ? "You’re back online!" : "No internet")
                        .font(PilotFont.hero).foregroundStyle(PilotColor.ink)
                        .contentTransition(.opacity)
                    Text(reconnected ? "Let’s find the lowest prices." : "Mila checks live prices across Sri Lanka’s stores, so it needs the internet. Turn on Wi-Fi or mobile data.")
                        .font(PilotFont.body).foregroundStyle(PilotColor.muted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .contentTransition(.opacity)
                }
                .padding(.horizontal, PilotSpacing.extraLarge)
                Spacer()
                if !reconnected {
                    Button("Try again") { retry() }
                        .buttonStyle(PrimaryButtonStyle())
                        .padding(.horizontal, PilotSpacing.screen)
                        .keyframeAnimator(initialValue: 0.0, trigger: failedRetries) { view, offset in
                            view.offset(x: offset)
                        } keyframes: { _ in
                            KeyframeTrack {
                                LinearKeyframe(-12, duration: 0.06)
                                LinearKeyframe(10, duration: 0.08)
                                LinearKeyframe(-6, duration: 0.08)
                                LinearKeyframe(0, duration: 0.08)
                            }
                        }
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: PilotSize.contentWidth)
            .padding(.bottom, PilotSpacing.extraLarge)
        }
        .sensoryFeedback(.impact(weight: .light), trigger: retries)
        .sensoryFeedback(.error, trigger: failedRetries)
        .onAppear {
            guard !reduceMotion else { return }
            spinning = true
            wobbling = true
        }
    }

    private var badge: some View {
        ZStack {
            Starburst(points: 14)
                .fill(reconnected ? PilotColor.sky : PilotColor.lime)
                .frame(width: 250, height: 250)
                .rotationEffect(.degrees(spinning ? 360 : 0))
                .animation(reduceMotion ? nil : .linear(duration: 24).repeatForever(autoreverses: false), value: spinning)
                .scaleEffect(reconnected ? 1.15 : 1)
            if reconnected {
                ConfettiBurst().transition(.identity)
            }
            Image(systemName: reconnected ? "wifi" : "wifi.slash")
                .font(.system(size: 58, weight: .bold))
                .foregroundStyle(PilotColor.ink)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 128, height: 128)
                .background(.white, in: Circle())
                .overlay(Circle().strokeBorder(PilotColor.ink, lineWidth: 2))
                .rotationEffect(.degrees(reconnected ? 0 : (wobbling ? 7 : -7)))
                .animation(reduceMotion || reconnected ? .default : .easeInOut(duration: 1.1).repeatForever(autoreverses: true), value: wobbling)
                .scaleEffect(reconnected ? 1.1 : 1)
        }
        .frame(height: 280)
        .accessibilityHidden(true)
    }

    private func retry() {
        retries += 1
        if monitor.hasConnection { return }
        failedRetries += 1
    }
}

private struct ConfettiBurst: View {
    @State private var exploded = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let colors = [PilotColor.lime, PilotColor.hot, PilotColor.sunny, PilotColor.grape, PilotColor.cobalt, PilotColor.tangerine]

    var body: some View {
        ZStack {
            ForEach(0..<24, id: \.self) { index in
                let angle = Double(index) / 24 * 2 * .pi
                let distance: CGFloat = index.isMultiple(of: 2) ? 170 : 125
                piece(index)
                    .rotationEffect(.degrees(exploded ? Double(index * 47) : 0))
                    .offset(x: exploded ? cos(angle) * distance : 0, y: exploded ? sin(angle) * distance : 0)
                    .opacity(exploded ? 0 : 1)
                    .scaleEffect(exploded ? 1 : 0.3)
            }
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 1.2)) { exploded = true }
        }
    }

    @ViewBuilder
    private func piece(_ index: Int) -> some View {
        let color = colors[index % colors.count]
        if index.isMultiple(of: 3) {
            Circle().fill(color).frame(width: 14, height: 14)
        } else {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 8, height: 18)
        }
    }
}
