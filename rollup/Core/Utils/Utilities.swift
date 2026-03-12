import Foundation
import CryptoKit
import SwiftUI

enum Regex {
    struct Match {
        let ns: NSTextCheckingResult
        let text: NSString

        func group(_ index: Int) -> String? {
            let r = ns.range(at: index)
            guard r.location != NSNotFound else { return nil }
            return text.substring(with: r)
        }
    }

    static func firstMatch(_ pattern: String, in text: String) -> Match? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return nil }
        let nsText = text as NSString
        let range = NSRange(location: 0, length: nsText.length)
        guard let result = regex.firstMatch(in: text, options: [], range: range) else { return nil }
        return Match(ns: result, text: nsText)
    }
}

enum DecimalParsing {
    static func decimal(from string: String) -> Decimal? {
        let cleaned = string.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.isEmpty { return nil }
        return Decimal(string: cleaned, locale: Locale(identifier: "en_US_POSIX"))
    }
}

enum DateParsing {
    static func parseDateTimeFromMessage(_ message: String) -> Date? {
        let patterns = [
            #"(?i)\b(\d{4}-\d{2}-\d{2})\s+(\d{2}:\d{2}:\d{2})\b"#,
            #"(?i)\bon\s+(\d{4}-\d{2}-\d{2})\s+at\s+(\d{2}:\d{2}:\d{2})\b"#
        ]

        for p in patterns {
            if let match = Regex.firstMatch(p, in: message),
               let d = match.group(1),
               let t = match.group(2) {
                let s = "\(d) \(t)"
                let f = DateFormatter()
                f.locale = Locale(identifier: "en_US_POSIX")
                f.timeZone = TimeZone.current
                f.dateFormat = "yyyy-MM-dd HH:mm:ss"
                if let date = f.date(from: s) {
                    return date
                }
            }
        }

        return nil
    }
}

enum DateMath {
    static func dayRange(containing date: Date) -> (start: Date, end: Date) {
        let cal = Calendar.current
        let start = cal.startOfDay(for: date)
        let end = cal.date(byAdding: .second, value: -1, to: cal.date(byAdding: .day, value: 1, to: start)!)!
        return (start, end)
    }

    static func rollingDaysRange(endingAt anchor: Date, days: Int) -> (start: Date, end: Date) {
        let cal = Calendar.current
        let endDayStart = cal.startOfDay(for: anchor)
        let start = cal.date(byAdding: .day, value: -(days - 1), to: endDayStart)!
        let end = cal.date(byAdding: .second, value: -1, to: cal.date(byAdding: .day, value: 1, to: endDayStart)!)!
        return (start, end)
    }

    static func weekRangeMonSun(containing date: Date) -> (start: Date, end: Date) {
        var cal = Calendar.current
        cal.firstWeekday = 2
        let startOfDay = cal.startOfDay(for: date)
        let weekday = cal.component(.weekday, from: startOfDay)
        let mondayIndex = 2
        let delta = (weekday - mondayIndex + 7) % 7
        let start = cal.date(byAdding: .day, value: -delta, to: startOfDay)!
        let end = cal.date(byAdding: .second, value: -1, to: cal.date(byAdding: .day, value: 7, to: start)!)!
        return (start, end)
    }

    static func monthRange(containing date: Date) -> (start: Date, end: Date) {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month], from: date)
        let start = cal.date(from: comps)!
        let end = cal.date(byAdding: .second, value: -1, to: cal.date(byAdding: .month, value: 1, to: start)!)!
        return (start, end)
    }
}

enum CurrencyFormatting {
    static func format(amount: Decimal, currency: String) -> String {
        let ns = amount as NSDecimalNumber
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = 2
        let num = f.string(from: ns) ?? "\(ns)"
        return "\(displayCurrency(currency)) \(num)"
    }

    static func formatCompact(amount: Decimal, currency: String) -> String {
        let value = (amount as NSDecimalNumber).doubleValue
        let sign = value < 0 ? "-" : ""
        let absValue = abs(value)
        let c = displayCurrency(currency)

        if absValue >= 1_000_000_000 {
            return "\(sign)\(c) \(compact(absValue / 1_000_000_000, suffix: "B"))"
        }

        if absValue >= 1_000_000 {
            return "\(sign)\(c) \(compact(absValue / 1_000_000, suffix: "M"))"
        }

        if absValue >= 10_000 {
            return "\(sign)\(c) \(compact(absValue / 1_000, suffix: "K"))"
        }

        return "\(sign)\(format(amount: Decimal(absValue), currency: currency))"
    }

    private static func compact(_ scaled: Double, suffix: String) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = scaled >= 100 ? 0 : 1
        let num = f.string(from: NSNumber(value: scaled)) ?? "\(scaled)"
        return "\(num)\(suffix)"
    }

    private static func displayCurrency(_ currency: String) -> String {
        let trimmed = currency.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.caseInsensitiveCompare("GHS") == .orderedSame { return "GH₵" }
        if trimmed == "GH₵" || trimmed == "GH¢" { return "GH₵" }
        return trimmed
    }
}

enum DateFormatting {
    static func yyyyMMdd(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone.current
        f.dateFormat = "yyyyMMdd"
        return f.string(from: date)
    }

    static func shortMonthDay(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone.current
        f.dateFormat = "MMM d"
        return f.string(from: date)
    }

    static func rangeMonthDay(_ start: Date, _ end: Date) -> String {
        let a = shortMonthDay(start)
        let b = shortMonthDay(end)
        if a == b { return a }
        return "\(a) - \(b)"
    }
}

enum RelativeTimeFormatting {
    static func relative(_ date: Date) -> String {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .abbreviated
        return f.localizedString(for: date, relativeTo: Date())
    }
}

enum Normalization {
    static func normalizeForHash(_ message: String) -> String {
        var s = message.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        s = collapseWhitespace(s)

        if let r = s.range(of: "available balance") {
            s = String(s[..<r.lowerBound])
        }
        if let r = s.range(of: "balance is now") {
            s = String(s[..<r.lowerBound])
        }

        s = removeDateTimes(s)

        s = replaceLongNumbersKeepingLast4(s)
        s = collapseWhitespace(s)
        return s
    }

    private static func collapseWhitespace(_ s: String) -> String {
        s.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
    }

    private static func removeDateTimes(_ s: String) -> String {
        var out = s
        out = out.replacingOccurrences(of: #"\b\d{4}-\d{2}-\d{2}\s+\d{2}:\d{2}:\d{2}\b"#, with: "", options: .regularExpression)
        out = out.replacingOccurrences(of: #"\bon\s+\d{4}-\d{2}-\d{2}\s+at\s+\d{2}:\d{2}:\d{2}\b"#, with: "", options: .regularExpression)
        return out
    }

    private static func replaceLongNumbersKeepingLast4(_ s: String) -> String {
        let pattern = #"\b\d{7,}\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return s }
        let ns = s as NSString
        let matches = regex.matches(in: s, range: NSRange(location: 0, length: ns.length)).reversed()

        var out = s
        for m in matches {
            let r = m.range
            let value = ns.substring(with: r)
            let last4 = String(value.suffix(4))
            if let swiftRange = Range(r, in: out) {
                out.replaceSubrange(swiftRange, with: "****\(last4)")
            }
        }
        return out
    }
}

enum Hashing {
    static func sha256(_ s: String) -> String {
        let data = Data(s.utf8)
        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}

struct HapticOnPressStyle: ButtonStyle {
    let haptic: () -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .onChange(of: configuration.isPressed) { _, isPressed in
                if isPressed { haptic() }
            }
    }
}
