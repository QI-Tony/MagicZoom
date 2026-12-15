import AppKit
import SwiftUI

final class Delegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let engine = Engine.shared
    private var item: NSStatusItem!
    private var window: NSWindow!
    private var stateItem = NSMenuItem()
    private var toggle = NSMenuItem()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        menu.delegate = self
        menu.addItem(stateItem)
        menu.addItem(withTitle: L("Open MagicZoom…"), action: #selector(show), keyEquivalent: ",").target = self
        toggle = menu.addItem(withTitle: L("Pause Zoom"), action: #selector(pause), keyEquivalent: "")
        toggle.target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: L("Quit MagicZoom"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "plus.magnifyingglass", accessibilityDescription: "MagicZoom")
        item.button?.toolTip = "MagicZoom"
        item.menu = menu

        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 528, height: 592),
                          styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
        window.title = "MagicZoom"
        window.isReleasedWhenClosed = false
        window.contentViewController = NSHostingController(rootView: Panel(engine: engine, ui: PanelState()))
        window.center()
        engine.start()
        let event = NSAppleEventManager.shared().currentAppleEvent
        let atLogin = event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
        if !atLogin { show() }
    }
    func menuWillOpen(_ menu: NSMenu) {
        stateItem.title = "MagicZoom · " + engine.status
        toggle.title = engine.enabled ? L("Pause Zoom") : L("Resume Zoom")
    }
    @objc func pause() { engine.enabled.toggle() }
    @objc func show() {
        engine.refresh()
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        show()
        return true
    }
    func applicationWillTerminate(_ notification: Notification) { engine.stop() }
}

if CommandLine.arguments.contains("--check-localization") {
    print(L("Ready"))
    exit(0)
}

let app = NSApplication.shared
let delegate = Delegate()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
