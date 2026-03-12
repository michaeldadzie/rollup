import AppIntents
import SwiftData
import WidgetKit

struct IngestRollupMessageIntent: AppIntent {
    static var title: LocalizedStringResource = "Ingest Rollup Message"
    static var description = IntentDescription("Parses a transaction message and inserts it into Rollup, then refreshes the widget.")

    @Parameter(title: "Message")
    var message: String

    @Parameter(title: "Received At")
    var receivedAt: Date

    init() {}

    init(message: String, receivedAt: Date) {
        self.message = message
        self.receivedAt = receivedAt
    }

    func perform() async throws -> some IntentResult {
        let container = try RollupPersistence.makeModelContainer(enableCloudKit: RollupConfig.enableCloudKit)
        let context = ModelContext(container)

        let parser = TransactionParser(templateRegistry: TemplateRegistry())

        guard let candidate = parser.makeCandidate(from: message, receivedAt: receivedAt) else {
            WidgetCenter.shared.reloadTimelines(ofKind: "rollup_widget")
            return .result()
        }

        // Insert with your same dedupe logic
        if exists(dedupeKey: candidate.dedupeKey, context: context) == false {
            let tx = Transaction(
                dedupeKey: candidate.dedupeKey,
                createdAt: candidate.createdAt,
                occurredAt: candidate.occurredAt,
                direction: candidate.direction,
                amount: candidate.amount,
                currency: candidate.currency,
                fee: candidate.fee,
                tax: candidate.tax,
                merchantOrCounterparty: candidate.merchantOrCounterparty,
                provider: candidate.provider,
                reference: candidate.reference,
                transactionId: candidate.transactionId,
                rawMessage: candidate.rawMessage,
                normalizedHash: candidate.normalizedHash
            )

            context.insert(tx)

            do {
                try context.save()
            } catch {
                context.delete(tx)
                // if it already exists, treat as duplicate
            }
        }

        WidgetCenter.shared.reloadTimelines(ofKind: "rollup_widget")
        return .result()
    }

    private func exists(dedupeKey: String, context: ModelContext) -> Bool {
        let predicate = #Predicate<Transaction> { tx in
            tx.dedupeKey == dedupeKey
        }
        let descriptor = FetchDescriptor<Transaction>(predicate: predicate)
        let count = (try? context.fetchCount(descriptor)) ?? 0
        return count > 0
    }
}
