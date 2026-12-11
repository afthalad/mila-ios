import SwiftUI

struct OfferSheet: View {
    let offer: LaptopOffer
    let suggestion: Decimal?
    @EnvironmentObject private var savings: SavingsLedger
    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss
    @State private var failed = false

    private var specs: [String] {
        [
            offer.specs.cpu?.capitalized,
            offer.specs.gpu,
            offer.specs.ramGB.map { "\($0) GB RAM" },
            offer.specs.storageGB.map(storage),
            offer.specs.display?.lowercased()
        ].compactMap { $0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: PilotSpacing.large) {
            HStack(alignment: .top, spacing: PilotSpacing.medium) {
                ProductImage(url: offer.imageURL)
                    .padding(PilotSpacing.small)
                    .frame(width: 88, height: 88)
                    .background(.white, in: RoundedRectangle(cornerRadius: PilotRadius.small, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: PilotRadius.small, style: .continuous).strokeBorder(PilotColor.searchBorder, lineWidth: 1.25))
                VStack(alignment: .leading, spacing: PilotSpacing.extraSmall) {
                    StoreBadge(offer: offer)
                    Text(offer.title)
                        .font(PilotFont.callout).foregroundStyle(PilotColor.ink)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                    StockLabel(stock: offer.stock).font(PilotFont.caption)
                }
            }
            HStack(alignment: .firstTextBaseline) {
                Text(offer.displayPrice.map { LocalizedStringKey(stringLiteral: $0.lkr) } ?? "See price at store")
                    .font(offer.displayPrice == nil ? PilotFont.headline : PilotFont.priceLarge)
                    .foregroundStyle(PilotColor.ink)
                    .lineLimit(1).minimumScaleFactor(0.7)
                Spacer()
                if let suggestion {
                    Text("Save \(suggestion.lkr)").font(PilotFont.callout).foregroundStyle(PilotColor.ink)
                        .padding(.horizontal, PilotSpacing.small).padding(.vertical, 3)
                        .background(PilotColor.lime, in: Capsule())
                        .overlay(Capsule().strokeBorder(PilotColor.ink, lineWidth: 1))
                }
            }
            if !specs.isEmpty {
                Text(specs.joined(separator: " · "))
                    .font(PilotFont.caption).foregroundStyle(PilotColor.muted)
                    .lineLimit(2)
            }
            HStack(spacing: PilotSpacing.small) {
                Button(action: openStore) {
                    Label("Open at \(offer.retailer.name)", systemImage: "arrow.up.right")
                        .labelStyle(TrailingIconLabelStyle())
                }
                .buttonStyle(PrimaryButtonStyle())
                ShareLink(item: offer.productURL, subject: Text(offer.title),
                          message: Text(offer.displayPrice.map { "\(offer.title) · \($0.lkr) at \(offer.retailer.name)" } ?? offer.title)) {
                    Image(systemName: "square.and.arrow.up")
                        .font(PilotFont.headline).foregroundStyle(PilotColor.ink)
                        .frame(width: PilotSize.field, height: PilotSize.field)
                        .bubble(Circle())
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("Share")
            }
            Text("Prices and stock can change. Check the final price on the store's page.")
                .font(PilotFont.caption).foregroundStyle(PilotColor.muted)
        }
        .padding(PilotSpacing.screen)
        .padding(.top, PilotSpacing.small)
        .frame(maxHeight: .infinity, alignment: .top)
        .background { SkyWash() }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(PilotRadius.large)
        .alert("Couldn’t open the store page", isPresented: $failed) { Button("OK") {} }
    }

    private func openStore() {
        let visit = savings.begin(offer, suggestion)
        openURL(offer.productURL) { accepted in
            if accepted {
                dismiss()
            } else {
                savings.reject(visit)
                failed = true
            }
        }
    }

    private func storage(_ gigabytes: Int) -> String {
        gigabytes >= 1024 && gigabytes.isMultiple(of: 1024) ? "\(gigabytes / 1024) TB" : "\(gigabytes) GB"
    }
}

struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: PilotSpacing.small) {
            configuration.title
            configuration.icon
        }
    }
}
