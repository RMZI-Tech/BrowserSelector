import AppKit

struct Browser: Identifiable, Hashable {
    let id: String // bundle identifier
    let name: String
    let url: URL
    let icon: NSImage

    static func detectInstalled() -> [Browser] {
        guard let probe = URL(string: "https://example.com") else { return [] }

        let appURLs = NSWorkspace.shared.urlsForApplications(toOpen: probe)
        let ourBundle = Bundle.main.bundleIdentifier

        var seen = Set<String>()
        var browsers: [Browser] = []

        for appURL in appURLs {
            guard let bundle = Bundle(url: appURL),
                  let bundleID = bundle.bundleIdentifier,
                  bundleID != ourBundle,
                  !seen.contains(bundleID)
            else { continue }

            // Skip non-browser helpers that sometimes register for http(s)
            if Self.excludedBundleIDs.contains(bundleID) { continue }

            seen.insert(bundleID)
            let name = (bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                ?? (bundle.object(forInfoDictionaryKey: "CFBundleName") as? String)
                ?? appURL.deletingPathExtension().lastPathComponent
            let icon = NSWorkspace.shared.icon(forFile: appURL.path)
            icon.size = NSSize(width: 128, height: 128)

            browsers.append(Browser(id: bundleID, name: name, url: appURL, icon: icon))
        }

        return browsers.sorted {
            Self.sortRank(for: $0.id) < Self.sortRank(for: $1.id)
                || (Self.sortRank(for: $0.id) == Self.sortRank(for: $1.id) && $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending)
        }
    }

    private static let preferredOrder: [String] = [
        "com.google.Chrome",
        "company.thebrowser.Browser", // Arc
        "com.brave.Browser",
        "app.zen-browser.zen",
        "org.mozilla.firefox",
        "com.apple.Safari",
        "com.microsoft.edgemac",
        "com.operasoftware.Opera",
        "com.vivaldi.Vivaldi",
        "com.apple.SafariTechnologyPreview",
    ]

    private static let excludedBundleIDs: Set<String> = [
        "com.apple.Safari.WebApp",
        "com.apple.webapp",
        "com.apple.MobileSMS",
        "com.apple.mail",
        "com.apple.Notes",
        "com.apple.iBooksX",
        "com.apple.AppStore",
        "com.apple.systempreferences",
        "com.apple.Shortcuts",
        "com.hnc.Discord",
        "com.tinyspeck.slackmacgap",
        "com.microsoft.Word",
        "com.microsoft.Excel",
        "com.microsoft.Powerpoint",
        "com.microsoft.Outlook",
        "com.figma.Desktop",
        "com.spotify.client",
        "com.linear",
        "com.notion.id",
        "com.readdle.smartemail-Mac",
        "com.electron.dockerdesktop",
        "com.docker.docker",
        "com.getdropbox.dropbox",
        "com.apple.dt.Xcode",
        "com.microsoft.VSCode",
        "com.todesktop.230313mzl4w4u92", // Cursor
    ]

    private static func sortRank(for bundleID: String) -> Int {
        if let index = preferredOrder.firstIndex(of: bundleID) {
            return index
        }
        return preferredOrder.count + 100
    }

    /// Heuristic: keep apps that look like browsers when Launch Services returns a long list.
    static func filterLikelyBrowsers(_ browsers: [Browser]) -> [Browser] {
        let knownPrefixes = [
            "com.google.Chrome",
            "com.brave",
            "org.mozilla",
            "com.apple.Safari",
            "com.microsoft.edgemac",
            "com.operasoftware",
            "com.vivaldi",
            "company.thebrowser",
            "app.zen-browser",
            "org.chromium",
            "com.ghostery",
            "com.kagi",
            "com.orionbrowser",
            "org.waterfox",
            "com.floorp",
            "net.mullvad",
            "io.github.ungoogled-software",
            "org.torproject",
            "com.yandex.browser",
            "ru.yandex.desktop.yandex-browser",
        ]

        let matched = browsers.filter { browser in
            knownPrefixes.contains { browser.id.hasPrefix($0) }
                || browser.name.localizedCaseInsensitiveContains("browser")
                || ["Chrome", "Firefox", "Safari", "Brave", "Edge", "Opera", "Vivaldi", "Arc", "Zen", "Orion", "Chromium", "Waterfox", "LibreWolf", "Floorp", "Mullvad", "Tor"]
                    .contains { browser.name.localizedCaseInsensitiveContains($0) }
        }

        // Fall back to full list if filtering was too aggressive
        return matched.isEmpty ? browsers : matched
    }
}
