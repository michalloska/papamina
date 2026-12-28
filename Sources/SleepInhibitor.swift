import AppKit
import IOKit
import IOKit.pwr_mgt
import OSLog

@MainActor
final class SleepInhibitor: NSObject {
    private let log = Logger(subsystem: "local.czuwaj.app", category: "Zasilanie")
    private let allowScreenSleepKey = "allowScreenSleep"
    private var assertionID: IOPMAssertionID?
    private var expirationTimer: Timer?
    private var powerDomain: io_service_t = 0
    private var lidPort: IONotificationPortRef?
    private var lidNotifier: io_object_t = 0
    private var workspaceObservers: [NSObjectProtocol] = []
    var onStateChange: (() -> Void)?

    var isEnabled: Bool { assertionID != nil }
    var endsAt: Date? { expirationTimer?.fireDate }
    var allowsScreenSleep: Bool { UserDefaults.standard.bool(forKey: allowScreenSleepKey) }

    func observeSystemEvents() {
        let notifications = NSWorkspace.shared.notificationCenter
        let events = [NSWorkspace.willSleepNotification, NSWorkspace.didWakeNotification, NSWorkspace.willPowerOffNotification]
        workspaceObservers = events.map { name in
            notifications.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.turnOff() }
            }
        }
    }

    func turnOn(duration: TimeInterval? = nil) throws {
        if !isEnabled {
            try acquireAssertion()
        }

        cancelExpiration()
        if let duration {
            let timer = Timer(fire: Date().addingTimeInterval(duration), interval: 0, repeats: false) { [weak self] _ in
                MainActor.assumeIsolated { self?.turnOff() }
            }
            expirationTimer = timer
            RunLoop.main.add(timer, forMode: .common)
        }
        onStateChange?()
    }

    private func acquireAssertion() throws {
        guard observeLid() else { throw ActivationError.lidUnavailable }

        let lidState = IORegistryEntryCreateCFProperty(powerDomain, kAppleClamshellStateKey as CFString, nil, 0)
        if lidState?.takeRetainedValue() as? Bool == true {
            throw ActivationError.lidClosed
        }

        assertionID = try createAssertion(allowScreenSleep: allowsScreenSleep)
    }

    func setAllowsScreenSleep(_ allows: Bool) throws {
        guard allows != allowsScreenSleep else { return }
        if let current = assertionID {
            let replacement = try createAssertion(allowScreenSleep: allows)
            guard releaseAssertion(current) else {
                if !releaseAssertion(replacement) {
                    NSApp.terminate(nil)
                }
                throw ActivationError.assertionFailed
            }
            assertionID = replacement
        }
        UserDefaults.standard.set(allows, forKey: allowScreenSleepKey)
    }

    private func createAssertion(allowScreenSleep: Bool) throws -> IOPMAssertionID {
        let type = allowScreenSleep
            ? kIOPMAssertionTypePreventUserIdleSystemSleep
            : kIOPMAssertionTypePreventUserIdleDisplaySleep
        var id: IOPMAssertionID = 0
        let result = IOPMAssertionCreateWithName(
            type as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "Papamina" as CFString,
            &id
        )
        guard result == kIOReturnSuccess else {
            log.error("IOPMAssertionCreateWithName: \(result)")
            throw ActivationError.assertionFailed
        }
        return id
    }

    func turnOff() {
        if !releaseAssertion() {
            // macOS releases the process's assertions when the app exits.
            NSApp.terminate(nil)
        }
    }

    func shutDown() {
        _ = releaseAssertion()
        for observer in workspaceObservers {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
        workspaceObservers.removeAll()
        if lidNotifier != 0 {
            IOObjectRelease(lidNotifier)
            lidNotifier = 0
        }
        if let lidPort {
            IONotificationPortDestroy(lidPort)
            self.lidPort = nil
        }
        if powerDomain != 0 {
            IOObjectRelease(powerDomain)
            powerDomain = 0
        }
    }

    private func releaseAssertion() -> Bool {
        cancelExpiration()
        guard let assertionID else { return true }
        self.assertionID = nil
        guard releaseAssertion(assertionID) else { return false }
        onStateChange?()
        return true
    }

    private func cancelExpiration() {
        expirationTimer?.invalidate()
        expirationTimer = nil
    }

    private func releaseAssertion(_ id: IOPMAssertionID) -> Bool {
        let result = IOPMAssertionRelease(id)
        guard result == kIOReturnSuccess || result == kIOReturnNotFound else {
            log.error("IOPMAssertionRelease: \(result)")
            return false
        }
        return true
    }

    private func observeLid() -> Bool {
        if lidPort != nil { return true }

        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard service != 0 else { return false }
        guard let port = IONotificationPortCreate(kIOMainPortDefault) else {
            IOObjectRelease(service)
            return false
        }

        let result = IOServiceAddInterestNotification(
            port, service, kIOGeneralInterest,
            { context, _, message, argument in
                guard message == UInt32(CzuwajClamshellStateChanged),
                      UInt(bitPattern: argument) & UInt(kClamshellStateBit) != 0,
                      let context else { return }

                let inhibitor = Unmanaged<SleepInhibitor>.fromOpaque(context).takeUnretainedValue()
                MainActor.assumeIsolated { inhibitor.turnOff() }
            },
            Unmanaged.passUnretained(self).toOpaque(), &lidNotifier
        )
        guard result == kIOReturnSuccess else {
            log.error("IOServiceAddInterestNotification: \(result)")
            IONotificationPortDestroy(port)
            IOObjectRelease(service)
            return false
        }

        powerDomain = service
        lidPort = port
        IONotificationPortSetDispatchQueue(port, .main)
        return true
    }

    private enum ActivationError: LocalizedError {
        case lidUnavailable, lidClosed, assertionFailed

        var errorDescription: String? {
            switch self {
            case .lidUnavailable: "macOS nie udostępnił powiadomień o stanie klapy."
            case .lidClosed: "Otwórz klapę, aby włączyć podtrzymywanie."
            case .assertionFailed: "macOS nie pozwolił włączyć podtrzymywania."
            }
        }
    }
}
