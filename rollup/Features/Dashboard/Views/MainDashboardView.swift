import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import PDFKit
import PhotosUI
import Vision

struct MainDashboardView: View {
    @EnvironmentObject var settingsManager: SettingsManager
    @EnvironmentObject var transactionsManager: TransactionsManager
    
    @State private var showSettings = false
    @State private var showCalendar = false
    @State private var showPeriodSheet: Period?
    
    @State private var showTextImport = false
    @State private var showPDFImporter = false
    
    @State private var pickedPhoto: PhotosPickerItem?
    @State private var alertText: String?
    @State private var showAlert = false
    @State private var showAddMenuSheet = false
    
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Button {
                    showPeriodSheet = .month
                } label: {
                    BigTotalRow(
                        amountText: transactionsManager.formattedTotalCompact(for: .month),
                        suffix: "m",
                        style: .primary
                    )
                }
                .buttonStyle(HapticOnPressStyle(haptic: { Haptics.medium() }))
                
                Button {
                    showPeriodSheet = .week
                } label: {
                    BigTotalRow(
                        amountText: transactionsManager.formattedTotalCompact(for: .week),
                        suffix: "w",
                        style: .secondary
                    )
                }
                .buttonStyle(HapticOnPressStyle(haptic: { Haptics.medium() }))
                
                Button {
                    showPeriodSheet = .day
                } label: {
                    BigTotalRow(
                        amountText: transactionsManager.formattedTotalCompact(for: .day),
                        suffix: "d",
                        style: .secondary
                    )
                }
                .buttonStyle(HapticOnPressStyle(haptic: { Haptics.medium() }))
                
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showCalendar = true } label: {
                        Image(systemName: "calendar")
                            .font(.system(size: 16, weight: .semibold))
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 16, weight: .semibold))
                    }
                }

                ToolbarSpacer(.flexible)

                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Haptics.medium()
                        showAddMenuSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .foregroundColor(.white)
                    }
                    .controlSize(.large)
                    .buttonStyle(.glassProminent)
                    .buttonBorderShape(.circle)
                    .tint(.green)
                }
            }
            .sheet(item: $showPeriodSheet) { period in
                PeriodTransactionsSheet(period: period)
                    .environmentObject(settingsManager)
                    .environmentObject(transactionsManager)
            }
            .sheet(isPresented: $showSettings) {
                SettingsSheet()
                    .environmentObject(settingsManager)
                    .environmentObject(transactionsManager)
            }
            .sheet(isPresented: $showCalendar) {
                CalendarSheet()
                    .environmentObject(settingsManager)
                    .environmentObject(transactionsManager)
            }
            .sheet(isPresented: $showTextImport) {
                TextImportSheet()
                    .environmentObject(transactionsManager)
            }
            .sheet(isPresented: $showAddMenuSheet) {
                AddMenuSheet(
                    onText: {
                        Haptics.medium()
                        showAddMenuSheet = false
                        showTextImport = true
                    },
                    onPDF: {
                        Haptics.medium()
                        showAddMenuSheet = false
                        showPDFImporter = true
                    },
                    onScreenshot: {
                        Haptics.medium()
                        showAddMenuSheet = false
                    },
                    onDismiss: {
                        showAddMenuSheet = false
                    }
                )
                .presentationDetents([.fraction(0.33)])
                .presentationDragIndicator(.visible)
            }
            .onChange(of: pickedPhoto) { _, newValue in
                guard newValue != nil else { return }
                Haptics.medium()
                showAddMenuSheet = false
            }
            .task {
                await transactionsManager.importFromAppGroupInbox()
                transactionsManager.refreshTotals()
            }
            .onChange(of: settingsManager.settingsVersion) { _, _ in
                transactionsManager.refreshTotals()
            }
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
            ("Kiosk", 0, Decimal(string: "10,000.0")!, .debit, .mtnMomo),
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
        
        return MainDashboardView()
            .environmentObject(settings)
            .environmentObject(manager)
            .modelContainer(container)
    } catch {
        return Text("Preview error: \(error.localizedDescription)")
            .padding()
    }
}
