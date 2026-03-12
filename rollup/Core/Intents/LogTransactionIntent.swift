import AppIntents
import SwiftData
import WidgetKit

struct LogTransactionIntent: AppIntent {
    static var title: LocalizedStringResource = "Log Transaction to Rollup"
    static var description = IntentDescription("Parses and saves a transaction message into Rollup, then refreshes the widget.")

    @Parameter(title: "Message")
    var message: String

    func perform() async throws -> some IntentResult {
        let now = Date()

        let container = try RollupPersistence.makeModelContainer(enableCloudKit: RollupConfig.enableCloudKit)
        let context = ModelContext(container)

        let parser = TransactionParser(templateRegistry: TemplateRegistry())

        guard let candidate = parser.makeCandidate(from: message, receivedAt: now) else {
            WidgetCenter.shared.reloadTimelines(ofKind: "rollup_widget")
            return .result()
        }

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
            }
        }

        AppGroupInboxStore(appGroupIdentifier: RollupConfig.appGroupIdentifier).setLastEventAt(now)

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
