import Foundation
import SwiftData

@Model
final class Transaction {
    var id: UUID
    var amount: Double
    var note: String
    var date: Date
    var isIncome: Bool
    var createdAt: Date

    var envelope: Envelope?

    init(
        id: UUID = UUID(),
        amount: Double,
        note: String,
        date: Date,
        isIncome: Bool,
        envelope: Envelope?,
        createdAt: Date = .now
    ) {
        self.id = id
        self.amount = amount
        self.note = String(note.prefix(80))
        self.date = date
        self.isIncome = isIncome
        self.envelope = envelope
        self.createdAt = createdAt
    }
}
