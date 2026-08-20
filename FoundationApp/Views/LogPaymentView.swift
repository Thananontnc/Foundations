import SwiftUI

/// Enter a payment you actually made. Pre-filled with what's due so the common case
/// is two taps, but any amount is allowed — that's the whole point.
struct LogPaymentView: View {
    let summary: LoanSummary
    /// Non-nil when editing an existing entry.
    let existing: Payment?
    let onSave: (Payment) -> Void
    var onDelete: ((Payment) -> Void)?

    @Environment(\.dismiss) private var dismiss
    @State private var amount: Double
    @State private var date: Date
    @State private var note: String
    @FocusState private var amountFocused: Bool

    init(summary: LoanSummary,
         existing: Payment? = nil,
         onSave: @escaping (Payment) -> Void,
         onDelete: ((Payment) -> Void)? = nil) {
        self.summary = summary
        self.existing = existing
        self.onSave = onSave
        self.onDelete = onDelete
        _amount = State(initialValue: existing?.amount ?? summary.suggestedPayment)
        _date = State(initialValue: existing?.date ?? .now)
        _note = State(initialValue: existing?.note ?? "")
    }

    /// What this payment would do to the balance, recomputed live as the user types.
    private var preview: AppliedPayment? {
        let draft = Payment(id: existing?.id ?? UUID(), date: date, amount: amount, note: note)
        var others = summary.payments.filter { $0.id != draft.id }
        others.append(draft)
        return LedgerEngine.apply(others, to: summary.loan).applied.first { $0.id == draft.id }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Amount paid") {
                    HStack {
                        TextField("Amount", value: $amount, format: .number.precision(.fractionLength(0...2)))
                            .keyboardType(.decimalPad)
                            .font(.system(size: 34, weight: .semibold, design: .rounded))
                            .focused($amountFocused)
                            .accessibilityIdentifier("paymentAmountField")
                        Spacer()
                    }
                    quickAmounts
                }

                Section {
                    DatePicker("Date paid", selection: $date, displayedComponents: .date)
                    TextField("Note (optional)", text: $note)
                }

                if let preview {
                    Section("Where this goes") {
                        splitRow("Interest", Fmt.moneyPrecise(preview.interest), .orange)
                        splitRow("Principal", Fmt.moneyPrecise(preview.principal), .green)
                        LabeledContent("Balance after") {
                            Text(Fmt.money(preview.balanceAfter)).monospacedDigit()
                        }
                        if preview.isNegativeAmortization {
                            Label("This is less than the interest owed — the balance would grow.",
                                  systemImage: "exclamationmark.triangle.fill")
                                .font(.footnote)
                                .foregroundStyle(.orange)
                        }
                        if preview.periods > 1 {
                            Text("Covers \(preview.periods) months of interest.")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                }

                if let existing, let onDelete {
                    Section {
                        Button("Delete payment", role: .destructive) {
                            onDelete(existing)
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(existing == nil ? "Log a payment" : "Edit payment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(Payment(id: existing?.id ?? UUID(), date: date, amount: amount, note: note))
                        dismiss()
                    }
                    .disabled(amount <= 0)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { amountFocused = false }
                }
            }
        }
    }

    private var quickAmounts: some View {
        let due = summary.totalMonthlyPayment
        let options: [(String, Double)] = [
            ("Scheduled", summary.monthlyPayment),
            ("Due", due),
            ("Double", due * 2),
            ("Pay off", summary.payoffAmount)
        ]
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options, id: \.0) { label, value in
                    if value > 0 {
                        Button {
                            withAnimation { amount = (value * 100).rounded() / 100 }
                        } label: {
                            VStack(spacing: 1) {
                                Text(label).font(.caption2.weight(.semibold))
                                Text(Fmt.money(value)).font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                    }
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func splitRow(_ label: String, _ value: String, _ tint: Color) -> some View {
        LabeledContent {
            Text(value).monospacedDigit()
        } label: {
            Label {
                Text(label)
            } icon: {
                Circle().fill(tint).frame(width: 8, height: 8)
            }
        }
    }
}
