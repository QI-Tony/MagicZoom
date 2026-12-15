import AppKit
import ApplicationServices

enum ZoomPermission {
    case input, control

    var isGranted: Bool {
        switch self {
        case .input: return CGPreflightListenEventAccess()
        case .control: return CGPreflightPostEventAccess() || AXIsProcessTrusted()
        }
    }

    var settingsURL: URL {
        let pane = self == .input ? "ListenEvent" : "Accessibility"
        return URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_" + pane)!
    }

    func request() {
        guard !isGranted else { return }
        let granted: Bool
        switch self {
        case .input:
            granted = CGRequestListenEventAccess()
        case .control:
            // Ask for event posting only. Full accessibility access isn't required.
            granted = CGRequestPostEventAccess()
        }
        // macOS may return without presenting a prompt on subsequent requests.
        // A request can also complete asynchronously. Recheck before navigating.
        if granted && isGranted { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
            if !self.isGranted { self.openSettings() }
        }
    }

    func openSettings() {
        if !NSWorkspace.shared.open(settingsURL) {
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension")!)
        }
    }
}
