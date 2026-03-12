import SwiftUI

struct TextImportSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var transactionsManager: TransactionsManager

    @State private var text: String = ""
    @State private var useCustomDate = false
    @State private var selectedDate = Date()

    @FocusState private var isEditorFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                VStack(spacing: 12) {
                    Toggle("Set date for this paste", isOn: $useCustomDate)

                    if useCustomDate {
                        DatePicker(
                            "Date",
                            selection: $selectedDate,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                        .datePickerStyle(.compact)
                    }
                }
                .padding(16)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                .padding(.horizontal, 16)

                ZStack(alignment: .topLeading) {
                    TextEditor(text: $text)
                        .focused($isEditorFocused)
                        .padding(12)
                        .scrollContentBackground(.hidden)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))

                    if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text("Paste your transaction messages here…")
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 20)
                            .allowsHitTesting(false)
                    }
                }
                .padding(.horizontal, 16)

                Spacer(minLength: 0)
            }
            .padding(.top, 8)
            .navigationTitle("Import Text")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add") {
                        Haptics.medium()
                        _ = transactionsManager.ingestBulkRawText(
                            text,
                            fallbackDate: useCustomDate ? selectedDate : nil
                        )
                        dismiss()
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { isEditorFocused = false }
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    isEditorFocused = true
                }
            }
        }
    }
}
