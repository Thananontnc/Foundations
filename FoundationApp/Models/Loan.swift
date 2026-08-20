import Foundation

/// The user's mortgage. This is the only piece of state the app persists.
struct Loan: Codable, Equatable {
    /// Original amount borrowed.
    var principal: Double
    /// Nominal annual interest rate, as a percentage (6.5 means 6.5%).
    var annualRate: Double
    var termYears: Int
    /// Date of the first scheduled payment.
    var startDate: Date

    var termMonths: Int { termYears * 12 }

    /// Monthly periodic rate as a fraction.
    var monthlyRate: Double { annualRate / 100 / 12 }

    var isValid: Bool {
        principal > 0 && annualRate >= 0 && annualRate < 100 && termYears > 0 && termYears <= 50
    }

    static let sample = Loan(
        principal: 350_000,
        annualRate: 6.5,
        termYears: 30,
        startDate: Calendar.current.date(byAdding: .year, value: -4, to: .now) ?? .now
    )
}
