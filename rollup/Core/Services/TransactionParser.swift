import Foundation
import CryptoKit

struct ParsedTransaction: Hashable {
    let provider: Provider
    let direction: Direction
    let amount: Decimal
    let currency: String
    let occurredAt: Date
    let fee: Decimal
    let tax: Decimal
    let merchantOrCounterparty: String
    let reference: String?
    let transactionId: String?
}

struct TransactionCandidate: Hashable {
    let createdAt: Date
    let occurredAt: Date
    let direction: Direction
    let amount: Decimal
    let currency: String
    let fee: Decimal
    let tax: Decimal
    let merchantOrCounterparty: String
    let provider: Provider
    let reference: String?
    let transactionId: String?
    let rawMessage: String
    let normalizedHash: String
    let dedupeKey: String
}

struct TemplateRegistry {
    init() { }
}

final class TransactionParser {
    private let templateRegistry: TemplateRegistry

    init(templateRegistry: TemplateRegistry) {
        self.templateRegistry = templateRegistry
    }

    func makeCandidate(from message: String, receivedAt: Date) -> TransactionCandidate? {
        guard let parsed = parse(message: message, fallbackDate: receivedAt) else { return nil }

        let normalized = Normalization.normalizeForHash(message)
        let normalizedHash = Hashing.sha256(normalized)
        let dayKey = DateFormatting.yyyyMMdd(parsed.occurredAt)

        let dedupeKey: String
        if let txId = parsed.transactionId, txId.isEmpty == false {
            dedupeKey = "\(parsed.provider.rawValue)|\(txId)"
        } else {
            dedupeKey = "\(parsed.provider.rawValue)|\(normalizedHash)|\(dayKey)"
        }

        return TransactionCandidate(
            createdAt: receivedAt,
            occurredAt: parsed.occurredAt,
            direction: parsed.direction,
            amount: parsed.amount,
            currency: parsed.currency,
            fee: parsed.fee,
            tax: parsed.tax,
            merchantOrCounterparty: parsed.merchantOrCounterparty,
            provider: parsed.provider,
            reference: parsed.reference,
            transactionId: parsed.transactionId,
            rawMessage: message,
            normalizedHash: normalizedHash,
            dedupeKey: dedupeKey
        )
    }

    func detectProvider(from message: String) -> Provider {
        let v = message.lowercased()

        if v.contains("telecel") || v.contains("t-cash") {
            return .telecelCash
        }

        if v.contains("stanchart") || v.contains("instant pay") || v.contains("credited to your acc") || v.contains("confirmed. you have transferred") {
            return .stanchart
        }

        if v.contains("mtn") || v.contains("momo") || v.contains("payment received") || v.contains("your payment of") || v.contains("payment for") || v.contains("payment made") {
            return .mtnMomo
        }

        return .unknown
    }

    func parse(message: String, fallbackDate: Date) -> ParsedTransaction? {
        let provider = detectProvider(from: message)
        guard let direction = detectDirection(message) else { return nil }
        guard let (amount, currency) = extractAmountAndCurrency(message) else { return nil }

        let occurredAt = extractDate(message) ?? fallbackDate

        let fee = extractMoney(
            afterAnyOf: ["fee was", "transaction fee", "fee charged", "fee charged:", "you were charged", "telecel cash fee", "feeed", "fee:"],
            in: message,
            currencyHint: currency
        ) ?? 0

        let tax = extractMoney(
            afterAnyOf: ["tax was", "tax charged", "tax charged:", "e-levy", "e-levy:"],
            in: message,
            currencyHint: currency
        ) ?? 0

        let transactionId = extractTransactionId(message)
        let reference = extractReference(message)
        let merchant = extractMerchantOrCounterparty(message, provider: provider) ?? "Unknown"

        return ParsedTransaction(
            provider: provider,
            direction: direction,
            amount: amount,
            currency: currency,
            occurredAt: occurredAt,
            fee: fee,
            tax: tax,
            merchantOrCounterparty: merchant,
            reference: reference,
            transactionId: transactionId
        )
    }

    private func detectDirection(_ message: String) -> Direction? {
        let v = message.lowercased()

        if v.contains("unsuccessful") || v.contains("will be reversed") {
            return nil
        }

        if v.contains("credited") || v.contains("payment received") || v.contains("you have received") || v.contains("received ghs") || v.contains("received for") {
            return .credit
        }

        if v.contains("sent to") || v.contains("transfer to") || v.contains("cash out") || v.contains("withdrawal") {
            return .debit
        }

        if v.contains("transferred") || v.contains("payment for") || v.contains("payment made") || v.contains("your payment of") || v.contains("payment of") || v.contains("paid") || v.contains("debit") || v.contains("transaction was made") || v.contains("recharge request") {
            return .debit
        }

        return nil
    }

    private func extractAmountAndCurrency(_ message: String) -> (Decimal, String)? {
        let ghsPattern = #"(?i)\b(?:GHS|GHs|GH₵)\s*([0-9]{1,3}(?:,[0-9]{3})*(?:\.[0-9]{1,2})?|[0-9]+(?:\.[0-9]{1,2})?)\b"#
        if let match = Regex.firstMatch(ghsPattern, in: message),
           let raw = match.group(1) {
            let rawNumber = raw.replacingOccurrences(of: ",", with: "")
            guard let amount = DecimalParsing.decimal(from: rawNumber) else { return nil }
            return (amount, "GHS")
        }

        let anyCurrencyPattern = #"(?i)\b(?!ACC\b)([A-Z]{3})\s*([0-9]{1,3}(?:,[0-9]{3})*(?:\.[0-9]{1,2})?|[0-9]+(?:\.[0-9]{1,2})?)\b"#
        guard let match = Regex.firstMatch(anyCurrencyPattern, in: message) else { return nil }
        let currency = (match.group(1) ?? "GHS").uppercased()
        let rawNumber = (match.group(2) ?? "").replacingOccurrences(of: ",", with: "")
        guard let amount = DecimalParsing.decimal(from: rawNumber) else { return nil }
        return (amount, currency)
    }

