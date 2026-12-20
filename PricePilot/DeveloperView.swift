import SwiftUI

struct DeveloperView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    private var version: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0" }
    private let photoSize: CGFloat = 132

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Text("Who built it?")
                    .font(PilotFont.hero).foregroundStyle(PilotColor.ink)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 64)
                    .padding(.bottom, 150)
                    .background { HeroBackdrop() }
                ZStack(alignment: .top) {
                    PaperShape().fill(.white)
                    VStack(spacing: PilotSpacing.extraLarge) {
                        photo.padding(.top, -photoSize / 2 + 20)
                        Text("Afthal Ahmadh")
                            .font(PilotFont.display).foregroundStyle(PilotColor.ink)
                            .appearAnimation(index: 1)
                        letter.appearAnimation(index: 2)
                        contactButtons.appearAnimation(index: 3)
                        VStack(spacing: PilotSpacing.small) {
                            MilaLogo(size: 26)
                            Text("mila · Version \(version)")
                                .font(PilotFont.caption).foregroundStyle(PilotColor.muted)
                        }
                        .padding(.top, PilotSpacing.large)
                    }
                    .padding(.horizontal, PilotSpacing.screen)
                    .padding(.bottom, 48)
                }
                .padding(.top, -60)
            }
        }
        .background(Color.white.ignoresSafeArea())
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(PilotFont.callout).foregroundStyle(PilotColor.ink)
                    .frame(width: 34, height: 34)
                    .bubble(Circle())
            }
            .buttonStyle(PressableButtonStyle())
            .padding(PilotSpacing.large)
            .accessibilityLabel("Close")
        }
        .presentationDetents([.large])
        .presentationCornerRadius(PilotRadius.large)
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(response: 0.6, dampingFraction: 0.7)) { appeared = true }
        }
    }

    private var photo: some View {
        Image("DeveloperPhoto")
            .resizable()
            .scaledToFill()
            .frame(width: photoSize, height: photoSize)
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(.white, lineWidth: 5))
            .scaleEffect(appeared ? 1 : 0.8)
            .opacity(appeared ? 1 : 0)
            .accessibilityLabel("Photo of Afthal Ahmadh")
    }

    private var letter: some View {
        VStack(alignment: .leading, spacing: PilotSpacing.medium) {
            Text("Thank you so much for getting here!")
                .font(.system(.title3, design: .serif).weight(.semibold))
            Text("I'm Afthal, the creator of Mila. I built it so finding the lowest price across Sri Lanka's stores takes seconds, not an afternoon. I'd really love to hear your feedback, or you can just say hello!")
                .font(.system(.body, design: .serif))
                .lineSpacing(6)
                .fixedSize(horizontal: false, vertical: true)
            Text("Afthal")
                .font(.custom("SnellRoundhand-Bold", size: 34, relativeTo: .title))
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .foregroundStyle(PilotColor.ink)
    }

    private var contactButtons: some View {
        HStack(spacing: PilotSpacing.extraLarge) {
            contactButton(label: "LinkedIn", url: URL(string: "https://www.linkedin.com/in/afthal-ahmadh/")!,
                          fill: PilotColor.cobalt, iconColor: .white) {
                Text("in").font(.system(size: 22, weight: .heavy, design: .rounded))
            }
            contactButton(label: "Email", url: URL(string: "mailto:ahmatafthal@gmail.com")!,
                          fill: PilotColor.lime, iconColor: PilotColor.ink) {
                Image(systemName: "envelope.fill").font(.system(size: 20, weight: .semibold))
            }
            feedbackButton
        }
    }

    private var feedbackButton: some View {
        Button {
            Analytics.track("feedback_requested")
            openURL(Self.feedbackURL)
        } label: {
            contactLabel(label: "Feedback", fill: PilotColor.sunny, iconColor: PilotColor.ink) {
                Image(systemName: "bubble.left.and.text.bubble.right.fill").font(.system(size: 18, weight: .semibold))
            }
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(Text("Feedback"))
    }

    private func contactButton<Icon: View>(label: LocalizedStringKey, url: URL, fill: Color, iconColor: Color,
                                           @ViewBuilder icon: () -> Icon) -> some View {
        Link(destination: url) {
            contactLabel(label: label, fill: fill, iconColor: iconColor, icon: icon)
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(Text(label))
    }

    private func contactLabel<Icon: View>(label: LocalizedStringKey, fill: Color, iconColor: Color,
                                          @ViewBuilder icon: () -> Icon) -> some View {
        VStack(spacing: PilotSpacing.small) {
            icon()
                .foregroundStyle(iconColor)
                .frame(width: 60, height: 60)
                .background(fill, in: Circle())
                .overlay(Circle().strokeBorder(PilotColor.ink, lineWidth: 1))
            Text(label).font(PilotFont.caption).foregroundStyle(PilotColor.muted)
        }
    }

    private static let feedbackURL = URL(string: "mailto:ahmatafthal@gmail.com?subject=Mila%20feedback")!
}

private struct PaperShape: Shape {
    func path(in rect: CGRect) -> Path {
        let edge: CGFloat = 40
        var path = Path()
        path.move(to: CGPoint(x: 0, y: edge + 6))
        path.addCurve(
            to: CGPoint(x: rect.midX, y: edge - 14),
            control1: CGPoint(x: rect.maxX * 0.14, y: edge - 22),
            control2: CGPoint(x: rect.maxX * 0.34, y: edge + 26)
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: edge + 10),
            control1: CGPoint(x: rect.maxX * 0.66, y: edge - 46),
            control2: CGPoint(x: rect.maxX * 0.88, y: edge + 24)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: 0, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
