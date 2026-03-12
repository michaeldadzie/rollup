import SwiftUI
import PhotosUI

struct AddMenuSheet: View {
    let onText: () -> Void
    let onPDF: () -> Void
    let onScreenshot: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            AddActionRow(title: "Import Text", systemImage: "text.alignleft", action: onText)
            AddActionRow(title: "Import PDF", systemImage: "doc.richtext", action: onPDF)
            AddActionRow(title: "Import Screenshot", systemImage: "photo", action: onScreenshot)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .padding(.bottom, 8)
    }
}

struct AddActionRow: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.secondary.opacity(0.2))
                        .frame(width: 44, height: 44)

                    Image(systemName: systemImage)
                        .font(.system(size: 18, weight: .semibold))
                }

                Text(title)
                    .font(.body)

                Spacer()
            }
            .padding(.vertical, 6)
        }
        .tint(.primary)
    }
}
