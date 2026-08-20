import Foundation
import Observation

/// Single source of truth for the app. Persists to `UserDefaults` as JSON — one loan
/// and a payment log is far too little to justify a database.
@Observable
final class LoanStore {
    private enum Key {
        static let loan = "foundation.loan"
        static let payments = "foundation.payments"
        static let extra = "foundation.extraPayment"
    }

    private let defaults: UserDefaults

    var loan: Loan? {
        didSet { persist(loan, forKey: Key.loan) }
    }

    /// Every payment the user has logged, kept in date order.
    private(set) var payments: [Payment] = [] {
        didSet { persist(payments, forKey: Key.payments) }
    }

    /// The extra monthly payment the user has committed to.
    var extraPayment: Double {
        didSet { defaults.set(extraPayment, forKey: Key.extra) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.loan = Self.decode(Loan.self, from: defaults.data(forKey: Key.loan))
        self.payments = Self.decode([Payment].self, from: defaults.data(forKey: Key.payments)) ?? []
        self.extraPayment = defaults.double(forKey: Key.extra)
    }

    var summary: LoanSummary? {
        guard let loan, loan.isValid else { return nil }
        return LoanSummary(loan: loan, payments: payments, extraPayment: extraPayment)
    }

    // MARK: - Payments

    func add(_ payment: Payment) {
        payments.append(payment)
        payments.sort { $0.date < $1.date }
    }

    func update(_ payment: Payment) {
        guard let index = payments.firstIndex(where: { $0.id == payment.id }) else { return }
        payments[index] = payment
        payments.sort { $0.date < $1.date }
    }

    func delete(_ payment: Payment) {
        payments.removeAll { $0.id == payment.id }
    }

    func delete(atOffsets offsets: IndexSet) {
        payments.remove(atOffsets: offsets)
    }

    func reset() {
        extraPayment = 0
        payments = []
        loan = nil
    }

    // MARK: - Storage

    private func persist<T: Encodable>(_ value: T?, forKey key: String) {
        guard let value, let data = try? JSONEncoder().encode(value) else {
            defaults.removeObject(forKey: key)
            return
        }
        defaults.set(data, forKey: key)
    }

    private static func decode<T: Decodable>(_ type: T.Type, from data: Data?) -> T? {
        guard let data else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
