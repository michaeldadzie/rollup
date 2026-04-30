import SwiftUI

struct PeriodTransactionsSheet: View {
    @Environment(\.dismiss) private var dismiss

    @EnvironmentObject var settingsManager: SettingsManager
    @EnvironmentObject var transactionsManager: TransactionsManager

    @State private var selectedTransaction: Transaction?

    let period: Period

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 12) {
                    totalsHeader

                    ForEach(transactionsManager.transactions(for: period), id: \.id) { transaction in
                        Button {
                            selectedTransaction = transaction
                        } label: {
                            TransactionPillRow(transaction: transaction)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 2) {
                        Text(title)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.primary)

                        Text(subtitle)
                            .font(.system(size: 13, weight: .regular))
                            .foregroundStyle(.secondary)
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    if #available(iOS 26.0, *) {
                        Button(role: .confirm) { dismiss() } label: {
                            Image(systemName: "checkmark")
                                .foregroundColor(.white)
                        }
                    } else {
                        Button("Done") { dismiss() }
                    }
                }
            }
        }
        .sheet(item: $selectedTransaction) { tx in
            NavigationStack {
                TransactionDetailSheet(transaction: tx)
            }
            .presentationDetents([.fraction(0.7)])
            .presentationDragIndicator(.visible)
        }
    }

    private var totalsHeader: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Spent")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.secondary)

                Text(spentText)
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                    .foregroundStyle(.primary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 8) {
                Text("Received")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.secondary)

                Text(receivedText)
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                    .foregroundStyle(.primary)
            }
        }
        .padding(.vertical, 6)
    }

    private var spentText: String {
        let amount = transactionsManager.spentTotal(for: period)
        return smartFormat(amount)
    }

    private var receivedText: String {
        let amount = transactionsManager.receivedTotal(for: period)
        return smartFormat(amount)
    }

    private func smartFormat(_ amount: Decimal) -> String {
        let currency = settingsManager.preferredCurrency
        let absAmount = amount < 0 ? -amount : amount
        if absAmount >= 10_000 {
            return CurrencyFormatting.formatCompact(amount: amount, currency: currency)
        }
        return CurrencyFormatting.format(amount: amount, currency: currency)
    }

    private var title: String {
        switch period {
        case .day: return "Daily Transactions"
        case .week: return "Weekly Transactions"
        case .month: return "Monthly Transactions"
        }
    }

    private var subtitle: String {
        transactionsManager.periodRangeText(for: period)
    }
}
