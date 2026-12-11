import SwiftUI

struct MilaLogo: View {
    var size: CGFloat = 34

    var body: some View {
        let outline = size * 0.085
        ZStack {
            ForEach(0..<16, id: \.self) { step in
                let angle = Double(step) / 16 * 2 * .pi
                word.foregroundStyle(PilotColor.ink)
                    .offset(x: cos(angle) * outline, y: sin(angle) * outline + outline * 0.9)
            }
            ForEach(0..<16, id: \.self) { step in
                let angle = Double(step) / 16 * 2 * .pi
                word.foregroundStyle(PilotColor.ink)
                    .offset(x: cos(angle) * outline, y: sin(angle) * outline)
            }
            word.foregroundStyle(.white)
        }
        .padding(.horizontal, outline * 2)
        .rotationEffect(.degrees(-4))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Mila"))
    }

    private var word: Text {
        Text(verbatim: "mila").font(PilotFont.logo(size))
    }
}
