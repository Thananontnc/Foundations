import Foundation

/// A payment the user actually made. This is the app's real input — the house is
/// built from these, not from how much time has passed.
struct Payment: Identifiable, Codable, Equatable {
    var id: UUID
    var date: Date
    var amount: Double
    var note: String

    init(id: UUID = UUID(), date: Date = .now, amount: Double, note: String = "") {
        self.id = id
        self.date = date
        self.amount = amount
        self.note = note
    }
}

/// A payment after the engine has split it into interest and principal.
struct AppliedPayment: Identifiable, Equatable {
    let payment: Payment
    /// Whole months of interest this payment had to cover.
    let periods: Int
    let interest: Double
    let principal: Double
    let balanceAfter: Double

    var id: UUID { payment.id }
    var date: Date { payment.date }
    var amount: Double { payment.amount }

    /// True when the payment didn't even cover the interest, so the balance grew.
    var isNegativeAmortization: Bool { principal < 0 }
}
