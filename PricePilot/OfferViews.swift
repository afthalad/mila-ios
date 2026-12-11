import SwiftUI

struct ProductImage: View {
    let url: URL?
    var body: some View {
        AsyncImage(url: url, transaction: Transaction(animation: PilotMotion.standard)) { phase in
            if let image = phase.image {
                image.resizable().scaledToFit().transition(.opacity)
            } else {
                Image(systemName: "shippingbox").foregroundStyle(PilotColor.muted.opacity(0.6))
            }
        }
    }
}

struct StoreLogo: View {
    let store: Retailer
    var letterFont: Font = PilotFont.callout
    var letterColor: Color = PilotColor.ink
    var body: some View {
        if let image = UIImage(named: store.iconName) {
            Image(uiImage: image).resizable().scaledToFit()
        } else {
            Text(store.name.prefix(1)).font(letterFont).foregroundStyle(letterColor)
        }
    }
}

struct StoreBadge: View {
    let offer: LaptopOffer
    var tint: Color = PilotColor.muted
    var body: some View {
        HStack(spacing: PilotSpacing.small - 2) {
            StoreLogo(store: offer.retailer, letterFont: PilotFont.label, letterColor: tint)
                .frame(width: 16, height: 16)
            .background(.white, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
            Text(offer.retailer.name).font(PilotFont.label).foregroundStyle(tint)
        }
    }
}

struct StockLabel: View {
    let stock: Stock
    var body: some View {
        switch stock {
        case .inStock:
            Label("In stock", systemImage: "checkmark.circle.fill").foregroundStyle(PilotColor.savings)
        case .outOfStock:
            Label("Out of stock", systemImage: "xmark.circle").foregroundStyle(PilotColor.muted)
        case .unknown:
            EmptyView()
        }
    }
}

struct OfferRow: View {
    let offer: LaptopOffer
    let isLowest: Bool
    let difference: Decimal?
    private var unavailable: Bool { offer.stock == .outOfStock }
    var body: some View {
        HStack(spacing: PilotSpacing.medium) {
            ProductImage(url: offer.imageURL)
                .padding(PilotSpacing.small)
                .frame(width: PilotSize.thumbnail, height: PilotSize.thumbnail)
                .background(.white, in: RoundedRectangle(cornerRadius: PilotRadius.small, style: .continuous))
                .opacity(unavailable ? 0.5 : 1)
            VStack(alignment: .leading, spacing: PilotSpacing.extraSmall) {
                Text(offer.title)
                    .font(PilotFont.callout).foregroundStyle(PilotColor.ink)
                    .lineLimit(1).truncationMode(.tail)
                HStack(alignment: .firstTextBaseline, spacing: PilotSpacing.small - 2) {
                    Text(offer.displayPrice.map { LocalizedStringKey(stringLiteral: $0.lkr) } ?? "See price at store")
                        .font(offer.displayPrice == nil ? PilotFont.caption : PilotFont.price)
                        .foregroundStyle(unavailable ? PilotColor.muted : PilotColor.ink)
                        .strikethrough(unavailable && offer.displayPrice != nil)
                    if isLowest {
                        Text("LOWEST").font(PilotFont.label).tracking(0.6).foregroundStyle(.white)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(PilotColor.hot, in: Capsule())
                    }
                    if let difference {
                        Text("+" + difference.lkr).font(PilotFont.caption).foregroundStyle(PilotColor.muted)
                    }
                }
                StockLabel(stock: offer.stock).font(PilotFont.caption)
                StoreBadge(offer: offer).padding(.top, 2)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(PilotFont.caption.weight(.semibold)).foregroundStyle(PilotColor.muted.opacity(0.7))
        }
        .padding(PilotSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
        .overlay(RoundedRectangle(cornerRadius: PilotRadius.medium, style: .continuous)
            .strokeBorder(isLowest ? PilotColor.sky : .clear, lineWidth: 1.75))
        .contentShape(RoundedRectangle(cornerRadius: PilotRadius.medium, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(offer.retailer.name), \(offer.title), \(offer.displayPrice?.lkr ?? "price unavailable")\(isLowest ? ", lowest price" : "")\(unavailable ? ", out of stock" : "")")
    }
}

struct LowestPriceCard: View {
    let offer: LaptopOffer
    let price: Decimal
    let saving: Decimal?
    @State private var shine = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        HStack(spacing: PilotSpacing.medium) {
            VStack(alignment: .leading, spacing: PilotSpacing.small) {
                Text("LOWEST PRICE")
                    .font(PilotFont.label).tracking(0.8).foregroundStyle(PilotColor.ink)
                    .padding(.horizontal, PilotSpacing.small).padding(.vertical, 3)
                    .background(PilotColor.lime, in: Capsule())
                    .overlay(Capsule().strokeBorder(PilotColor.ink, lineWidth: 1))
                    .rotationEffect(.degrees(-3))
                Text(price.lkr).font(PilotFont.priceLarge).foregroundStyle(PilotColor.ink)
                    .contentTransition(.numericText())
                    .minimumScaleFactor(0.7).lineLimit(1)
                Text(offer.title).font(PilotFont.caption).foregroundStyle(PilotColor.ink.opacity(0.75)).lineLimit(1)
                if let saving {
                    Text("Save \(saving.lkr)")
                        .font(PilotFont.callout).foregroundStyle(PilotColor.ink)
                        .padding(.horizontal, PilotSpacing.small).padding(.vertical, 3)
                        .background(.white, in: Capsule())
                }
                StoreBadge(offer: offer, tint: PilotColor.ink.opacity(0.75)).padding(.top, 2)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(PilotFont.caption.weight(.semibold)).foregroundStyle(PilotColor.ink.opacity(0.6))
        }
        .padding(PilotSpacing.screen)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(colors: [PilotColor.sky, PilotColor.sky.opacity(0.75)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: PilotRadius.large, style: .continuous)
        )
        .overlay {
            GeometryReader { proxy in
                LinearGradient(colors: [.clear, .white.opacity(0.22), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: proxy.size.width * 0.45, height: proxy.size.height * 2)
                    .rotationEffect(.degrees(20))
                    .offset(x: shine ? proxy.size.width * 1.2 : -proxy.size.width * 0.6, y: -proxy.size.height / 2)
            }
            .clipShape(RoundedRectangle(cornerRadius: PilotRadius.large, style: .continuous))
            .allowsHitTesting(false)
        }
        .onAppear {
            guard !reduceMotion, !shine else { return }
            withAnimation(.easeInOut(duration: 1.1).delay(0.4)) { shine = true }
        }
        .accessibilityElement(children: .combine)
    }
}
