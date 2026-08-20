import Foundation

/// Everything the UI needs, derived from three views of the same loan:
/// what the user has actually paid, what the contract expected by now, and what
/// happens from here if they keep going (optionally with extra).
struct LoanSummary {
    let loan: Loan
    let payments: [Payment]
    let extraPayment: Double
    let asOf: Date

    /// Real money in: the source of truth for the house.
    let ledger: LedgerEngine.Result
    /// The contract, for comparison only.
    let schedule: AmortizationEngine.Schedule
    let monthsElapsed: Int

    init(loan: Loan, payments: [Payment] = [], extraPayment: Double = 0, asOf date: Date = .now) {
        self.loan = loan
        self.payments = payments.sorted { $0.date < $1.date }
        self.extraPayment = max(extraPayment, 0)
        self.asOf = date
        self.ledger = LedgerEngine.apply(payments, to: loan)
        self.schedule = AmortizationEngine.schedule(for: loan)
        self.monthsElapsed = AmortizationEngine.monthsElapsed(for: loan, asOf: date)
    }

    var hasExtra: Bool { extraPayment > 0 }
    var hasPayments: Bool { !payments.isEmpty }

    // MARK: - Where the house actually stands

    var balance: Double { ledger.balance }
    var principalPaid: Double { ledger.principalPaid }
    var interestPaid: Double { ledger.interestPaid }
    var totalPaid: Double { ledger.totalPaid }
    var progress: Double { ledger.progress }
    var isPaidOff: Bool { ledger.isPaidOff }

    /// What the house renders at. Exploring an extra payment previews the balance that
    /// extra would reach after a year, so the slider visibly moves the build along.
    var displayedProgress: Double {
        guard hasExtra, loan.principal > 0, !isPaidOff else { return progress }
        let preview = previewBalance(afterMonths: 12, withExtra: extraPayment)
        return min(max((loan.principal - preview) / loan.principal, 0), 1)
    }

    var stage: BuildStage { BuildStage.stage(for: displayedProgress) }

    // MARK: - Against the contract

    var monthlyPayment: Double { schedule.monthlyPayment }
    var totalMonthlyPayment: Double { monthlyPayment + extraPayment }

    /// Where the contract says the balance should be by now.
    var scheduledBalance: Double { schedule.balance(afterMonths: monthsElapsed) }
    var scheduledProgress: Double { schedule.progress(afterMonths: monthsElapsed) }

    /// Positive means the balance is lower than the contract requires.
    var aheadByAmount: Double { scheduledBalance - balance }

    /// Positive means ahead of schedule, negative means behind, in months.
    var aheadByMonths: Int {
        guard hasPayments, let reached = schedule.month(reachingBalance: balance) else { return 0 }
        return reached - monthsElapsed
    }

    /// Payments the contract expected by now, minus those actually logged.
    var missedPayments: Int { max(monthsElapsed - payments.count, 0) }

    // MARK: - Looking forward

    var projection: LedgerEngine.Projection {
        LedgerEngine.project(balance: balance, loan: loan,
                             monthlyPayment: totalMonthlyPayment, from: asOf)
    }

    var baselineProjection: LedgerEngine.Projection {
        LedgerEngine.project(balance: balance, loan: loan,
                             monthlyPayment: monthlyPayment, from: asOf)
    }

    var payoffDate: Date? { projection.payoffDate }
    var baselinePayoffDate: Date? { baselineProjection.payoffDate }
    var monthsRemaining: Int? { projection.monthsRemaining }

    /// Interest already paid plus interest still to come.
    var lifetimeInterest: Double { interestPaid + projection.remainingInterest }
    var baselineLifetimeInterest: Double { interestPaid + baselineProjection.remainingInterest }

    // MARK: - What-if savings

    var monthsSaved: Int {
        guard let base = baselineProjection.monthsRemaining,
              let fast = projection.monthsRemaining else { return 0 }
        return max(base - fast, 0)
    }

    var interestSaved: Double {
        max(baselineProjection.remainingInterest - projection.remainingInterest, 0)
    }

    var timeSavedDescription: String? {
        Self.duration(months: monthsSaved)
    }

    /// "4 years, 7 months" — nil for zero.
    static func duration(months: Int) -> String? {
        guard months > 0 else { return nil }
        let y = months / 12
        let m = months % 12
        switch (y, m) {
        case (0, let m): return "\(m) month\(m == 1 ? "" : "s")"
        case (let y, 0): return "\(y) year\(y == 1 ? "" : "s")"
        case (let y, let m): return "\(y) year\(y == 1 ? "" : "s"), \(m) month\(m == 1 ? "" : "s")"
        }
    }

    // MARK: - Suggested next payment

    /// What the user most likely wants to type: the scheduled payment, plus any extra
    /// they've committed to, capped at the payoff amount.
    var suggestedPayment: Double {
        guard !isPaidOff else { return 0 }
        let due = totalMonthlyPayment
        let payoff = balance * (1 + loan.monthlyRate)
        return min(due, payoff)
    }

    /// The amount that would clear the loan outright today.
    var payoffAmount: Double { balance * (1 + loan.monthlyRate) }

    private func previewBalance(afterMonths months: Int, withExtra extra: Double) -> Double {
        let r = loan.monthlyRate
        var b = balance
        for _ in 0..<months {
            guard b > 0 else { break }
            let charge = b * r
            b = max(b + charge - (monthlyPayment + extra), 0)
        }
        return b
    }
}
