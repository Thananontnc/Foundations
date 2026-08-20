import Foundation

enum Fmt {
    /// Whole-dollar currency — cents are noise at mortgage scale.
    static func money(_ value: Double) -> String {
        value.formatted(.currency(code: Locale.current.currency?.identifier ?? "USD")
            .precision(.fractionLength(0)))
    }

    /// Currency with cents, for the monthly payment where the exact figure matters.
    static func moneyPrecise(_ value: Double) -> String {
        value.formatted(.currency(code: Locale.current.currency?.identifier ?? "USD")
            .precision(.fractionLength(2)))
    }

    static func percent(_ fraction: Double) -> String {
        fraction.formatted(.percent.precision(.fractionLength(fraction < 0.1 ? 1 : 0)))
    }

    static func monthYear(_ date: Date?) -> String {
        guard let date else { return "—" }
        return date.formatted(.dateTime.month(.abbreviated).year())
    }

    static func rate(_ percent: Double) -> String {
        percent.formatted(.number.precision(.fractionLength(0...3))) + "%"
    }
}
