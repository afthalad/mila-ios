import SwiftUI

struct CategoryTipCard: View {
    let onDone: () -> Void

    private let examples: [ProductCategory] = [.phones, .laptops, .automobile]

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: PilotSpacing.small) {
                Image(systemName: "sparkles")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(PilotColor.ink)
                    .frame(width: 36, height: 36)
                    .background(PilotColor.lime, in: Circle())
                    .overlay(Circle().strokeBorder(PilotColor.ink, lineWidth: 1.5))
                Text("NEW")
                    .font(PilotFont.title).fontWeight(.heavy).tracking(2)
                    .foregroundStyle(PilotColor.ink)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Text("Faster category search")
                .font(PilotFont.headline).foregroundStyle(PilotColor.ink)
                .padding(.top, PilotSpacing.medium)
            Text("Tap a category to see popular products. Mila searches only the stores that sell them, so you get results faster.")
                .font(PilotFont.body).foregroundStyle(PilotColor.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, PilotSpacing.small)
            HStack(spacing: PilotSpacing.medium) {
                ForEach(Array(examples.enumerated()), id: \.element) { index, item in
                    CategoryCover(category: item)
                        .appearAnimation(index: index)
                }
            }
            .padding(.top, PilotSpacing.extraLarge)
            .accessibilityHidden(true)
            Button("Got it", action: onDone)
                .buttonStyle(PrimaryButtonStyle())
                .padding(.vertical, PilotSpacing.extraLarge)
        }
        .padding(.horizontal, PilotSpacing.extraLarge)
        .padding(.top, PilotSpacing.extraLarge)
        .frame(maxWidth: 420)
        .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 24, y: 10)
    }
}
