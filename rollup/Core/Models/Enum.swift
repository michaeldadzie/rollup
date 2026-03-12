import SwiftData
import Foundation

import UIKit

enum RollupConfig {
    static let enableCloudKit = Bundle.main.rollupBool(for: "ROLLUP_ENABLE_CLOUDKIT", default: false)
    static let cloudKitContainerIdentifier = Bundle.main.rollupString(
        for: "ROLLUP_CLOUDKIT_CONTAINER_IDENTIFIER",
        default: "iCloud.com.example.rollup"
    )
    static let appGroupIdentifier = Bundle.main.rollupString(
        for: "ROLLUP_APP_GROUP_IDENTIFIER",
        default: "group.com.example.rollup"
    )
    static let shortcutInstallURLString = Bundle.main.rollupString(
        for: "ROLLUP_SHORTCUT_INSTALL_URL",
        default: "https://www.icloud.com/shortcuts/PLACEHOLDER"
    )
}

enum RollupPaths {
    private static let fallbackDirectoryName = "Rollup"

    static func sharedContainerURL(appGroupIdentifier: String) -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)
    }

    static func appSupportDirectory() throws -> URL {
        let baseURL = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )

        let bundleComponent = Bundle.main.bundleIdentifier ?? fallbackDirectoryName
        let directory = baseURL.appendingPathComponent(bundleComponent, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    static func persistenceDirectory(appGroupIdentifier: String) throws -> URL {
        if let sharedURL = sharedContainerURL(appGroupIdentifier: appGroupIdentifier) {
            try FileManager.default.createDirectory(at: sharedURL, withIntermediateDirectories: true)
            return sharedURL
        }

        return try appSupportDirectory()
    }
}

enum RollupPersistence {
    static func makeModelContainer(enableCloudKit: Bool) throws -> ModelContainer {
        let schema = Schema([AppSettings.self, Transaction.self])
        let directoryURL = try RollupPaths.persistenceDirectory(appGroupIdentifier: RollupConfig.appGroupIdentifier)
        let storeURL = directoryURL.appendingPathComponent("Rollup.sqlite")

        if enableCloudKit {
            let config = ModelConfiguration(
                schema: schema,
                url: storeURL,
                cloudKitDatabase: .private(RollupConfig.cloudKitContainerIdentifier)
            )
            return try ModelContainer(for: schema, configurations: [config])
        } else {
            let config = ModelConfiguration(schema: schema, url: storeURL)
            return try ModelContainer(for: schema, configurations: [config])
        }
    }
}

enum Haptics {
    private static let gen = UIImpactFeedbackGenerator(style: .medium)

    static func prime() {
        gen.prepare()
    }

    static func medium() {
        gen.prepare()
        gen.impactOccurred()
    }
}

private extension Bundle {
    func rollupString(for key: String, default defaultValue: String) -> String {
        guard let value = object(forInfoDictionaryKey: key) as? String else {
            return defaultValue
        }

        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? defaultValue : trimmed
    }

    func rollupBool(for key: String, default defaultValue: Bool) -> Bool {
        if let value = object(forInfoDictionaryKey: key) as? Bool {
            return value
        }

        if let value = object(forInfoDictionaryKey: key) as? NSNumber {
            return value.boolValue
        }

        if let value = object(forInfoDictionaryKey: key) as? String {
            switch value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
            case "1", "true", "yes":
                return true
            case "0", "false", "no":
                return false
            default:
                break
            }
        }

        return defaultValue
    }
}
