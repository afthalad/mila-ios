import SwiftUI

// A small on/off button for one store, shown under the categories.
struct StoreChip: View {
    let store: Retailer
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: PilotSpacing.small) {
                StoreLogo(store: store, letterFont: PilotFont.caption)
                    .frame(width: 20, height: 20)
                    .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                Text(verbatim: store.name)
                    .font(PilotFont.callout)
                    .lineLimit(1)
                Image(systemName: isOn ? "checkmark" : "plus")
                    .font(PilotFont.caption)
            }
            .foregroundStyle(PilotColor.ink)
            .padding(.horizontal, PilotSpacing.medium)
            .frame(height: 38)
            .bubble(Capsule())
            .overlay(Capsule().strokeBorder(isOn ? PilotColor.sky : .clear, lineWidth: 2))
            .opacity(isOn ? 1 : 0.5)
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(Text(verbatim: store.name))
        .accessibilityValue(isOn ? Text("On") : Text("Off"))
        .accessibilityHint("Turn this store on or off for the search")
    }
}
