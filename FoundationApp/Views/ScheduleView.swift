import SwiftUI

/// The contractual amortization table — what the loan expects, month by month.
/// Kept out of the main flow: it's the plan, while the payment history is the truth.
struct ScheduleView: View {
    let summary: LoanSummary
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(summary.schedule.entries) { entry in
                        row(entry)
                    }
                } header: {
                    HStack {
                        Text("Payment").frame(maxWidth: .infinity, alignment: .leading)
                        Text("Interest").frame(width: 70, alignment: .trailing)
                        Text("Balance").frame(width: 84, alignment: .trailing)
                    }
                    .font(.caption2)
                }
            }
            .listStyle(.plain)
            .navigationTitle("Planned schedule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func row(_ entry: AmortizationEngine.MonthEntry) -> some View {
        let paid = entry.id <= summary.monthsElapsed
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(Fmt.monthYear(entry.date)).font(.subheadline)
                Text("#\(entry.id) · principal \(Fmt.money(entry.principal))")
                    .font(.caption2).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(Fmt.money(entry.interest))
                .font(.caption).monospacedDigit()
                .frame(width: 70, alignment: .trailing)
            Text(Fmt.money(entry.balance))
                .font(.caption).monospacedDigit()
                .frame(width: 84, alignment: .trailing)
        }
        .foregroundStyle(paid ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary))
        .listRowBackground(paid ? Color.accentColor.opacity(0.06) : Color.clear)
    }
}
