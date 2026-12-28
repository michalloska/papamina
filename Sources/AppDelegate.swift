import AppKit
import OSLog
import ServiceManagement

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let appName = "Papamina"
    private let sleepInhibitor = SleepInhibitor()
    private let loginItem = SMAppService.mainApp
    private let loginItemSetupKey = "didRegisterLoginItem"
    private let log = Logger(subsystem: "local.czuwaj.app", category: "Autostart")
    private var statusItem: NSStatusItem?
    private lazy var inactiveIcon = makeStatusIcon(tint: .systemGray)
    private lazy var activeIcon = makeStatusIcon(tint: NSColor(srgbRed: 0.88, green: 0.67, blue: 0.03, alpha: 1))

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem?.button {
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.setAccessibilityLabel(appName)
        }

        sleepInhibitor.onStateChange = { [weak self] in self?.updateStatusItem() }
        sleepInhibitor.observeSystemEvents()
        updateStatusItem()
        configureLoginItem()
    }

    func applicationWillTerminate(_ notification: Notification) {
        sleepInhibitor.shutDown()
    }

    @objc private func statusItemClicked(_ button: NSStatusBarButton) {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showMenu(from: button)
        } else {
            toggleKeepAwake()
        }
    }

    @objc private func toggleKeepAwake() {
        if sleepInhibitor.isEnabled {
            sleepInhibitor.turnOff()
            return
        }

        startKeepAwake()
    }

    @objc private func startTimedSession(_ item: NSMenuItem) {
        startKeepAwake(duration: item.representedObject as? TimeInterval)
    }

    private func startKeepAwake(duration: TimeInterval? = nil) {
        do {
            try sleepInhibitor.turnOn(duration: duration)
        } catch {
            showError("\(appName) pozostaje w trybie OFF", error: error)
        }
    }

    @objc private func toggleScreenSleep() {
        do {
            try sleepInhibitor.setAllowsScreenSleep(!sleepInhibitor.allowsScreenSleep)
        } catch {
            showError("Nie udało się zmienić ustawienia wygaszania ekranu", error: error)
        }
    }

    private func showError(_ message: String, error: Error) {
        let alert = NSAlert()
        alert.messageText = message
        alert.informativeText = error.localizedDescription
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    private func updateStatusItem() {
        guard let button = statusItem?.button else { return }
        let enabled = sleepInhibitor.isEnabled
        let state = enabled ? "ON" : "OFF"
        let image = enabled ? activeIcon : inactiveIcon
        button.image = image
        button.title = image == nil ? state : ""
        button.toolTip = endTimeLabel.map { "\(appName) — \(state) • \($0)" } ?? "\(appName) — \(state)"
        button.setAccessibilityValue(state)
    }

    private var endTimeLabel: String? {
        guard let endsAt = sleepInhibitor.endsAt else { return nil }
        return "Wyłączy się o \(endsAt.formatted(date: .omitted, time: .shortened))"
    }

    private func makeStatusIcon(tint: NSColor) -> NSImage? {
        guard let url = Bundle.main.url(forResource: "Pope", withExtension: "png"),
              let portrait = NSImage(contentsOf: url)?.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return nil
        }

        return NSImage(size: NSSize(width: 22, height: 22), flipped: false) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.saveGState()
            context.interpolationQuality = .high
            context.beginTransparencyLayer(auxiliaryInfo: nil)
            context.draw(portrait, in: rect)
            context.setBlendMode(.sourceIn)
            context.setFillColor(tint.cgColor)
            context.fill(rect)
            context.endTransparencyLayer()
            context.restoreGState()
            return true
        }
    }

    private func showMenu(from button: NSStatusBarButton) {
        let menu = NSMenu()
        let toggle = menu.addItem(
            withTitle: "Podtrzymuj pracę Maca", action: #selector(toggleKeepAwake), keyEquivalent: ""
        )
        toggle.target = self
        toggle.state = sleepInhibitor.isEnabled ? .on : .off

        if let endTimeLabel {
            menu.addItem(withTitle: endTimeLabel, action: nil, keyEquivalent: "")
        }

        let timed = menu.addItem(withTitle: "Włącz na", action: nil, keyEquivalent: "")
        let durations = NSMenu()
        let presets = [("15 min", 15), ("30 min", 30), ("1 godz.", 60), ("2 godz.", 120),
                       ("3 godz.", 180), ("4 godz.", 240), ("6 godz.", 360), ("8 godz.", 480)]
        for (label, minutes) in presets {
            let item = durations.addItem(withTitle: label, action: #selector(startTimedSession(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = TimeInterval(minutes * 60)
        }
        durations.addItem(.separator())
        let unlimited = durations.addItem(
            withTitle: "Bez limitu", action: #selector(startTimedSession(_:)), keyEquivalent: ""
        )
        unlimited.target = self
        timed.submenu = durations

        let screenSleep = menu.addItem(
            withTitle: "Zezwalaj na wygaszanie ekranu", action: #selector(toggleScreenSleep), keyEquivalent: ""
        )
        screenSleep.target = self
        screenSleep.state = sleepInhibitor.allowsScreenSleep ? .on : .off

        if loginItem.status != .enabled {
            let autostart = menu.addItem(
                withTitle: "Autostart…", action: #selector(openLoginItemSettings), keyEquivalent: ""
            )
            autostart.target = self
        }

        menu.addItem(.separator())
        let quit = menu.addItem(withTitle: "Zakończ \(appName)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp

        let buttonBottom = button.isFlipped ? button.bounds.maxY : button.bounds.minY
        menu.popUp(positioning: nil, at: NSPoint(x: button.bounds.minX, y: buttonBottom), in: button)
    }

    private func configureLoginItem() {
        switch loginItem.status {
        case .notRegistered, .notFound:
            if !UserDefaults.standard.bool(forKey: loginItemSetupKey) {
                registerLoginItem()
            }
        case .enabled, .requiresApproval:
            UserDefaults.standard.set(true, forKey: loginItemSetupKey)
        @unknown default:
            break
        }
        log.notice("Stan autostartu SMAppService: \(self.loginItem.status.rawValue)")
    }

    private func registerLoginItem() {
        do {
            try loginItem.register()
            UserDefaults.standard.set(true, forKey: loginItemSetupKey)
        } catch {
            let failure = error as NSError
            log.error("Rejestracja autostartu nie powiodła się (\(failure.domain, privacy: .public) \(failure.code)): \(failure.localizedDescription, privacy: .public)")
        }
    }

    @objc private func openLoginItemSettings() {
        let status = loginItem.status
        if status == .notRegistered || status == .notFound {
            registerLoginItem()
        }
        SMAppService.openSystemSettingsLoginItems()
    }
}
