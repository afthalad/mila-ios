import SwiftUI

@MainActor private enum CategoryCoverImages {
    private static var images: [ProductCategory: UIImage] = [:]
    private static let sheet = UIImage(named: "CategoryCovers")?.cgImage

    static func image(for category: ProductCategory) -> UIImage? {
        if let image = images[category] { return image }
        guard let sheet, category.index < 24 else { return nil }
        let width = sheet.width / 6, height = sheet.height / 4
        let rect = CGRect(x: category.index % 6 * width, y: category.index / 6 * height, width: width, height: height)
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
