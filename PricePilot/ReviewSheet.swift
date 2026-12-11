import SwiftUI

struct ReviewSheet: View {
    let onRate: () -> Void
    let onNotNow: () -> Void
    @State private var stars = 5

    var body: some View {
        ScrollView {
            VStack(spacing: PilotSpacing.extraLarge) {
                VStack(spacing: PilotSpacing.small) {
                    MilaLogo(size: 34)
                    Text("Enjoying Mila?").font(PilotFont.title).foregroundStyle(PilotColor.ink)
                    Text("A quick rating helps more people in Sri Lanka find the lowest prices.")
                        .font(PilotFont.body).foregroundStyle(PilotColor.muted)
                        .multilineTextAlignment(.center)
                }
                starRow
                VStack(spacing: PilotSpacing.medium) {
                    Button(action: onRate) {
                        Label("Rate on App Store", systemImage: "star.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    Button("Not now", action: onNotNow)
                        .font(PilotFont.callout).foregroundStyle(PilotColor.muted)
                }
            }
            .padding(.horizontal, PilotSpacing.screen)
            .padding(.top, PilotSpacing.extraLarge)
            .padding(.bottom, PilotSpacing.large)
        }
        .background { SkyWash() }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(PilotRadius.large)
    }

    private var starRow: some View {
        HStack(spacing: PilotSpacing.extraSmall) {
            ForEach(1...5, id: \.self) { star in
                Button { stars = star } label: {
                    Image(systemName: star <= stars ? "star.fill" : "star")
                        .font(.system(size: 40, weight: .semibold))
                        .foregroundStyle(star <= stars ? PilotColor.sunny : PilotColor.ink.opacity(0.25))
                        .scaleEffect(star <= stars ? 1 : 0.86)
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("\(star) stars")
                .accessibilityAddTraits(star <= stars ? .isSelected : [])
            }
        }
        .smoothAnimation(PilotMotion.quick, value: stars)
        .sensoryFeedback(.selection, trigger: stars)
    }
}
