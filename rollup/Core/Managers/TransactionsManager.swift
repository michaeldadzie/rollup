import Combine
import Foundation
import SwiftData
import WidgetKit

@MainActor
final class TransactionsManager: ObservableObject {
    @Published private(set) var totalCount: Int = 0
    @Published private(set) var lastEventAt: Date?
    
    @Published private(set) var dailyTotal: Decimal = 0
    @Published private(set) var weeklyTotal: Decimal = 0
    @Published private(set) var monthlyTotal: Decimal = 0
    
    private let modelContext: ModelContext
    private let settingsManager: SettingsManager
    private let inboxStore: AppGroupInboxStore
    private let parser: TransactionParser
    
    init(modelContext: ModelContext, settingsManager: SettingsManager) {
        self.modelContext = modelContext
        self.settingsManager = settingsManager
        self.inboxStore = AppGroupInboxStore(appGroupIdentifier: RollupConfig.appGroupIdentifier)
        self.parser = TransactionParser(templateRegistry: TemplateRegistry())
        self.lastEventAt = inboxStore.lastEventAt
        refreshCount()
        refreshTotals()
    }
    
    var lastEventAtText: String {
        guard let lastEventAt else { return "Never" }
        return RelativeTimeFormatting.relative(lastEventAt)
    }
    
    func importFromAppGroupInbox() async {
        let items = inboxStore.readAll()
        
        if items.isEmpty == false {
            var toDelete: [URL] = []
            toDelete.reserveCapacity(items.count)
            
            for entry in items {
                let raw = entry.item.rawMessage
                let receivedAt = entry.item.receivedAt
                
                guard let candidate = parser.makeCandidate(from: raw, receivedAt: receivedAt) else { continue }
                
                let result = insert(candidate: candidate)
                if result != .failed {
                    toDelete.append(entry.url)
                }
            }
            
            if toDelete.isEmpty == false {
                toDelete.forEach { inboxStore.delete($0) }
                settingsManager.setLastImportAt(Date())
            }
        }
        
        lastEventAt = inboxStore.lastEventAt
        refreshCount()
        refreshTotals()
    }
    
    func refreshTotals() {
        dailyTotal = total(for: .day)
        weeklyTotal = total(for: .week)
        monthlyTotal = total(for: .month)
        objectWillChange.send()
    }
    
    func formattedTotal(for period: Period) -> String {
        let currency = settingsManager.preferredCurrency
        let value: Decimal
        switch period {
        case .day:
            value = dailyTotal
        case .week:
            value = weeklyTotal
        case .month:
            value = monthlyTotal
        }
        return CurrencyFormatting.format(amount: value, currency: currency)
    }
    
    func periodRangeText(for period: Period) -> String {
        let range = dateRange(for: period, anchor: Date())
        return DateFormatting.rangeMonthDay(range.start, range.end)
    }
    
    func transactions(for period: Period) -> [Transaction] {
        let range = dateRange(for: period, anchor: Date())
        return fetchTransactions(from: range.start, to: range.end)
    }
    
    func transactions(on date: Date) -> [Transaction] {
        let range = DateMath.dayRange(containing: date)
        return fetchTransactions(from: range.start, to: range.end)
    }
    
    func formattedTotalCompact(for period: Period) -> String {
        let currency = settingsManager.preferredCurrency
        let value: Decimal
        switch period {
        case .day: value = dailyTotal
        case .week: value = weeklyTotal
        case .month: value = monthlyTotal
        }
        return CurrencyFormatting.formatCompact(amount: value, currency: currency)
    }
    
    func transactions(inWeekContaining date: Date) -> [Transaction] {
        let range = dateRange(for: .week, anchor: date)
        return fetchTransactions(from: range.start, to: range.end)
    }
    
    func transactions(inMonthContaining date: Date) -> [Transaction] {
        let range = dateRange(for: .month, anchor: date)
        return fetchTransactions(from: range.start, to: range.end)
    }
    
    func formattedTotal(on date: Date) -> String {
        let range = DateMath.dayRange(containing: date)
        let value = sumDebits(from: range.start, to: range.end)
        return CurrencyFormatting.format(amount: value, currency: settingsManager.preferredCurrency)
    }
    
    func formattedTotal(inWeekContaining date: Date) -> String {
        let range = dateRange(for: .week, anchor: date)
        let value = sumDebits(from: range.start, to: range.end)
        return CurrencyFormatting.format(amount: value, currency: settingsManager.preferredCurrency)
    }
    
    func formattedTotal(inMonthContaining date: Date) -> String {
        let range = dateRange(for: .month, anchor: date)
        let value = sumDebits(from: range.start, to: range.end)
        return CurrencyFormatting.format(amount: value, currency: settingsManager.preferredCurrency)
    }
    
    func clearAllData() async {
        let txFetch = FetchDescriptor<Transaction>()
        if let all = try? modelContext.fetch(txFetch) {
            for t in all {
                modelContext.delete(t)
            }
        }
        do {
            try modelContext.save()
        } catch {
            print("TransactionsManager clear save error:", error.localizedDescription)
        }
        
        inboxStore.clearInbox()
        
        totalCount = 0
        dailyTotal = 0
        weeklyTotal = 0
        monthlyTotal = 0
        lastEventAt = inboxStore.lastEventAt
        objectWillChange.send()
    }
    
    private func refreshCount() {
        let descriptor = FetchDescriptor<Transaction>()
        totalCount = (try? modelContext.fetchCount(descriptor)) ?? 0
    }
    
