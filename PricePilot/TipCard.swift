import SwiftUI

struct TipCard: View {
    let onUnderstand: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: PilotSpacing.small) {
                Image(systemName: "lightbulb.fill")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(PilotColor.ink)
                    .frame(width: 36, height: 36)
                    .background(PilotColor.sunny, in: Circle())
                    .overlay(Circle().strokeBorder(PilotColor.ink, lineWidth: 1.5))
                Text("TIP")
                    .font(PilotFont.title).fontWeight(.heavy).tracking(2)
                    .foregroundStyle(PilotColor.ink)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Text("Want the exact product and the real lowest price? We recommend typing its exact name.")
                .font(PilotFont.body).foregroundStyle(PilotColor.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, PilotSpacing.small)
            TipPaper(text: "smartphone", recommended: false, tilt: -2)
                .padding(.top, PilotSpacing.extraLarge)
                .appearAnimation(index: 0)
            SketchArrow()
                .frame(width: 90, height: 68)
                .appearAnimation(index: 1)
            TipPaper(text: "Samsung A30 smartphone", recommended: true, tilt: 1.5)
                .appearAnimation(index: 2)
            Button("Understand", action: onUnderstand)
                .buttonStyle(PrimaryButtonStyle())
                .padding(.top, PilotSpacing.extraLarge)
            Button("Close", action: onClose)
                .font(PilotFont.callout).foregroundStyle(PilotColor.muted)
                .frame(minHeight: PilotSize.control)
                .padding(.top, PilotSpacing.extraSmall)
        }
        .padding(.horizontal, PilotSpacing.extraLarge)
        .padding(.top, PilotSpacing.extraLarge)
        .padding(.bottom, PilotSpacing.small)
        .frame(maxWidth: 420)
        .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 24, y: 10)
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
