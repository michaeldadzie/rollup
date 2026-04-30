import SwiftUI

struct TransactionDetailSheet: View {
    @EnvironmentObject var transactionsManager: TransactionsManager
    @Environment(\.dismiss) private var dismiss
    let transaction: Transaction

    @State private var isMessageExpanded = false

    var body: some View {
        ScrollView {
            // tweak 24 to 16
            VStack(alignment: .leading, spacing: 24) {
                amountHeader

                detailsCard

                if shouldShowMessage {
                    messageRow
                    if isMessageExpanded {
                        messageCard
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .navigationTitle("Transaction")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        HStack {
            Text("Transaction")
                .font(.system(size: 24, weight: .semibold))

            Spacer()

            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 34, height: 34)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
    }

    private var amountHeader: some View {
        VStack(spacing: 10) {
            Text(signedAmountText)
                .font(.system(size: 52, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(transaction.direction == .credit ? .green : .primary)
                .frame(maxWidth: .infinity, alignment: .center)

            Button {
                let tx = transaction
                dismiss()
                DispatchQueue.main.async {
                    transactionsManager.deleteTransaction(tx)
                }
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 34, height: 34)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(Circle())
                    .foregroundStyle(.red)
            }
            .buttonStyle(.plain)
        }
    }

    private var detailsCard: some View {
        VStack(spacing: 10) {
            detailRow("Recipient", displayTitle)
            divider
            detailRow("Type", transaction.direction == .debit ? "Expense" : "Income")
            divider
            detailRow("Category", categoryText)
            divider
            detailRow("Date", fullDateText)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var messageRow: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                isMessageExpanded.toggle()
            }
        } label: {
            HStack {
                Text("Message")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.primary)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .rotationEffect(.degrees(isMessageExpanded ? 90 : 0))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var messageCard: some View {
        Text(transaction.rawMessage)
            .font(.system(size: 13, weight: .regular))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func detailRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label.uppercased())
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)

            Spacer(minLength: 12)

            Text(value.isEmpty ? "Unknown" : value)
                .font(.system(size: 15, weight: .semibold))
                .multilineTextAlignment(.trailing)
        }
    }

    private var divider: some View {
        Divider().opacity(0.6)
    }

    private var signedAmountText: String {
        let raw = CurrencyFormatting.format(amount: transaction.outflowTotal, currency: transaction.currency)
        return transaction.direction == .credit ? "+\(raw)" : "-\(raw)"
    }

    private var displayTitle: String {
        TransactionTitleFormatter.displayTitle(from: transaction.merchantOrCounterparty)
    }

    private var fullDateText: String {
        let df = DateFormatter()
        df.locale = .current
        df.dateFormat = "MMMM d, h:mm a"
        return df.string(from: transaction.occurredAt)
    }

    private var categoryText: String {
        if transaction.provider == .stanchart { return "Bank Transfer" }
        if transaction.provider == .telecelCash { return "Telecel Cash" }
        if transaction.provider == .mtnMomo { return "MoMo" }
        return "Other"
    }

    private var shouldShowMessage: Bool {
        transaction.rawMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }
}