    private enum InsertResult {
        case inserted
        case duplicate
        case failed
    }
    
    private func insert(candidate: TransactionCandidate) -> InsertResult {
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
        
        modelContext.insert(tx)
        
        do {
            try modelContext.save()
            return .inserted
        } catch {
            modelContext.delete(tx)
            if exists(dedupeKey: candidate.dedupeKey) {
                return .duplicate
            }
            return .failed
        }
    }
    
    func deleteTransaction(_ transaction: Transaction) {
        modelContext.delete(transaction)

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
        }

        refreshCount()
        refreshTotals()
        WidgetCenter.shared.reloadTimelines(ofKind: "rollup_widget")
    }
    
    private func exists(dedupeKey: String) -> Bool {
        let predicate = #Predicate<Transaction> { tx in
            tx.dedupeKey == dedupeKey
        }
        let descriptor = FetchDescriptor<Transaction>(predicate: predicate)
        let count = (try? modelContext.fetchCount(descriptor)) ?? 0
        return count > 0
    }
    
    private func total(for period: Period) -> Decimal {
        let range = dateRange(for: period, anchor: Date())
        return sumDebits(from: range.start, to: range.end)
    }
    
    private func sumDebits(from start: Date, to end: Date) -> Decimal {
        let list = fetchTransactions(from: start, to: end)
        var total: Decimal = 0
        for t in list {
            if t.direction == .debit {
                total += t.outflowTotal
            }
        }
        return total
    }
    
    func formattedTotal(direction: Direction, on date: Date) -> String {
        let range = DateMath.dayRange(containing: date)
        let value = sum(direction: direction, from: range.start, to: range.end)
        return CurrencyFormatting.format(amount: value, currency: settingsManager.preferredCurrency)
    }
    
    func formattedTotal(direction: Direction, inWeekContaining date: Date) -> String {
        let range = dateRange(for: .week, anchor: date)
        let value = sum(direction: direction, from: range.start, to: range.end)
        return CurrencyFormatting.format(amount: value, currency: settingsManager.preferredCurrency)
    }
    
    func formattedTotal(direction: Direction, inMonthContaining date: Date) -> String {
        let range = dateRange(for: .month, anchor: date)
        let value = sum(direction: direction, from: range.start, to: range.end)
        return CurrencyFormatting.format(amount: value, currency: settingsManager.preferredCurrency)
    }
    
    private func sum(direction: Direction, from start: Date, to end: Date) -> Decimal {
        let list = fetchTransactions(from: start, to: end)
        var total: Decimal = 0
        
        for t in list where t.direction == direction {
            if direction == .debit {
                total += t.outflowTotal
            } else {
                total += t.amount
            }
        }
        
        return total
    }
    
    func spentTotal(for period: Period) -> Decimal {
        let range = dateRange(for: period, anchor: Date())
        return sum(direction: .debit, from: range.start, to: range.end)
    }
    
    func receivedTotal(for period: Period) -> Decimal {
        let range = dateRange(for: period, anchor: Date())
        return sum(direction: .credit, from: range.start, to: range.end)
    }
    
    private func fetchTransactions(from start: Date, to end: Date) -> [Transaction] {
        let predicate = #Predicate<Transaction> { tx in
            tx.occurredAt >= start && tx.occurredAt <= end
        }
        var descriptor = FetchDescriptor<Transaction>(predicate: predicate)
        descriptor.sortBy = [SortDescriptor(\.occurredAt, order: .reverse)]
        return (try? modelContext.fetch(descriptor)) ?? []
    }
    
    private func dateRange(for period: Period, anchor: Date) -> (start: Date, end: Date) {
        switch period {
        case .day:
            return DateMath.dayRange(containing: anchor)
        case .week:
            switch settingsManager.weekMode {
            case .rolling7Days:
                return DateMath.rollingDaysRange(endingAt: anchor, days: 7)
            case .fixedMonSun:
                return DateMath.weekRangeMonSun(containing: anchor)
            }
        case .month:
            switch settingsManager.monthMode {
            case .rolling30Days:
                return DateMath.rollingDaysRange(endingAt: anchor, days: 30)
            case .calendarMonth:
                return DateMath.monthRange(containing: anchor)
            }
        }
    }
}


@MainActor
extension TransactionsManager {
    @discardableResult
    func ingestBulkRawText(_ text: String, fallbackDate: Date? = nil) -> Int {
        let fallback = fallbackDate ?? Date()
        
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n")
        var chunks = normalized
            .components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.isEmpty == false }
        
        if chunks.count == 1 {
            let single = chunks[0]
            if single.components(separatedBy: "\n").count > 2 {
                let lines = single
                    .components(separatedBy: "\n")
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { $0.isEmpty == false }
                if lines.count > 1 { chunks = lines }
            }
        }
        
        var insertedCount = 0
        
        for raw in chunks {
            guard let candidate = parser.makeCandidate(from: raw, receivedAt: fallback) else { continue }
            let result = insert(candidate: candidate)
            if result == .inserted { insertedCount += 1 }
        }
        
        if insertedCount > 0 {
            inboxStore.setLastEventAt(fallback)
            lastEventAt = inboxStore.lastEventAt
            refreshCount()
            refreshTotals()
            WidgetCenter.shared.reloadTimelines(ofKind: "rollup_widget")
        }
        
        return insertedCount
    }
}
