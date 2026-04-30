import SwiftUI
import SwiftData

struct CalendarSheet: View {
    @Environment(\.dismiss) private var dismiss

    @EnvironmentObject var settingsManager: SettingsManager
    @EnvironmentObject var transactionsManager: TransactionsManager

    @State private var selectedDate = Date()
    @State private var mode: CalendarMode = .day

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                DatePicker("", selection: $selectedDate, displayedComponents: [.date])
                    .datePickerStyle(.graphical)
                    .padding(.horizontal, 16)

                Picker("", selection: $mode) {
                    Text("Day").tag(CalendarMode.day)
                    Text("Week").tag(CalendarMode.week)
                    Text("Month").tag(CalendarMode.month)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)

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
                .padding(.horizontal, 16)

                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(list, id: \.id) { tx in
                            TransactionPillRow(transaction: tx)
                                .padding(.horizontal, 16)
                        }
                    }
                }
            }
            .navigationTitle("Calendar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }

    private var list: [Transaction] {
        switch mode {
        case .day:
            return transactionsManager.transactions(on: selectedDate)
        case .week:
            return transactionsManager.transactions(inWeekContaining: selectedDate)
        case .month:
            return transactionsManager.transactions(inMonthContaining: selectedDate)
        }
    }

    private var totalText: String {
        switch mode {
        case .day:
            return transactionsManager.formattedTotal(on: selectedDate)
        case .week:
            return transactionsManager.formattedTotal(inWeekContaining: selectedDate)
        case .month:
            return transactionsManager.formattedTotal(inMonthContaining: selectedDate)
        }
    }
    
    private var spentText: String {
        switch mode {
        case .day:
            return transactionsManager.formattedTotal(direction: .debit, on: selectedDate)
        case .week:
            return transactionsManager.formattedTotal(direction: .debit, inWeekContaining: selectedDate)
        case .month:
            return transactionsManager.formattedTotal(direction: .debit, inMonthContaining: selectedDate)
        }
    }

    private var receivedText: String {
        switch mode {
        case .day:
            return transactionsManager.formattedTotal(direction: .credit, on: selectedDate)
        case .week:
            return transactionsManager.formattedTotal(direction: .credit, inWeekContaining: selectedDate)
        case .month:
            return transactionsManager.formattedTotal(direction: .credit, inMonthContaining: selectedDate)
        }
    }
}

#Preview {
    do {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: AppSettings.self, Transaction.self, configurations: config)

        let settings = SettingsManager(modelContext: container.mainContext)

        let now = Date()
        let cal = Calendar.current

        let seed: [(String, Int, Decimal, Direction, Provider)] = [
            ("Kiosk", 0, Decimal(string: "24.50")!, .debit, .mtnMomo),
            ("Bolt", -1, Decimal(string: "38.00")!, .debit, .mtnMomo),
            ("Fuel", -2, Decimal(string: "180.00")!, .debit, .mtnMomo),
            ("Groceries", -4, Decimal(string: "310.00")!, .debit, .mtnMomo),
            ("Airtime", -6, Decimal(string: "10.00")!, .debit, .telecelCash),
            ("ECG", -8, Decimal(string: "75.00")!, .debit, .mtnMomo),
            ("Transfer from Nana", -10, Decimal(string: "250.00")!, .credit, .mtnMomo),
            ("StanChart Instant Pay", -12, Decimal(string: "1200.00")!, .credit, .stanchart),
            ("Restaurant", -15, Decimal(string: "95.00")!, .debit, .mtnMomo),
            ("Pharmacy", -20, Decimal(string: "42.00")!, .debit, .mtnMomo),
            ("Rent", -28, Decimal(string: "1500.00")!, .debit, .stanchart),
            ("Salary", -32, Decimal(string: "5200.00")!, .credit, .stanchart),
            ("Shopping", -40, Decimal(string: "210.00")!, .debit, .mtnMomo),
            ("Food", -55, Decimal(string: "60.00")!, .debit, .mtnMomo),
            ("Gift", -65, Decimal(string: "100.00")!, .credit, .telecelCash),
            ("Internet", -75, Decimal(string: "120.00")!, .debit, .telecelCash)
        ]

        for (merchant, dayOffset, amount, direction, provider) in seed {
            let occurredAt = cal.date(byAdding: .day, value: dayOffset, to: now) ?? now
            let createdAt = occurredAt

            let txId = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            let dedupeKey = "\(provider.rawValue)|\(txId)"

            container.mainContext.insert(Transaction(
                dedupeKey: dedupeKey,
                createdAt: createdAt,
                occurredAt: occurredAt,
                direction: direction,
                amount: amount,
                currency: "GHS",
                fee: 0,
                tax: 0,
                merchantOrCounterparty: merchant,
                provider: provider,
                reference: nil,
                transactionId: txId,
                rawMessage: "preview-seed",
                normalizedHash: "preview-seed"
            ))
        }

        try? container.mainContext.save()

        let manager = TransactionsManager(modelContext: container.mainContext, settingsManager: settings)
        manager.refreshTotals()

        return CalendarSheet()
            .environmentObject(settings)
            .environmentObject(manager)
            .modelContainer(container)
    } catch {
        return Text("Preview error: \(error.localizedDescription)")
            .padding()
    }
}