    private func extractDate(_ message: String) -> Date? {
        DateParsing.parseDateTimeFromMessage(message)
    }

    private func extractTransactionId(_ message: String) -> String? {
        let patterns = [
            #"(?i)\btxn\s*id[:\s]*([A-Za-z0-9]{6,})\b"#,
            #"(?i)\btransaction\s*id[:\s]*([A-Za-z0-9]{6,})\b"#,
            #"(?i)\bfinancial transaction id[:\s]*([A-Za-z0-9]{6,})\b"#
        ]
        for p in patterns {
            if let match = Regex.firstMatch(p, in: message), let id = match.group(1) {
                return id
            }
        }
        return nil
    }

    private func extractReference(_ message: String) -> String? {
        let pattern = #"(?i)\breference[:\s]*([A-Za-z0-9\-\_\.]{1,40})\b"#
        if let match = Regex.firstMatch(pattern, in: message), let ref = match.group(1) {
            return ref
        }
        return nil
    }

    private func extractMerchantOrCounterparty(_ message: String, provider: Provider) -> String? {
        let v = message
        let lower = v.lowercased()

        if lower.contains("sent to") {
            if let m = Regex.firstMatch(#"(?i)\bsent to\s+\d+\s+(.+?)\s+on\b"#, in: v),
               let name = m.group(1) {
                return name.trimmingCharacters(in: .whitespacesAndNewlines)
            }

            if let m = Regex.firstMatch(#"(?i)\bsent to\s+(.+?)\s+on\b"#, in: v),
               let name = m.group(1) {
                return name.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        if lower.contains("your payment of") {
            if let m = Regex.firstMatch(#"(?i)\byour payment of\s+.*?\s+to\s+(.+?)\s+has been completed\b"#, in: v),
               let name = m.group(1) {
                return name.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        if lower.contains("payment received") {
            if let m = Regex.firstMatch(#"(?i)\bpayment received(?:\s+for)?\s+.*?\s+from\s+(.+?)\s+(?:current balance|available balance|reference:|transaction id:|\.|$)"#, in: v),
               let name = m.group(1) {
                return name.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        if lower.contains("transfer from:") {
            if let m = Regex.firstMatch(#"(?i)\btransfer from:\s*[0-9\-\+]+-([A-Za-z\s\.\-']+?)\s+on\b"#, in: v),
               let name = m.group(1) {
                return name.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        if lower.contains(" to ") {
            if let m = Regex.firstMatch(#"(?i)\bto\s+([A-Za-z][A-Za-z0-9\s\.\-\_']{1,60})\b"#, in: v),
               let name = m.group(1) {
                return name.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        if lower.contains("from ") {
            if let m = Regex.firstMatch(#"(?i)\bfrom\s+([A-Za-z][A-Za-z0-9\s\.\-\_']{1,60})\b"#, in: v),
               let name = m.group(1) {
                return name.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        if lower.contains("being instant pay:") {
            return "Instant Pay"
        }

        if lower.contains("recharge request") || lower.contains("to meter") {
            return "ECG"
        }

        return nil
    }

    private func extractMoney(afterAnyOf needles: [String], in message: String, currencyHint: String) -> Decimal? {
        let lower = message.lowercased()

        for needle in needles {
            guard let range = lower.range(of: needle.lowercased()) else { continue }

            var tail = String(message[range.upperBound...])
            tail = tail.replacingOccurrences(of: "—", with: "-")
            tail = tail.replacingOccurrences(of: "–", with: "-")

            let window = String(tail.prefix(80))
            let compact = window.trimmingCharacters(in: .whitespacesAndNewlines)

            if compact.lowercased().hasPrefix("ghs -") || compact.lowercased().hasPrefix("ghs -.") { return 0 }
            if compact.hasPrefix("-") || compact.hasPrefix("-.") { return 0 }

            let currencyPattern = #"(?i)\b(?:GHS|GHs|GH₵|GH¢)\s*([0-9]{1,3}(?:,[0-9]{3})*(?:\.[0-9]{1,2})?|[0-9]+(?:\.[0-9]{1,2})?|-(?:\.)?)"#
            if let match = Regex.firstMatch(currencyPattern, in: window) {
                let raw = (match.group(1) ?? "").replacingOccurrences(of: ",", with: "")
                if raw == "-" || raw == "-." || raw.isEmpty { return 0 }
                return DecimalParsing.decimal(from: raw) ?? 0
            }

            let loosePattern = #"(?i)\b([0-9]+(?:\.[0-9]{1,2})?|-(?:\.)?)\b"#
            if let match = Regex.firstMatch(loosePattern, in: window) {
                let raw = (match.group(1) ?? "").replacingOccurrences(of: ",", with: "")
                if raw == "-" || raw == "-." || raw.isEmpty { return 0 }
                return DecimalParsing.decimal(from: raw) ?? 0
            }
        }

        return nil
    }
}
