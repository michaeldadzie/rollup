import Foundation
import SwiftData

@Model
final class Transaction {
    @Attribute(.unique) var id: UUID
    @Attribute(.unique) var dedupeKey: String

    var createdAt: Date
    var occurredAt: Date

    var direction: Direction
    var amount: Decimal
    var currency: String

    var fee: Decimal
    var tax: Decimal

    var merchantOrCounterparty: String
    var provider: Provider

    var reference: String?
    var transactionId: String?

    var rawMessage: String
    var normalizedHash: String

    init(
        id: UUID = UUID(),
        dedupeKey: String,
        createdAt: Date,
        occurredAt: Date,
        direction: Direction,
        amount: Decimal,
        currency: String,
        fee: Decimal,
        tax: Decimal,
        merchantOrCounterparty: String,
        provider: Provider,
        reference: String?,
        transactionId: String?,
        rawMessage: String,
        normalizedHash: String
    ) {
        self.id = id
        self.dedupeKey = dedupeKey
        self.createdAt = createdAt
        self.occurredAt = occurredAt
        self.direction = direction
        self.amount = amount
        self.currency = currency
        self.fee = fee
        self.tax = tax
        self.merchantOrCounterparty = merchantOrCounterparty
        self.provider = provider
        self.reference = reference
        self.transactionId = transactionId
        self.rawMessage = rawMessage
        self.normalizedHash = normalizedHash
    }
}

extension Transaction {
    var outflowTotal: Decimal {
        guard direction == .debit else { return amount }
        return amount + fee + tax
    }
}
