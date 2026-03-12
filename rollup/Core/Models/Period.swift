import Foundation

enum Period: String, CaseIterable, Hashable, Identifiable {
    case day
    case week
    case month

    var id: String { rawValue }
}
