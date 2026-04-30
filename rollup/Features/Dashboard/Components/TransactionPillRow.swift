import SwiftUI

struct BigTotalRow: View {
    enum RowStyle {
        case primary
        case secondary
    }

    let amountText: String
    let suffix: String
    let style: RowStyle

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(amountText)
                .font(fontForStyle)
                .foregroundStyle(style == .primary ? .primary : .secondary)
                .opacity(style == .primary ? 1 : 0.45)

            Text(suffix)
                .font(.system(size: 22, weight: .semibold, design: .rounded))
                .foregroundStyle(style == .primary ? .primary : .secondary)
                .opacity(style == .primary ? 0.9 : 0.35)

            Spacer()
        }
        .contentShape(Rectangle())
    }

    private var fontForStyle: Font {
        switch style {
        case .primary:
            return .system(size: 50, weight: .semibold, design: .rounded)
        case .secondary:
            return .system(size: 38, weight: .semibold, design: .rounded)
        }
    }
}


struct TransactionPillRow: View {
    let transaction: Transaction

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            DirectionBadge(direction: transaction.direction)

            VStack(alignment: .leading, spacing: 4) {
                Text(displayTitle)
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(2)

                Text(subtitle)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 4) {
                Text(signedAmountText)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(amountForeground)
                    .monospacedDigit()

                Text(DateFormatting.shortMonthDay(transaction.occurredAt))
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 16)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var signedAmountText: String {
        let raw = CurrencyFormatting.format(amount: transaction.outflowTotal, currency: transaction.currency)
        return transaction.direction == .credit ? "+ \(raw)" : "- \(raw)"
    }

    private var amountForeground: Color {
        switch transaction.direction {
        case .credit:
            return .green
        case .debit:
            return .primary
        }
    }

    private var displayTitle: String {
        TransactionTitleFormatter.displayTitle(from: transaction.merchantOrCounterparty)
    }

    private var subtitle: String {
        let flow = transaction.direction == .credit ? "In" : "Out"
        let provider = ProviderTitle.title(for: transaction.provider)
        if provider.isEmpty { return flow }
        return "\(flow) • \(provider)"
    }
}

private struct DirectionBadge: View {
    let direction: Direction

    var body: some View {
        ZStack {
            Circle()
                .fill(backgroundFill)

            Image(systemName: symbolName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(foregroundColor)
        }
        .frame(width: 40, height: 40)
        .accessibilityHidden(true)
    }

    private var symbolName: String {
        direction == .credit ? "arrow.down" : "arrow.up"
    }

    private var backgroundFill: Color {
        direction == .credit ? Color.green.opacity(0.18) : Color(.tertiarySystemFill)
    }

    private var foregroundColor: Color {
        direction == .credit ? .green : .secondary
    }
}

enum ProviderTitle {
    static func title(for provider: Provider) -> String {
        switch provider {
        case .mtnMomo: return "MTN MoMo"
        case .telecelCash: return "Telecel Cash"
        case .stanchart: return "StanChart"
        case .unknown: return ""
        }
    }
}

enum TransactionTitleFormatter {
    static func displayTitle(from raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty { return "Unknown" }

        s = s.replacingOccurrences(of: "\n", with: " ")
        while s.contains("  ") { s = s.replacingOccurrences(of: "  ", with: " ") }

        let cutPhrases = [
            " has been", " has", " confirmed", " successful", " failed", " transaction",
            " debited", " credited", " received", " sent", " payment", " transfer"
        ]

        for phrase in cutPhrases {
            if let r = s.range(of: phrase, options: [.caseInsensitive]) {
                let head = s[..<r.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines)
                if head.isEmpty == false { s = String(head) }
                break
            }
        }

        let cleaned = s.trimmingCharacters(in: .whitespacesAndNewlines)
        let words = cleaned.split(separator: " ").map(String.init)

        if containsDigits(cleaned), let last4 = last4Digits(cleaned) {
            if let first = words.first {
                return "\(first) \(last4)"
            }
        }

        if words.count <= 3 {
            return cleaned
        }

        if let first = words.first, let last = words.last {
            return "\(first) \(last)"
        }

        return cleaned
    }

    private static func containsDigits(_ s: String) -> Bool {
        s.unicodeScalars.contains { CharacterSet.decimalDigits.contains($0) }
    }

    private static func last4Digits(_ s: String) -> String? {
        let digits = s.filter { $0.isNumber }
        guard digits.count >= 4 else { return nil }
        return String(digits.suffix(4))
    }
}
