import AppIntents
import Foundation

struct RollupShortcutsProvider: AppShortcutsProvider {
    static var shortcutTileColor: ShortcutTileColor = .blue

    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogTransactionIntent(),
            phrases: [
                "Log transaction to \(.applicationName)",
                "Add transaction to \(.applicationName)",
                "Save transaction in \(.applicationName)"
            ],
            shortTitle: "Log Transaction",
            systemImageName: "tray.and.arrow.down"
        )
    }
}
