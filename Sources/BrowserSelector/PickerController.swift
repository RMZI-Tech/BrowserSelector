import AppKit
import SwiftUI

@MainActor
final class PickerController: ObservableObject {
    static let shared = PickerController()

    @Published var url: URL?
    @Published var sourceAppID: String?
    @Published var sourceAppName: String?
    @Published var browsers: [Browser] = []
    @Published var highlightedID: String?
    @Published var isVisible = false

    private var panel: NSPanel?
    private var localMonitor: Any?
    private var globalMonitor: Any?

    func present(url: URL, sourceAppID: String?, sourceAppName: String?) {
        self.url = url
        self.sourceAppID = sourceAppID
        self.sourceAppName = sourceAppName

        let detected = Browser.filterLikelyBrowsers(Browser.detectInstalled())
        self.browsers = detected
        self.highlightedID = MemoryStore.shared.rememberedBrowserID(
            sourceAppID: sourceAppID,
            host: url.host
        ) ?? detected.first?.id

        showPanel()
    }

    func selectBrowser(_ browser: Browser) {
        guard let url else { return }
        MemoryStore.shared.remember(
            browserID: browser.id,
            sourceAppID: sourceAppID,
            host: url.host
        )
        open(url: url, in: browser)
        dismiss(quit: true)
    }

    func dismiss(quit: Bool) {
        tearDownMonitors()
        panel?.orderOut(nil)
        panel = nil
        isVisible = false
        url = nil
        if quit {
            NSApp.terminate(nil)
        }
    }

    func moveHighlight(by delta: Int) {
        guard !browsers.isEmpty else { return }
        let current = browsers.firstIndex(where: { $0.id == highlightedID }) ?? 0
        let next = (current + delta + browsers.count) % browsers.count
        withAnimation(.easeOut(duration: 0.12)) {
            highlightedID = browsers[next].id
        }
    }

    func confirmHighlight() {
        guard let highlightedID,
              let browser = browsers.first(where: { $0.id == highlightedID })
        else { return }
        selectBrowser(browser)
    }

    private func open(url: URL, in browser: Browser) {
        let config = NSWorkspace.OpenConfiguration()
        NSWorkspace.shared.open([url], withApplicationAt: browser.url, configuration: config)
    }

    private func showPanel() {
        let root = PickerView().environmentObject(self)
        let hosting = NSHostingController(rootView: root)
        hosting.view.wantsLayer = true
        hosting.view.layer?.backgroundColor = NSColor.clear.cgColor

        // Size roughly to icon count (cmd-tab style strip)
        let count = max(browsers.count, 1)
        let width = CGFloat(28 + 28 + count * 112 + max(0, count - 1) * 10)
        let height: CGFloat = 200

        let newPanel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: width, height: height),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        newPanel.isOpaque = false
        newPanel.backgroundColor = .clear
        newPanel.hasShadow = false // SwiftUI draws the soft shadow
        newPanel.isFloatingPanel = true
        newPanel.level = .popUpMenu
        newPanel.hidesOnDeactivate = false
        newPanel.isReleasedWhenClosed = false
        newPanel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        newPanel.animationBehavior = .utilityWindow
        newPanel.contentViewController = hosting
        newPanel.delegate = PanelDelegate.shared

        // Fit content tightly
        hosting.view.layoutSubtreeIfNeeded()
        let fitting = hosting.sizeThatFits(in: NSSize(width: 2000, height: 400))
        if fitting.width > 0, fitting.height > 0 {
            newPanel.setContentSize(fitting)
        }

        panel?.orderOut(nil)
        panel = newPanel

        centerOnActiveScreen(newPanel)
        NSApp.activate(ignoringOtherApps: true)
        newPanel.makeKeyAndOrderFront(nil)
        isVisible = true
        installKeyMonitors()
    }

    private func centerOnActiveScreen(_ panel: NSPanel) {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) }
            ?? NSScreen.main
        guard let screen else {
            panel.center()
            return
        }
        let visible = screen.visibleFrame
        let size = panel.frame.size
        let origin = NSPoint(
            x: visible.midX - size.width / 2,
            y: visible.midY - size.height / 2 + visible.height * 0.06
        )
        panel.setFrameOrigin(origin)
    }

    private func installKeyMonitors() {
        tearDownMonitors()

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleKey(event) == true ? nil : event
        }

        // Catch keys even if focus is weird after coming from another app
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            _ = self?.handleKey(event)
        }
    }

    @discardableResult
    private func handleKey(_ event: NSEvent) -> Bool {
        switch event.keyCode {
        case 53: // escape
            dismiss(quit: true)
            return true
        case 123, 126: // left / up
            moveHighlight(by: -1)
            return true
        case 124, 125: // right / down
            moveHighlight(by: 1)
            return true
        case 48: // tab — cmd-tab vibe
            moveHighlight(by: event.modifierFlags.contains(.shift) ? -1 : 1)
            return true
        case 36, 76: // return / keypad enter
            confirmHighlight()
            return true
        default:
            if let chars = event.charactersIgnoringModifiers,
               let digit = Int(chars),
               digit >= 1, digit <= browsers.count {
                selectBrowser(browsers[digit - 1])
                return true
            }
            return false
        }
    }

    private func tearDownMonitors() {
        if let localMonitor {
            NSEvent.removeMonitor(localMonitor)
            self.localMonitor = nil
        }
        if let globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
            self.globalMonitor = nil
        }
    }
}

final class PanelDelegate: NSObject, NSWindowDelegate {
    static let shared = PanelDelegate()

    func windowWillClose(_ notification: Notification) {
        Task { @MainActor in
            PickerController.shared.dismiss(quit: true)
        }
    }

    func windowDidResignKey(_ notification: Notification) {
        // Keep switcher up; don't dismiss on focus quirks
    }
}
