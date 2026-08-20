import SwiftUI

/// First-run loan entry, reused as the edit screen. The app can't render anything
/// meaningful without a loan, so this is a required gate on first launch.
struct SetupView: View {
    let existing: Loan?
    let onSave: (Loan) -> Void
    var onCancel: (() -> Void)?

    @State private var principal: Double
    @State private var annualRate: Double
    @State private var termYears: Int
    @State private var startDate: Date

    init(existing: Loan?, onSave: @escaping (Loan) -> Void, onCancel: (() -> Void)? = nil) {
        self.existing = existing
        self.onSave = onSave
        self.onCancel = onCancel
        _principal = State(initialValue: existing?.principal ?? 300_000)
        _annualRate = State(initialValue: existing?.annualRate ?? 6.5)
        _termYears = State(initialValue: existing?.termYears ?? 30)
        _startDate = State(initialValue: existing?.startDate ?? .now)
    }

    private var draft: Loan {
        Loan(principal: principal, annualRate: annualRate, termYears: termYears, startDate: startDate)
    }

    private var payment: Double { AmortizationEngine.monthlyPayment(for: draft) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Loan amount") {
                        TextField("Amount", value: $principal, format: .number.precision(.fractionLength(0)))
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .accessibilityIdentifier("loanAmountField")
                    }
                    LabeledContent("Interest rate") {
                        HStack(spacing: 2) {
                            TextField("Rate", value: $annualRate, format: .number.precision(.fractionLength(0...3)))
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .accessibilityIdentifier("rateField")
                            Text("%").foregroundStyle(.secondary)
                        }
                    }
                    Picker("Term", selection: $termYears) {
                        ForEach([10, 15, 20, 25, 30, 40], id: \.self) { years in
                            Text("\(years) years").tag(years)
                        }
                    }
                    DatePicker("First payment", selection: $startDate, displayedComponents: .date)
                } header: {
                    Text("Your loan")
                } footer: {
                    Text("Everything stays on this device. Foundation never goes online.")
                }

                Section("Monthly payment") {
                    if draft.isValid {
                        HStack {
                            Text(Fmt.moneyPrecise(payment))
                                .font(.title2.weight(.semibold))
                                .monospacedDigit()
                            Spacer()
                            Text("principal + interest")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Text("Enter an amount, a rate and a term to see your payment.")
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    HouseView(progress: 0.0)
                        .frame(height: 160)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .listRowInsets(EdgeInsets())
                } footer: {
                    Text("This is your plot. Every payment builds on it.")
                }
            }
            .navigationTitle(existing == nil ? "Set up" : "Edit loan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if let onCancel {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel", action: onCancel)
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { onSave(draft) }
                        .disabled(!draft.isValid)
                }
            }
        }
    }
}

#Preview {
    SetupView(existing: nil, onSave: { _ in })
}
