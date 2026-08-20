import SwiftUI

/// The payment history, with each entry split into what went to interest and what
/// actually built the house.
struct PaymentsView: View {
    @Bindable var store: LoanStore
    let summary: LoanSummary

    @Environment(\.dismiss) private var dismiss
    @State private var editing: Payment?

    var body: some View {
        NavigationStack {
            Group {
                if summary.ledger.applied.isEmpty {
                    ContentUnavailableView("No payments yet",
                                           systemImage: "banknote",
                                           description: Text("Log your first payment to start building."))
                } else {
                    list
                }
            }
            .navigationTitle("Payments")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: $editing) { payment in
                LogPaymentView(summary: summary,
                               existing: payment,
                               onSave: { store.update($0) },
                               onDelete: { store.delete($0) })
            }
        }
    }

    private var list: some View {
        List {
            Section {
                LabeledContent("Paid so far") {
                    Text(Fmt.money(summary.totalPaid)).monospacedDigit()
                }
                LabeledContent("Went to interest") {
                    Text(Fmt.money(summary.interestPaid)).monospacedDigit().foregroundStyle(.orange)
                }
                LabeledContent("Built your house") {
                    Text(Fmt.money(summary.principalPaid)).monospacedDigit().foregroundStyle(.green)
                }
            }

            Section("\(summary.ledger.applied.count) payments") {
                ForEach(summary.ledger.applied.reversed()) { applied in
                    Button { editing = applied.payment } label: { row(applied) }
                        .buttonStyle(.plain)
                }
                .onDelete { offsets in
                    // The list is reversed for display; map back to stored order.
                    let count = summary.ledger.applied.count
                    let mapped = IndexSet(offsets.map { count - 1 - $0 })
                    store.delete(atOffsets: mapped)
                }
            }
        }
    }

    private func row(_ applied: AppliedPayment) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(applied.date.formatted(.dateTime.day().month(.abbreviated).year()))
                        .font(.subheadline.weight(.medium))
                    if !applied.payment.note.isEmpty {
                        Text(applied.payment.note).font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Text(Fmt.money(applied.amount))
                    .font(.headline).monospacedDigit()
            }

            SplitBar(interest: applied.interest, principal: max(applied.principal, 0))

            HStack(spacing: 10) {
                Text("Interest \(Fmt.money(applied.interest))")
                    .foregroundStyle(.orange)
                Text("Principal \(Fmt.money(applied.principal))")
                    .foregroundStyle(applied.isNegativeAmortization ? .red : .green)
                Spacer()
                Text(Fmt.money(applied.balanceAfter))
                    .foregroundStyle(.secondary)
            }
            .font(.caption2)
            .monospacedDigit()
        }
        .padding(.vertical, 4)
    }
}

/// Shows at a glance how much of a payment actually reduced the debt.
struct SplitBar: View {
    let interest: Double
    let principal: Double

    var body: some View {
        GeometryReader { proxy in
            let total = max(interest + principal, 0.0001)
            HStack(spacing: 1) {
                Rectangle().fill(.orange)
                    .frame(width: proxy.size.width * interest / total)
                Rectangle().fill(.green)
            }
            .clipShape(Capsule())
        }
        .frame(height: 6)
    }
}
