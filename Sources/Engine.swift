import AppKit
import Combine
import ServiceManagement

private let defaults = UserDefaults.standard
private func uptime() -> Double { Double(clock_gettime_nsec_np(CLOCK_UPTIME_RAW)) / 1e9 }

final class Engine: ObservableObject {
    static let shared = Engine()
    @Published var enabled = !defaults.bool(forKey: "paused") {
        didSet { defaults.set(!enabled, forKey: "paused"); refresh() }
    }
    @Published var sensitivity = min(2.5, max(0.3, defaults.object(forKey: "speed") as? Double ?? 1)) {
        didSet { defaults.set(sensitivity, forKey: "speed") }
    }
    @Published var blockScroll = !defaults.bool(forKey: "allowScroll") {
        didSet { defaults.set(!blockScroll, forKey: "allowScroll"); refresh() }
    }
    @Published var excluded = defaults.stringArray(forKey: "excluded") ?? [] {
        didSet { defaults.set(excluded, forKey: "excluded"); updateApp() }
    }
    @Published var login = SMAppService.mainApp.status == .enabled
    @Published var notice = ""
    @Published private(set) var listening = false
    @Published private(set) var control = false
    @Published private(set) var attached = false
    @Published private(set) var connected = false
    @Published private(set) var disabledHere = false
    @Published private(set) var fingers = 0
    @Published private(set) var zooming = false
    @Published private(set) var gestures = 0
    @Published private(set) var scrollReady = false
    @Published private(set) var error = ""
    var status: String {
        if !enabled { return L("Paused") }
        if !listening || !control { return L("Permissions required") }
        if !error.isEmpty { return error }
        if !connected { return attached ? L("Waiting for touch input") : L("Waiting for mouse") }
        if disabledHere { return L("Disabled in this app") }
        return zooming ? L("Zooming") : L("Ready")
    }

    private var recognizer = Pinch()
    private var anchor = CGPoint.zero
    private var lastFrame = 0.0
    private var poll: Timer?
    private var watchdog: Timer?
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var suspended = false
    private var currentApp: String?

    func start() {
        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(self, selector: #selector(updateApp), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        nc.addObserver(self, selector: #selector(sleep), name: NSWorkspace.willSleepNotification, object: nil)
        nc.addObserver(self, selector: #selector(wake), name: NSWorkspace.didWakeNotification, object: nil)
        updateApp()
        refresh()
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in self?.refresh() }
        timer.tolerance = 0.4
        RunLoop.main.add(timer, forMode: .common)
        poll = timer
    }

    @objc func updateApp() {
        let id = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        let ignored = id.map(excluded.contains) ?? false
        if id != currentApp || disabledHere != ignored {
            reset()
            currentApp = id
            disabledHere = ignored
        }
    }
    @objc private func sleep() { suspended = true; disconnect() }
    @objc private func wake() { suspended = false; refresh() }
    func stop() {
        poll?.invalidate()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        disconnect()
    }
    private func disconnect() {
        reset()
        mouseDisconnect()
        connected = false
        removeTap()
    }
    func refresh() {
        guard !suspended else { return }
        let input = CGPreflightListenEventAccess()
        let post = CGPreflightPostEventAccess() || AXIsProcessTrusted()
        if listening != input { listening = input }
        if control != post { control = post }
        let mouse = mouseAttached()
        if attached != mouse { attached = mouse }
        guard enabled && input && post else {
            if connected || tap != nil { disconnect() }
            return
        }
        let state = mouseConnect { Engine.shared.frame($0) }
        let problem = state == MTUnavailable ? L("Touch service unavailable") : state == MTStartFailed ? L("Could not start mouse") : ""
        if error != problem { error = problem }
        if connected != (state == MTReady) {
            connected = state == MTReady
            reset()
        }
        if connected && blockScroll {
            if tap == nil { installTap() }
        } else if tap != nil { removeTap() }
    }

    private func reset() {
        send(recognizer.finish())
        if fingers != 0 { fingers = 0 }
        watchdog?.invalidate()
        watchdog = nil
    }

    private func frame(_ input: MouseFrame) {
        guard connected && enabled && !disabledHere else { return }
        guard uptime() - input.time < 0.20,
              !CGEventSource.buttonState(.combinedSessionState, button: .left),
              !CGEventSource.buttonState(.combinedSessionState, button: .right) else { reset(); return }
        lastFrame = input.time
        if fingers != Int(input.count) { fingers = Int(input.count) }
        send(recognizer.update(input, sensitivity: sensitivity))
        if fingers > 0 && watchdog == nil {
            let timer = Timer(timeInterval: 0.12, repeats: true) { [weak self] _ in
                guard let self else { return }
                if self.fingers == 0 || uptime() - self.lastFrame > 0.35 { self.reset() }
            }
            RunLoop.main.add(timer, forMode: .common)
            watchdog = timer
        }
    }

    private func send(_ events: [Pinch.Output]) {
        for event in events {
            let phase: Int32
            var amount = 0.0
            switch event {
            case .begin:
                guard let point = CGEvent(source: nil)?.location else { continue }
                anchor = point
                phase = 1
            case .change(let delta):
                guard zooming else { continue }
                phase = 2
                amount = delta
            case .end:
                guard zooming else { continue }
                zooming = false
                phase = 4
            }
            guard let cg = makeMagnification(phase, amount, anchor) else { continue }
            if phase == 1 { zooming = true; gestures += 1 }
            cg.post(tap: .cgSessionEventTap)
        }
    }

    // Only a scroll wheel event tap. No keyboard events are requested.
    private func installTap() {
        let mask = CGEventMask(1) << CGEventType.scrollWheel.rawValue
        guard let port = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                            options: .defaultTap, eventsOfInterest: mask, callback: {
            _, kind, event, _ in
            let engine = Engine.shared
            if kind == .tapDisabledByTimeout || kind == .tapDisabledByUserInput {
                if let tap = engine.tap { CGEvent.tapEnable(tap: tap, enable: true) }
            } else if kind == .scrollWheel && engine.zooming && uptime() - engine.lastFrame < 0.18 &&
                        event.getIntegerValueField(.scrollWheelEventIsContinuous) != 0 {
                return nil
            }
            return Unmanaged.passUnretained(event)
        }, userInfo: nil) else { return }
        let runSource = CFMachPortCreateRunLoopSource(nil, port, 0)!
        CFRunLoopAddSource(CFRunLoopGetMain(), runSource, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
        source = runSource
        tap = port
        scrollReady = true
    }
    private func removeTap() {
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        if let tap { CFMachPortInvalidate(tap) }
        source = nil
        tap = nil
        scrollReady = false
    }

    func request(_ input: Bool) {
        if input {
            _ = CGRequestListenEventAccess()
        } else {
            _ = CGRequestPostEventAccess()
        }
        refresh()
    }
    func settings(_ input: Bool) {
        let pane = input ? "ListenEvent" : "Accessibility"
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_" + pane)!)
    }
    func toggleLogin(_ on: Bool) {
        notice = ""
        do {
            if on { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
            if SMAppService.mainApp.status == .requiresApproval {
                SMAppService.openSystemSettingsLoginItems()
            }
        } catch { notice = L("Move MagicZoom to Applications and try setting up the login item again.") }
        login = SMAppService.mainApp.status == .enabled
    }
}
