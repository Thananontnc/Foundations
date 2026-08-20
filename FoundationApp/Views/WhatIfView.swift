import SwiftUI

/// "What if I paid more each month?" — projected forward from the balance the user has
/// actually reached, not from a hypothetical one. Recomputing on every slider tick is
/// cheap, so the house and the savings move together.
struct WhatIfView: View {
    @Bindable var store: LoanStore
    @Environment(\.dismiss) private var dismiss

    /// Local draft so cancelling leaves the committed value untouched.
    @State private var extra: Double = 0
    @State private var lastStage: BuildStage = .plot

    private var summary: LoanSummary? {
        guard let loan = store.loan, loan.isValid else { return nil }
        return LoanSummary(loan: loan, payments: store.payments, extraPayment: extra)
    }

    private var maxExtra: Double {
        guard let loan = store.loan else { return 2000 }
        let base = AmortizationEngine.monthlyPayment(for: loan)
        return max(200, (base * 1.5 / 50).rounded(.up) * 50)
    }

    var body: some View {
        NavigationStack {
            if let s = summary {
                ScrollView {
                    VStack(spacing: 20) {
                        HouseView(progress: s.displayedProgress)
                            .frame(height: 200)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .animation(.easeInOut(duration: 0.35), value: s.displayedProgress)

                        slider(s)
                        savings(s)
                    }
                    .padding()
                }
                .navigationTitle("Build it faster")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Apply") { store.extraPayment = extra; dismiss() }
                    }
                }
                .onChange(of: s.stage) { _, new in
                    guard new != lastStage else { return }
                    lastStage = new
                    #if os(iOS)
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                    #endif
                }
            }
        }
        .onAppear { extra = store.extraPayment }
    }

    private func slider(_ s: LoanSummary) -> some View {
        VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Extra each month").font(.subheadline).foregroundStyle(.secondary)
                Spacer()
                Text(Fmt.money(extra))
                    .font(.title2.weight(.semibold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
            Slider(value: $extra, in: 0...maxExtra, step: 25) {
                Text("Extra monthly payment")
            } minimumValueLabel: {
                Text("0").font(.caption2)
            } maximumValueLabel: {
                Text(Fmt.money(maxExtra)).font(.caption2)
            }

            HStack(spacing: 8) {
                ForEach([0.0, 100.0, 250.0, 500.0], id: \.self) { preset in
                    if preset <= maxExtra {
                        Button(preset == 0 ? "None" : "+\(Fmt.money(preset))") {
                            withAnimation(.easeInOut) { extra = preset }
                        }
                        .font(.caption.weight(.medium))
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                    }
                }
            }

            Text("New monthly payment \(Fmt.moneyPrecise(s.totalMonthlyPayment))")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding()
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 16))
    }

    private func savings(_ s: LoanSummary) -> some View {
        VStack(spacing: 12) {
            if s.isPaidOff {
                Text("This loan is already paid off.")
                    .font(.footnote).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity).padding()
            } else if let saved = s.timeSavedDescription {
                VStack(spacing: 4) {
                    Text("Finished \(saved) sooner")
                        .font(.title3.weight(.bold))
                        .multilineTextAlignment(.center)
                    Text("\(Fmt.monthYear(s.baselinePayoffDate)) → \(Fmt.monthYear(s.payoffDate))")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
            } else {
                Text("Move the slider to see how much sooner your house would be finished.")
                    .font(.footnote).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity).padding()
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatTile(label: "Interest saved",
                         value: Fmt.money(s.interestSaved),
                         caption: "from here on",
                         tint: s.interestSaved > 0 ? .green : .primary)
                StatTile(label: "Payments left",
                         value: s.projection.stalls ? "—" : "\(s.monthsRemaining ?? 0)",
                         caption: "was \(s.baselineProjection.monthsRemaining.map(String.init) ?? "—")")
                StatTile(label: "Built in a year",
                         value: Fmt.percent(s.displayedProgress),
                         caption: "from \(Fmt.percent(s.progress)) today")
                StatTile(label: "Lifetime interest",
                         value: Fmt.money(s.lifetimeInterest),
                         caption: "was \(Fmt.money(s.baselineLifetimeInterest))",
                         tint: .orange)
            }
        }
    }
}
