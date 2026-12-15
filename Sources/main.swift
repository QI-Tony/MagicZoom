import AppKit
import SwiftUI
import UniformTypeIdentifiers

final class Delegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let engine = Engine.shared
    private let ui = PanelState()
    private let popover = NSPopover()
    private var item: NSStatusItem!
    private var picker: NSOpenPanel?

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.autosaveName = "MagicZoom"
        if let button = item.button {
            button.image = NSImage(systemSymbolName: "plus.magnifyingglass", accessibilityDescription: "MagicZoom")
            button.toolTip = "MagicZoom"
            button.target = self
            button.action = #selector(togglePanel)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        let controller = NSHostingController(rootView: Panel(
            engine: engine, ui: ui,
            addApp: { [weak self] in self?.chooseExcludedApp() },
            requestPermission: { [weak self] in self?.requestPermission($0) }
        ))
        controller.sizingOptions = [.preferredContentSize]
        popover.contentViewController = controller
        popover.behavior = .transient
        popover.delegate = self
        engine.start()
    }

    @objc private func togglePanel() {
        if popover.isShown { popover.performClose(nil) }
        else { show(.main) }
    }

    private func show(_ page: PanelState.Page) {
        if let picker {
            picker.makeKeyAndOrderFront(nil)
            return
        }
        guard let button = item?.button else { return }
        engine.refresh()
        ui.page = page
        guard !popover.isShown else { return }
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    func popoverDidShow(_ notification: Notification) { item.button?.highlight(true) }
    func popoverDidClose(_ notification: Notification) { item.button?.highlight(false) }
    func popoverShouldDetach(_ popover: NSPopover) -> Bool { false }

    private func requestPermission(_ permission: ZoomPermission) {
        // Let the transient menu release focus before macOS presents its consent UI.
        popover.close()
        NSApp.activate()
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            permission.request()
            self.engine.refresh()
        }
    }

    private func chooseExcludedApp() {
        // Let the system file picker take focus, then return to the same page.
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.applicationBundle]
        panel.allowsMultipleSelection = false
        picker = panel
        popover.close()
        NSApp.activate()
        panel.begin { [weak self] result in
            guard let self else { return }
            if result == .OK, let url = self.picker?.url,
               let id = Bundle(url: url)?.bundleIdentifier,
               id != Bundle.main.bundleIdentifier, !self.engine.excluded.contains(id) {
                self.engine.excluded.append(id)
            }
            self.picker = nil
            self.show(.preferences)
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        show(.main)
        return false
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
