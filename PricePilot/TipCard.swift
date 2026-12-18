import SwiftUI

struct TipCard: View {
    let onDone: () -> Void
    let onClose: () -> Void
    @State private var page = 0

    private let lastPage = 2

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                categorySearchSlide.tag(0)
                newCategoriesSlide.tag(1)
                exactNameSlide.tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 400)
            HStack(spacing: PilotSpacing.small) {
                ForEach(0...lastPage, id: \.self) { index in
                    Capsule()
                        .fill(index == page ? PilotColor.ink : PilotColor.ink.opacity(0.18))
                        .frame(width: index == page ? 22 : 8, height: 8)
                }
            }
            .smoothAnimation(PilotMotion.quick, value: page)
            .accessibilityHidden(true)
            Button(page == lastPage ? LocalizedStringKey("Got it") : LocalizedStringKey("Next")) {
                if page == lastPage { onDone() } else { page += 1 }
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.top, PilotSpacing.extraLarge)
            Button("Close", action: onClose)
                .font(PilotFont.callout).foregroundStyle(PilotColor.muted)
                .frame(minHeight: PilotSize.control)
                .padding(.top, PilotSpacing.extraSmall)
        }
        .smoothAnimation(value: page)
        .padding(.horizontal, PilotSpacing.extraLarge)
        .padding(.top, PilotSpacing.extraLarge)
        .padding(.bottom, PilotSpacing.small)
        .frame(maxWidth: 420)
        .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 24, y: 10)
    }

    private var categorySearchSlide: some View {
        slide(symbol: "sparkles", color: PilotColor.lime, badge: "NEW",
              title: "Faster category search",
              text: "Tap a category to see popular products. Mila searches only the stores that sell them, so you get results faster.") {
            covers([.phones, .laptops, .televisions])
        }
    }

    private var newCategoriesSlide: some View {
        slide(symbol: "sparkles", color: PilotColor.lime, badge: "NEW",
              title: "New categories",
              text: "Now you can also compare prices for Automobile, Pets, Baby and Tools, with new stores for each.") {
            covers([.automobile, .pets, .baby, .tools])
        }
    }

    private var exactNameSlide: some View {
        slide(symbol: "lightbulb.fill", color: PilotColor.sunny, badge: "TIP",
              title: nil,
              text: "Want the exact product and the real lowest price? We recommend typing its exact name.") {
            VStack(spacing: 0) {
                TipPaper(text: "smartphone", recommended: false, tilt: -2)
                SketchArrow().frame(width: 70, height: 44)
                TipPaper(text: "Samsung A30 smartphone", recommended: true, tilt: 1.5)
            }
            .padding(.horizontal, PilotSpacing.medium)
            .padding(.bottom, PilotSpacing.medium)
        }
    }

    private func covers(_ items: [ProductCategory]) -> some View {
        HStack(spacing: items.count > 3 ? PilotSpacing.small : PilotSpacing.medium) {
            ForEach(items, id: \.self) { item in
                CategoryCover(category: item)
            }
        }
        .accessibilityHidden(true)
    }

    private func slide<Picture: View>(symbol: String, color: Color, badge: LocalizedStringKey, title: LocalizedStringKey?,
                                      text: LocalizedStringKey, @ViewBuilder picture: () -> Picture) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: PilotSpacing.small) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(PilotColor.ink)
                    .frame(width: 36, height: 36)
                    .background(color, in: Circle())
                    .overlay(Circle().strokeBorder(PilotColor.ink, lineWidth: 1.5))
                Text(badge)
                    .font(PilotFont.title).fontWeight(.heavy).tracking(2)
                    .foregroundStyle(PilotColor.ink)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            if let title {
                Text(title)
                    .font(PilotFont.headline).foregroundStyle(PilotColor.ink)
                    .padding(.top, PilotSpacing.medium)
            }
            Text(text)
                .font(PilotFont.body).foregroundStyle(PilotColor.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, PilotSpacing.small)
            Spacer(minLength: PilotSpacing.large)
            picture()
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 2)
    }
}

struct TipPaper: View {
    let text: String
    let recommended: Bool
    var tilt: Double = 0

