import Foundation

/// Remembers the last chosen browser for each (source app + link host) pair.
final class MemoryStore {
    static let shared = MemoryStore()

    private let defaults = UserDefaults.standard
    private let key = "browserChoices"

    private var choices: [String: String] {
        get { defaults.dictionary(forKey: key) as? [String: String] ?? [:] }
        set { defaults.set(newValue, forKey: key) }
    }

    func memoryKey(sourceAppID: String?, host: String?) -> String {
        let app = sourceAppID ?? "unknown"
        let hostPart = (host?.lowercased()).flatMap { $0.isEmpty ? nil : $0 } ?? "unknown"
        return "\(app)|\(hostPart)"
    }

    func rememberedBrowserID(sourceAppID: String?, host: String?) -> String? {
        choices[memoryKey(sourceAppID: sourceAppID, host: host)]
    }

    func remember(browserID: String, sourceAppID: String?, host: String?) {
        var updated = choices
        updated[memoryKey(sourceAppID: sourceAppID, host: host)] = browserID
        choices = updated
    }
}
