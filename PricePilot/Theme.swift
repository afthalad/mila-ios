import SwiftUI

enum PilotColor {
    static let ink = Color(red: 0.059, green: 0.067, blue: 0.078)
    static let sky = Color(red: 0, green: 0.816, blue: 1)
    static let skyDeep = Color(red: 0, green: 0.651, blue: 1)
    static let lime = Color(red: 0.718, green: 1, blue: 0)
    static let hot = Color(red: 1, green: 0.035, blue: 0.361)
    static let searchBorder = Color(red: 0.859, green: 0.984, blue: 1)
    static let sunny = Color(red: 1, green: 0.76, blue: 0.1)
    static let grape = Color(red: 0.55, green: 0.42, blue: 1)
    static let cobalt = Color(red: 0.24, green: 0.48, blue: 1)
    static let leaf = Color(red: 0.3, green: 0.78, blue: 0.35)
    static let tangerine = Color(red: 1, green: 0.48, blue: 0.1)
    static let muted = Color(red: 0.45, green: 0.47, blue: 0.50)
    static let surface = Color(red: 0.955, green: 0.96, blue: 0.965)
    static let line = Color.black.opacity(0.08)
    static let background = Color.white
    static let savings = Color(red: 0.05, green: 0.55, blue: 0.31)
    static let savingsOnDark = Color(red: 0.45, green: 0.85, blue: 0.6)
}

enum PilotFont {
    static let hero = custom(34, .largeTitle, .bold)
    static let display = custom(34, .largeTitle, .semibold)
    static let title = custom(25, .title2, .semibold)
    static let headline = custom(19, .headline, .bold)
    static let body = custom(16, .body, .medium)
    static let callout = custom(14, .subheadline, .semibold)
    static let caption = custom(13, .footnote, .medium)
    static let label = custom(11, .caption2, .bold)
    static let price = custom(18, .headline, .bold)
    static let priceLarge = custom(36, .largeTitle, .bold)

    static func handwriting(_ size: CGFloat) -> Font {
        Font.custom("Kalam-Bold", size: size, relativeTo: .title2)
    }

    static func logo(_ size: CGFloat) -> Font {
        Font.custom("Pacifico-Regular", fixedSize: size)
    }

    private static func custom(_ size: CGFloat, _ style: Font.TextStyle, _ weight: Font.Weight) -> Font {
        Font.custom(fontName(for: weight), size: size, relativeTo: style)
    }

    private static func fontName(for weight: Font.Weight) -> String {
        switch weight {
        case .bold, .heavy, .black: "GeneralSans-Bold"
        case .semibold: "GeneralSans-Semibold"
        case .medium: "GeneralSans-Medium"
        default: "GeneralSans-Regular"
        }
    }
}

enum PilotSpacing {
    static let extraSmall: CGFloat = 4
    static let small: CGFloat = 8
    static let medium: CGFloat = 12
    static let large: CGFloat = 16
    static let extraLarge: CGFloat = 24
    static let screen: CGFloat = 20
}

enum PilotRadius {
    static let small: CGFloat = 10
    static let medium: CGFloat = 16
    static let large: CGFloat = 22
}

enum PilotSize {
    static let control: CGFloat = 44
    static let field: CGFloat = 56
    static let thumbnail: CGFloat = 76
    static let contentWidth: CGFloat = 560
}

enum PilotMotion {
    static let standard = Animation.smooth(duration: 0.4)
    static let quick = Animation.snappy(duration: 0.22)
    static func staggered(_ index: Int) -> Animation {
        .smooth(duration: 0.5).delay(Double(min(index, 8)) * 0.06)
    }
}

struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(PilotMotion.quick, value: configuration.isPressed)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(PilotFont.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: PilotSize.field)
            .background(PilotColor.ink, in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(PilotMotion.quick, value: configuration.isPressed)
    }
}

private struct SmoothAnimation<Value: Equatable>: ViewModifier {
    let animation: Animation
    let value: Value
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : animation, value: value)
    }
}

private struct AppearAnimation: ViewModifier {
    let index: Int
    @State private var visible = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func body(content: Content) -> some View {
        content
            .opacity(visible || reduceMotion ? 1 : 0)
            .offset(y: visible || reduceMotion ? 0 : 14)
            .onAppear {
                guard !visible else { return }
                withAnimation(PilotMotion.staggered(index)) { visible = true }
            }
    }
}

extension View {
    func smoothAnimation<Value: Equatable>(_ animation: Animation = PilotMotion.standard, value: Value) -> some View {
        modifier(SmoothAnimation(animation: animation, value: value))
    }

    func appearAnimation(index: Int = 0) -> some View {
        modifier(AppearAnimation(index: index))
    }

    func cardStyle(radius: CGFloat = PilotRadius.medium) -> some View {
        bubble(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }

    func bubble<S: InsettableShape>(_ shape: S) -> some View {
        background(.white, in: shape)
            .overlay(shape.strokeBorder(PilotColor.searchBorder, lineWidth: 1.25))
    }
}
