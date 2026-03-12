import Foundation

struct ParserSample: Hashable {
    let message: String
    let expectedAmount: Decimal
    let expectedFee: Decimal
    let expectedTax: Decimal
    let expectedDirection: Direction
}

enum ParserSamples {
    static let items: [ParserSample] = [
        ParserSample(
            message: "Your payment of GHS 1.00 to TELECEL PUSH has been completed at 2026-01-03 23:01:22. Your new balance: GHS 1.79. Fee was GHS 0.38 Tax was GHS -. Reference: -. Financial Transaction Id: 72372501179. External Transaction Id: 72372501179.",
            expectedAmount: Decimal(string: "1.00")!,
            expectedFee: Decimal(string: "0.38")!,
            expectedTax: Decimal(string: "0")!,
            expectedDirection: .debit
        )
    ]
}
