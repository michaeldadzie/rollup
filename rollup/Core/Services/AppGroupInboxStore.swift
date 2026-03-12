import Foundation

struct InboxItem: Codable, Hashable {
    let rawMessage: String
    let receivedAt: Date
}

struct StoredInboxItem: Hashable {
    let url: URL
    let item: InboxItem
}

final class AppGroupInboxStore {
    private let appGroupIdentifier: String
    private let lastEventKey = "rollup.lastEventAt"

    init(appGroupIdentifier: String) {
        self.appGroupIdentifier = appGroupIdentifier
    }

    var lastEventAt: Date? {
        guard let ts = sharedDefaults?.object(forKey: lastEventKey) as? TimeInterval else { return nil }
        return Date(timeIntervalSince1970: ts)
    }

    func setLastEventAt(_ date: Date) {
        sharedDefaults?.set(date.timeIntervalSince1970, forKey: lastEventKey)
    }

    func append(rawMessage: String, receivedAt: Date) {
        guard let dir = inboxDirectoryURL else { return }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let item = InboxItem(rawMessage: rawMessage, receivedAt: receivedAt)
        guard let data = try? JSONEncoder().encode(item) else { return }

        let url = dir.appendingPathComponent("\(UUID().uuidString).json")
        try? data.write(to: url, options: .atomic)
    }

    func readAll() -> [StoredInboxItem] {
        guard let dir = inboxDirectoryURL else { return [] }
        guard let urls = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return [] }

        var out: [StoredInboxItem] = []
        out.reserveCapacity(urls.count)

        let decoder = JSONDecoder()

        for url in urls where url.pathExtension.lowercased() == "json" {
            guard let data = try? Data(contentsOf: url) else { continue }
            guard let item = try? decoder.decode(InboxItem.self, from: data) else { continue }
            out.append(StoredInboxItem(url: url, item: item))
        }

        return out
    }

    func delete(_ url: URL) {
        try? FileManager.default.removeItem(at: url)
    }

    func clearInbox() {
        guard let dir = inboxDirectoryURL else { return }
        guard let urls = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return }
        for url in urls {
            try? FileManager.default.removeItem(at: url)
        }
    }

    private var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupIdentifier) ?? .standard
    }

    private var inboxDirectoryURL: URL? {
        let baseURL = RollupPaths.sharedContainerURL(appGroupIdentifier: appGroupIdentifier)
            ?? (try? RollupPaths.appSupportDirectory())
        return baseURL?.appendingPathComponent("Inbox", isDirectory: true)
    }
}