    var body: some View {
        ZStack {
            CutPaper()
                .fill(Color(red: 1, green: 0.992, blue: 0.953))
                .shadow(color: .black.opacity(0.18), radius: 3, y: 2)
            RuledLines()
                .clipShape(CutPaper())
            Text(verbatim: text)
                .font(PilotFont.handwriting(28)).foregroundStyle(PilotColor.ink)
                .lineLimit(1).minimumScaleFactor(0.5)
                .padding(.horizontal, 40)
        }
        .frame(height: 88)
        .overlay(alignment: .bottomTrailing) {
            Image(systemName: recommended ? "checkmark" : "xmark")
                .font(.system(size: 18, weight: .heavy))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(recommended ? PilotColor.leaf : PilotColor.hot, in: Circle())
                .overlay(Circle().strokeBorder(.white, lineWidth: 3))
                .shadow(color: .black.opacity(0.2), radius: 3, y: 2)
                .offset(x: 8, y: 10)
        }
        .rotationEffect(.degrees(tilt))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: text + ", ") + Text(recommended ? "Recommended" : "Not recommended"))
    }
}

struct CutPaper: Shape {
    var tooth: CGFloat = 10
    var depth: CGFloat = 4

    func path(in rect: CGRect) -> Path {
        let topLeft = CGPoint(x: rect.minX + depth, y: rect.minY + depth)
        let topRight = CGPoint(x: rect.maxX - depth, y: rect.minY + depth)
        let bottomRight = CGPoint(x: rect.maxX - depth, y: rect.maxY - depth)
        let bottomLeft = CGPoint(x: rect.minX + depth, y: rect.maxY - depth)
        var path = Path()
        path.move(to: topLeft)
        func edge(from start: CGPoint, to end: CGPoint, outward: CGVector) {
            let length = hypot(end.x - start.x, end.y - start.y)
            let teeth = max(2, Int((length / tooth / 2).rounded()) * 2)
            for step in 1...teeth {
                let progress = CGFloat(step) / CGFloat(teeth)
                let lift: CGFloat = step.isMultiple(of: 2) ? 0 : 1
                path.addLine(to: CGPoint(
                    x: start.x + (end.x - start.x) * progress + outward.dx * lift,
                    y: start.y + (end.y - start.y) * progress + outward.dy * lift
                ))
            }
        }
        edge(from: topLeft, to: topRight, outward: CGVector(dx: 0, dy: -depth))
        edge(from: topRight, to: bottomRight, outward: CGVector(dx: depth, dy: 0))
        edge(from: bottomRight, to: bottomLeft, outward: CGVector(dx: 0, dy: depth))
        edge(from: bottomLeft, to: topLeft, outward: CGVector(dx: -depth, dy: 0))
        path.closeSubpath()
        return path
    }
}

private struct RuledLines: View {
    var body: some View {
        Canvas { context, size in
            var rules = Path()
            var y: CGFloat = 22
            while y < size.height {
                rules.move(to: CGPoint(x: 0, y: y))
                rules.addLine(to: CGPoint(x: size.width, y: y))
                y += 18
            }
            context.stroke(rules, with: .color(PilotColor.skyDeep.opacity(0.18)), lineWidth: 1)
            var margin = Path()
            margin.move(to: CGPoint(x: 26, y: 0))
            margin.addLine(to: CGPoint(x: 26, y: size.height))
            context.stroke(margin, with: .color(PilotColor.hot.opacity(0.35)), lineWidth: 1.2)
        }
    }
}

struct SketchArrow: View {
    var body: some View {
        Canvas { context, size in
            let tip = CGPoint(x: size.width * 0.56, y: size.height - 6)
            let passes: [(shift: CGSize, width: CGFloat, opacity: Double)] = [
                (.zero, 2.6, 1), (CGSize(width: 1.4, height: -0.8), 1.4, 0.55)
            ]
            for pass in passes {
                var shaft = Path()
                shaft.move(to: CGPoint(x: size.width * 0.42 + pass.shift.width, y: 8 + pass.shift.height))
                shaft.addCurve(
                    to: CGPoint(x: tip.x + pass.shift.width, y: tip.y + pass.shift.height),
                    control1: CGPoint(x: size.width * 0.22 + pass.shift.width, y: size.height * 0.38),
                    control2: CGPoint(x: size.width * 0.78 + pass.shift.width, y: size.height * 0.52)
                )
                var head = Path()
                head.move(to: CGPoint(x: tip.x - 13 + pass.shift.width, y: tip.y - 13 + pass.shift.height))
                head.addLine(to: CGPoint(x: tip.x + pass.shift.width, y: tip.y + pass.shift.height))
                head.addLine(to: CGPoint(x: tip.x + 9 + pass.shift.width, y: tip.y - 15 + pass.shift.height))
                let style = StrokeStyle(lineWidth: pass.width, lineCap: .round, lineJoin: .round)
                let color = GraphicsContext.Shading.color(PilotColor.ink.opacity(pass.opacity))
                context.stroke(shaft, with: color, style: style)
                context.stroke(head, with: color, style: style)
            }
        }
        .accessibilityHidden(true)
    }
}
