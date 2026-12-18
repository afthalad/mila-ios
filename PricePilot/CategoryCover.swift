import SwiftUI

@MainActor private enum CategoryCoverImages {
    private static var images: [ProductCategory: UIImage] = [:]
    private static let sheet = UIImage(named: "CategoryCovers")?.cgImage

    static func image(for category: ProductCategory) -> UIImage? {
        if let image = images[category] { return image }
        guard let sheet else { return nil }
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
}

struct CategoryCover: View {
    let category: ProductCategory
    var isSelected = false

    var body: some View {
        VStack(spacing: PilotSpacing.small) {
            Color.clear
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    if let image = CategoryCoverImages.image(for: category) {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        PilotColor.surface
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: PilotRadius.large, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: PilotRadius.large, style: .continuous)
                        .strokeBorder(isSelected ? PilotColor.sky : PilotColor.line, lineWidth: isSelected ? 3 : 1)
                )
                .overlay(alignment: .topTrailing) {
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(PilotFont.headline)
                            .foregroundStyle(.white, PilotColor.sky)
                            .padding(PilotSpacing.small)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
            Text(category.name)
                .font(PilotFont.callout).foregroundStyle(PilotColor.ink)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(category.name))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}
