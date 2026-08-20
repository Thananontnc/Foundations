import Foundation

/// Pure amortization math. No UI, no state — everything here is a function of its inputs
/// so it can be unit tested and trusted by the visual layer.
enum AmortizationEngine {

    struct MonthEntry: Identifiable, Equatable {
        /// 1-based month number.
        let id: Int
        let date: Date
        let payment: Double
        let interest: Double
        let principal: Double
        /// Remaining balance *after* this payment.
        let balance: Double
    }

    struct Schedule: Equatable {
        let entries: [MonthEntry]
        /// The contractual monthly payment, excluding any extra.
        let monthlyPayment: Double
        let totalInterest: Double
        let originalPrincipal: Double

        var months: Int { entries.count }
        var payoffDate: Date? { entries.last?.date }
        var totalPaid: Double { totalInterest + originalPrincipal }

        /// Balance remaining after `monthsElapsed` payments have been made.
        func balance(afterMonths monthsElapsed: Int) -> Double {
            if monthsElapsed <= 0 { return originalPrincipal }
            if monthsElapsed >= entries.count { return 0 }
            return entries[monthsElapsed - 1].balance
        }

        /// Fraction of the original principal that has been repaid, 0...1.
        ///
        /// Deliberately measured in principal, not in payments made: early payments are
        /// mostly interest, so a payment-count-based bar would overstate real progress.
        func progress(afterMonths monthsElapsed: Int) -> Double {
            guard originalPrincipal > 0 else { return 0 }
            let repaid = originalPrincipal - balance(afterMonths: monthsElapsed)
            return min(max(repaid / originalPrincipal, 0), 1)
        }

        /// First scheduled month at which the contractual balance falls to `target` or
        /// below. Used to answer "how far ahead of schedule am I?" in months.
        func month(reachingBalance target: Double) -> Int? {
            if target >= originalPrincipal { return 0 }
            return entries.first { $0.balance <= target }?.id
        }

        /// Interest paid across the first `monthsElapsed` payments.
        func interestPaid(afterMonths monthsElapsed: Int) -> Double {
            guard monthsElapsed > 0 else { return 0 }
            return entries.prefix(monthsElapsed).reduce(0) { $0 + $1.interest }
        }
    }

    /// Standard amortizing payment:
    /// `M = P·r(1+r)^n / ((1+r)^n − 1)`, falling back to `P/n` for a 0% loan.
    static func monthlyPayment(principal: Double, annualRate: Double, termYears: Int) -> Double {
        let n = Double(termYears * 12)
        guard principal > 0, n > 0 else { return 0 }
        let r = annualRate / 100 / 12
        guard r > 0 else { return principal / n }
        let growth = pow(1 + r, n)
        return principal * r * growth / (growth - 1)
    }

    static func monthlyPayment(for loan: Loan) -> Double {
        monthlyPayment(principal: loan.principal, annualRate: loan.annualRate, termYears: loan.termYears)
    }

    /// Builds the full month-by-month schedule, optionally with a fixed extra amount
    /// applied to principal every month.
    static func schedule(for loan: Loan, extraPayment: Double = 0) -> Schedule {
        let base = monthlyPayment(for: loan)
        let extra = max(extraPayment, 0)
        var balance = loan.principal
        let r = loan.monthlyRate
        var entries: [MonthEntry] = []
        var totalInterest: Double = 0

        guard loan.isValid, base > 0 else {
            return Schedule(entries: [], monthlyPayment: base, totalInterest: 0,
                            originalPrincipal: loan.principal)
        }

        // A payment that never covers the monthly interest would loop forever.
        // The term itself is the hard ceiling; extra payments only shorten it.
        let maxMonths = loan.termMonths
        let calendar = Calendar.current

        for month in 1...maxMonths {
            let interest = balance * r
            // Never pay more principal than is actually outstanding — the final
            // payment is almost always smaller than the rest.
            let principalPortion = min(base + extra - interest, balance)
            guard principalPortion > 0 else { break }

            let payment = principalPortion + interest
            balance -= principalPortion
            totalInterest += interest

            let date = calendar.date(byAdding: .month, value: month - 1, to: loan.startDate) ?? loan.startDate
            entries.append(MonthEntry(id: month, date: date, payment: payment,
                                      interest: interest, principal: principalPortion,
                                      balance: max(balance, 0)))

            if balance <= 0.005 { break }
        }

        return Schedule(entries: entries, monthlyPayment: base,
                        totalInterest: totalInterest, originalPrincipal: loan.principal)
    }

    /// Number of scheduled payments that have come due on or before `date`.
    static func monthsElapsed(for loan: Loan, asOf date: Date = .now) -> Int {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: loan.startDate)
        let now = calendar.startOfDay(for: date)
        guard now >= start else { return 0 }
        let months = calendar.dateComponents([.month], from: start, to: now).month ?? 0
        // The payment on the start date itself counts as made.
        return min(months + 1, loan.termMonths)
    }
}
