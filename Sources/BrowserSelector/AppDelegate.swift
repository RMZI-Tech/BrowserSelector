import AppKit
import Carbon.HIToolbox

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var didHandleURL = false

    func applicationWillFinishLaunching(_ notification: Notification) {
        // Classic browser URL handler — required when set as the default browser.
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleGetURLEvent(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // If launched without a URL (user double-clicked the app),
        // show setup instructions after a short wait for a late GURL event.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            guard let self, !self.didHandleURL, !PickerController.shared.isVisible else { return }
            Self.showSetupIfNeeded()
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard let url = urls.first else { return }
        handle(url: url)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    @objc private func handleGetURLEvent(
        _ event: NSAppleEventDescriptor,
        withReplyEvent replyEvent: NSAppleEventDescriptor
    ) {
        guard let urlString = event.paramDescriptor(forKeyword: keyDirectObject)?.stringValue,
              let url = URL(string: urlString)
        else { return }
        handle(url: url)
    }

    private func handle(url: URL) {
        didHandleURL = true

        let (sourceID, sourceName) = Self.sourceApplication()
        Task { @MainActor in
            PickerController.shared.present(
                url: url,
                sourceAppID: sourceID,
                sourceAppName: sourceName
            )
        }
    }

    /// Best-effort: Apple Event sender PID, else previous frontmost app.
    private static func sourceApplication() -> (String?, String?) {
        if let event = NSAppleEventManager.shared().currentAppleEvent {
            if let pid = event.attributeDescriptor(forKeyword: keySenderPIDAttr)?.int32Value {
                let app = NSRunningApplication(processIdentifier: pid_t(pid))
                if let app, app.bundleIdentifier != Bundle.main.bundleIdentifier {
                    return (app.bundleIdentifier, app.localizedName)
                }
            }
        }

        if let front = NSWorkspace.shared.frontmostApplication,
           front.bundleIdentifier != Bundle.main.bundleIdentifier {
            return (front.bundleIdentifier, front.localizedName)
        }

        return (nil, nil)
    }

    @MainActor
    private static func showSetupIfNeeded() {
        let alert = NSAlert()
        alert.messageText = "Browser Selector"
        alert.informativeText = """
        Set this app as your default browser:

        System Settings → Desktop & Dock → Default web browser → Browser Selector

        After that, every link opens a browser picker. Choices are remembered per app + website host.
        """
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.runModal()
        NSApp.terminate(nil)
    }
}
