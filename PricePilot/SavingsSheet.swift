import SwiftUI

struct SavingsSheet: View {
    let visit: Visit
    @ObservedObject var ledger: SavingsLedger
    @State private var budget = ""
    @State private var paid = ""
    @FocusState private var focusedField: Field?

    private enum Field { case budget, paid }

    private func amount(_ text: String) -> Int? {
        guard let value = Int(text.filter(\.isNumber)), (1...100_000_000).contains(value) else { return nil }
        return value
    }

    private var saved: Int? {
        guard let budget = amount(budget), let paid = amount(paid) else { return nil }
        return budget - paid
    }

    private var positiveSaving: Int? {
        saved.flatMap { $0 > 0 ? $0 : nil }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: PilotSpacing.extraLarge) {
                header
                receipt
                actions
            }
            .padding(.horizontal, PilotSpacing.screen)
            .padding(.top, PilotSpacing.extraLarge)
            .padding(.bottom, PilotSpacing.large)
        }
        .scrollDismissesKeyboard(.interactively)
        .background { SkyWash() }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(PilotRadius.large)
        .onAppear {
            if let price = visit.price { paid = String(NSDecimalNumber(decimal: price).intValue) }
            focusedField = .budget
        }
        .onDisappear { ledger.finish(visit, later: true) }
    }

    private var header: some View {
        VStack(spacing: PilotSpacing.small) {
            Text("Did you buy it?").font(PilotFont.title).foregroundStyle(PilotColor.ink)
            Text(visit.title)
                .font(PilotFont.callout).foregroundStyle(PilotColor.muted)
                .lineLimit(2).multilineTextAlignment(.center)
            Text(visit.store)
                .font(PilotFont.label).foregroundStyle(PilotColor.ink)
                .padding(.horizontal, PilotSpacing.medium).padding(.vertical, PilotSpacing.extraSmall)
                .bubble(Capsule())
        }
    }

    private var receipt: some View {
        VStack(spacing: 0) {
            amountRow("Your budget", text: $budget, field: .budget)
            Divider()
            amountRow("You paid", text: $paid, field: .paid)
            Line()
                .stroke(PilotColor.muted.opacity(0.4), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                .frame(height: 1)
                .padding(.vertical, PilotSpacing.medium)
            HStack(alignment: .firstTextBaseline) {
                resultLabel.font(PilotFont.callout).foregroundStyle(PilotColor.muted)
                Spacer()
                Text(resultValue)
                    .font(PilotFont.priceLarge)
                    .foregroundStyle(positiveSaving == nil ? PilotColor.ink : PilotColor.savings)
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                    .contentTransition(.numericText(value: Double(saved ?? 0)))
            }
            .smoothAnimation(PilotMotion.quick, value: saved)
            Text("Saved = your budget − the price you paid")
                .font(PilotFont.caption).foregroundStyle(PilotColor.muted)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, PilotSpacing.small)
        }
        .padding(PilotSpacing.large)
        .cardStyle(radius: PilotRadius.large)
    }

    private var resultLabel: Text {
        guard let saved else { return Text("You saved") }
        if saved > 0 { return Text("You saved") }
        if saved == 0 { return Text("On budget") }
        return Text("Over budget")
    }

    private var resultValue: String {
        guard let saved else { return "Rs. —" }
        return Decimal(abs(saved)).lkr
    }

    private func amountRow(_ label: LocalizedStringKey, text: Binding<String>, field: Field) -> some View {
        HStack(spacing: PilotSpacing.small) {
            Text(label).font(PilotFont.callout).foregroundStyle(PilotColor.muted)
            Spacer()
            Text("Rs.").font(PilotFont.price).foregroundStyle(PilotColor.muted)
            TextField("0", text: text)
                .font(PilotFont.price).foregroundStyle(PilotColor.ink)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .focused($focusedField, equals: field)
                .frame(maxWidth: 150)
        }
        .frame(height: PilotSize.field)
        .contentShape(Rectangle())
        .onTapGesture { focusedField = field }
    }

    private var actions: some View {
        VStack(spacing: PilotSpacing.large) {
            Button {
                if let positiveSaving {
                    ledger.finish(visit, amount: positiveSaving)
                } else if saved != nil {
                    ledger.finish(visit)
                }
            } label: {
                if let positiveSaving {
                    Text("Add \(Decimal(positiveSaving).lkr) to my savings")
                } else if saved != nil {
                    Text("Done")
                } else {
                    Text("Enter your budget")
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .opacity(saved == nil ? 0.4 : 1)
            .disabled(saved == nil)
            .smoothAnimation(PilotMotion.quick, value: saved == nil)
            .sensoryFeedback(.success, trigger: positiveSaving != nil) { _, isSaving in isSaving }
            HStack(spacing: PilotSpacing.extraLarge) {
                Button("I didn’t buy it") { ledger.finish(visit) }
                Button("Remind me later") { ledger.finish(visit, later: true) }
            }
            .font(PilotFont.callout).foregroundStyle(PilotColor.muted)
        }
    }
}

private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }
}
