import Foundation

/// Applies real payments to a real balance.
///
/// The contract this engine keeps: paying exactly the scheduled amount, exactly once a
/// month, starting on the loan's start date, reproduces `AmortizationEngine`'s schedule
/// to the cent. Anything the user does differently — paying early, late, extra, or
/// skipping a month — falls out of the same arithmetic.
enum LedgerEngine {

    struct Result: Equatable {
        let applied: [AppliedPayment]
        let balance: Double
        let interestPaid: Double
        let principalPaid: Double
        let originalPrincipal: Double

        var progress: Double {
            guard originalPrincipal > 0 else { return 0 }
            return min(max(principalPaid / originalPrincipal, 0), 1)
        }

        var totalPaid: Double { interestPaid + principalPaid }
        var isPaidOff: Bool { balance <= 0.005 }
        var lastPaymentDate: Date? { applied.last?.date }
    }

    /// Splits every payment into interest-then-principal, in date order.
    ///
    /// Interest accrues per whole month elapsed since the previous payment, compounded,
    /// so a payment made three months late correctly carries three months of interest.
    static func apply(_ payments: [Payment], to loan: Loan) -> Result {
        let r = loan.monthlyRate
        var balance = loan.principal
        var interestPaid: Double = 0
        var principalPaid: Double = 0
        var applied: [AppliedPayment] = []

        guard loan.isValid else {
            return Result(applied: [], balance: loan.principal, interestPaid: 0,
                          principalPaid: 0, originalPrincipal: loan.principal)
        }

        let calendar = Calendar.current
        // Interest is charged in arrears, so a payment on the start date already owes
        // one month. Anchoring the cursor one month early makes that fall out naturally.
        var cursor = calendar.date(byAdding: .month, value: -1, to: loan.startDate) ?? loan.startDate

        for payment in payments.sorted(by: { $0.date < $1.date }) {
            let periods = max(calendar.dateComponents([.month], from: cursor, to: payment.date).month ?? 0, 0)

            let interest = balance > 0 ? balance * (pow(1 + r, Double(periods)) - 1) : 0
            // Never retire more principal than is outstanding — overpaying the final
            // instalment must not drive the balance negative.
            let principal = min(payment.amount - interest, balance)

            balance -= principal
            interestPaid += interest
            principalPaid += principal

            applied.append(AppliedPayment(payment: payment, periods: periods,
                                          interest: interest, principal: principal,
                                          balanceAfter: max(balance, 0)))

            // Advance by whole months only, so paying on the 3rd then the 28th of the
            // same month doesn't silently earn a free month of interest either way.
            cursor = calendar.date(byAdding: .month, value: periods, to: cursor) ?? payment.date
            if balance <= 0.005 { balance = 0 }
        }

        return Result(applied: applied, balance: max(balance, 0), interestPaid: interestPaid,
                      principalPaid: principalPaid, originalPrincipal: loan.principal)
    }

    // MARK: - Looking forward

    struct Projection: Equatable {
        /// Nil when the payment never clears the interest — the loan would never end.
        let monthsRemaining: Int?
        let payoffDate: Date?
        let remainingInterest: Double
        /// True when the payment is too small to cover monthly interest.
        let stalls: Bool
    }

    /// Projects the rest of the loan from wherever the balance actually stands now.
    static func project(balance: Double, loan: Loan, monthlyPayment: Double,
                        from date: Date, cap: Int = 1200) -> Projection {
        guard balance > 0.005 else {
            return Projection(monthsRemaining: 0, payoffDate: nil, remainingInterest: 0, stalls: false)
        }
        let r = loan.monthlyRate
        guard monthlyPayment > balance * r || r == 0 else {
            return Projection(monthsRemaining: nil, payoffDate: nil, remainingInterest: 0, stalls: true)
        }

        var remaining = balance
        var interest: Double = 0
        var months = 0
        while remaining > 0.005 && months < cap {
            let charge = remaining * r
            remaining = remaining + charge - min(monthlyPayment, remaining + charge)
            interest += charge
            months += 1
        }

        let calendar = Calendar.current
        let payoff = calendar.date(byAdding: .month, value: months, to: date)
        return Projection(monthsRemaining: months, payoffDate: payoff,
                          remainingInterest: interest, stalls: false)
    }
}
