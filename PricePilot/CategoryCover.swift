import SwiftUI

@MainActor private enum CategoryCoverImages {
    private static var images: [ProductCategory: UIImage] = [:]
    private static let sheet = UIImage(named: "CategoryCovers")?.cgImage
    private static let columns = 6

    static func image(for category: ProductCategory) -> UIImage? {
        if let image = images[category] { return image }
        if let own = UIImage(named: "Cover\(category.rawValue)") {
            images[category] = own
            return own
        }
        guard let sheet else { return nil }
        let size = sheet.width / columns
        guard category.index < sheet.height / size * columns else { return nil }
        let rect = CGRect(x: category.index % columns * size, y: category.index / columns * size, width: size, height: size)
        guard let cropped = sheet.cropping(to: rect) else { return nil }
        let image = UIImage(cgImage: cropped)
        images[category] = image
        return image
    }
}

extension ProductCategory {
    var name: LocalizedStringKey { LocalizedStringKey(rawValue) }

    var symbolName: String {
        switch self {
        case .pets: "pawprint.fill"
        case .baby: "stroller.fill"
        case .tools: "wrench.and.screwdriver.fill"
        default: "bag.fill"
        }
    }

    var symbolColor: Color {
        switch self {
        case .pets: PilotColor.tangerine
        case .baby: PilotColor.grape
        case .tools: PilotColor.cobalt
        default: PilotColor.skyDeep
        }
    }
}

struct CategoryCover: View {
    let category: ProductCategory

    var body: some View {
        VStack(spacing: PilotSpacing.small) {
            Color.clear
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    if let image = CategoryCoverImages.image(for: category) {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        ZStack {
                            category.symbolColor.opacity(0.14)
                            Image(systemName: category.symbolName)
                                .font(.system(size: 44, weight: .semibold))
                                .foregroundStyle(category.symbolColor)
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: PilotRadius.large, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: PilotRadius.large, style: .continuous)
                        .strokeBorder(PilotColor.line, lineWidth: 1)
                )
            Text(category.name)
                .font(PilotFont.callout).foregroundStyle(PilotColor.ink)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(category.name))
        .accessibilityAddTraits(.isButton)
    }
}
