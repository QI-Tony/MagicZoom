import SwiftUI
import AppKit

// Draw an interactive target. Its only zoom input is a delivered AppKit event,
// independent of the recognizer, so the readout tests the complete event path.
private final class TargetView: NSView {
    var scale = 1.0 { didSet { needsDisplay = true } }
    var offset = CGPoint.zero
    var changed: ((Double) -> Void)?
    override func magnify(with event: NSEvent) {
        let next = min(5.0, max(0.4, scale * (1 + event.magnification)))
        let p = convert(event.locationInWindow, from: nil)
        let ratio = next / scale
        offset.x = (offset.x - p.x + bounds.midX) * ratio + p.x - bounds.midX
        offset.y = (offset.y - p.y + bounds.midY) * ratio + p.y - bounds.midY
        scale = next
        changed?(next)
    }
    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let w = bounds.width, h = bounds.height
        let dark = NSColor(srgbRed: 0.04, green: 0.12, blue: 0.20, alpha: 1)
        dark.setFill()
        bounds.fill()
        ctx.translateBy(x: w/2 + offset.x, y: h/2 + offset.y)
        ctx.scaleBy(x: scale, y: scale)
        ctx.translateBy(x: -w/2, y: -h/2)
        ctx.clip(to: bounds)
        let sky = NSGradient(colors: [
            NSColor(srgbRed: 0.99, green: 0.66, blue: 0.46, alpha: 1),
            NSColor(srgbRed: 0.45, green: 0.57, blue: 0.78, alpha: 1),
            NSColor(srgbRed: 0.12, green: 0.24, blue: 0.46, alpha: 1)])
        sky?.draw(in: bounds, angle: 90)
        NSColor(srgbRed: 1, green: 0.9, blue: 0.69, alpha: 1).setFill()
        ctx.fillEllipse(in: CGRect(x: w * 0.61 - 16, y: h * 0.62 - 16, width: 32, height: 32))
        for layer in 0..<4 {
            let t = Double(layer)
            let mountain = NSBezierPath()
            mountain.move(to: .zero)
            for x in 0...Int(w)+1 {
                let d = Double(x)
                let ridge = 0.48 - t * 0.106 + 0.095 * sin(d * 0.021 + t * 2)
                let detail = 0.052 * cos(d * 0.051 - t) + 0.015 * sin(d * 0.14 + t) + 0.006 * sin(d * 0.56)
                mountain.line(to: CGPoint(x: d, y: h * (ridge + detail)))
            }
            mountain.line(to: CGPoint(x: w, y: 0))
            mountain.close()
            NSColor(srgbRed: 0.25 - t * 0.073, green: 0.36 - t * 0.073, blue: 0.55 - t * 0.104, alpha: 1).setFill()
            mountain.fill()
        }
    }
}

private struct TestTarget: NSViewRepresentable {
    @Binding var scale: Double
    func makeNSView(context: Context) -> TargetView {
        let view = TargetView()
        view.changed = { scale = $0 }
        return view
    }
    func updateNSView(_ view: TargetView, context: Context) {
        if scale == 1 && (view.scale != 1 || view.offset != .zero) {
            view.scale = 1
            view.offset = .zero
        }
    }
}

final class PanelState: ObservableObject {
    enum Page { case main, test, preferences }
    @Published var page = Page.main {
        didSet { if page != .test { scale = 1 } }
    }
    @Published var scale = 1.0
}

private struct MenuRow: View {
    let title: String
    let symbol: String
    var navigates = true
    let action: () -> Void
    private typealias HoverState = SwiftUI.State<Bool>
    @HoverState private var hovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol).frame(width: 18)
                Text(title)
                Spacer()
                if navigates {
                    Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 9).frame(height: 32)
            .contentShape(Rectangle())
        }.buttonStyle(.plain)
            .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary).opacity(hovered ? 1 : 0))
            .onHover { hovered = $0 }
    }
}

struct Panel: View {
    @ObservedObject var engine: Engine
    @ObservedObject var ui: PanelState
    let addApp: () -> Void
    let requestPermission: (ZoomPermission) -> Void

    private var controlLabel: String {
        if #available(macOS 27.3, *) { return L("Accessibility") }
        if #available(macOS 27, *) { return L("Device Control and Data Access") }
        return L("Accessibility")
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "plus.magnifyingglass")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(engine.enabled ? Color.accentColor : Color.secondary, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("MagicZoom").font(.headline)
                Text(engine.status).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Toggle(L("Pinch to zoom"), isOn: $engine.enabled).labelsHidden().toggleStyle(.switch)
                .accessibilityLabel(L("Pinch to zoom"))
        }.padding(.horizontal, 8).padding(.vertical, 6)
    }

    private func permission(_ access: ZoomPermission) -> some View {
        let input = access == .input
        let allowed = input ? engine.listening : engine.control
        return HStack(spacing: 6) {
            Text(input ? L("Input Monitoring") : controlLabel)
                .font(.subheadline).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 3)
            if allowed {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    .accessibilityLabel(L("Allowed"))
            } else {
                Button(L("Allow")) { requestPermission(access) }
                    .buttonStyle(.borderedProminent).fixedSize()
                Button { access.openSettings() } label: {
                    Image(systemName: "gearshape")
                }.accessibilityLabel(L("Settings")).help(L("Settings"))
            }
        }
        .help(input ? L("Read finger positions on your Magic Mouse") : L("Send zoom gestures to the active app"))
    }

    private var home: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            Divider()
            if !engine.listening || !engine.control {
                VStack(alignment: .leading, spacing: 8) {
                    permission(.input)
                    permission(.control)
                    Text(L("Enable MagicZoom in Settings. If missing, drag this app from Finder into the list. Then quit and reopen MagicZoom."))
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    Button {
                        NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
                    } label: {
                        Label(L("Show in Finder"), systemImage: "folder")
                    }.buttonStyle(.link)
                }.padding(.horizontal, 8)
                Divider()
            }
            VStack(spacing: 5) {
                HStack {
                    Text(L("Sensitivity")).fontWeight(.medium)
                    Spacer()
                    Text(String(format: "%.1f×", engine.sensitivity)).monospacedDigit().foregroundStyle(.secondary)
                    Button(L("Default")) { engine.sensitivity = 1 }.controlSize(.small)
                        .disabled(abs(engine.sensitivity - 1) < 0.001)
                }
                Slider(value: $engine.sensitivity, in: 0.3...2.5, step: 0.1)
                    .controlSize(.regular).accessibilityLabel(L("Sensitivity"))
            }.padding(.horizontal, 8)
            Divider()
            VStack(spacing: 1) {
                MenuRow(title: L("Test Zoom"), symbol: "hand.pinch") { ui.page = .test }
                MenuRow(title: L("Preferences"), symbol: "gearshape") { ui.page = .preferences }
            }
            Divider()
            MenuRow(title: L("Quit MagicZoom"), symbol: "power", navigates: false) { NSApp.terminate(nil) }
                .keyboardShortcut("q")
        }
    }

    private func backBar(_ title: String) -> some View {
        HStack {
            Button { ui.page = .main } label: {
                Image(systemName: "chevron.left").fontWeight(.semibold).frame(width: 14, height: 16)
            }
            .accessibilityLabel(L("Back")).help(L("Back"))
            Text(title).font(.headline)
            Spacer()
        }.padding(.horizontal, 6).padding(.vertical, 4)
    }

    private var test: some View {
        VStack(alignment: .leading, spacing: 12) {
            backBar(L("Test Zoom"))
            Divider()
            Label(engine.attached || engine.connected ? L("Magic Mouse connected") : L("Waiting for Magic Mouse"),
                  systemImage: "computermouse")
            TestTarget(scale: $ui.scale)
                .frame(maxWidth: .infinity).frame(height: 138)
                .clipShape(RoundedRectangle(cornerRadius: 11))
                .overlay(alignment: .topLeading) {
                    Text("\(Int((ui.scale * 100).rounded()))%").font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .monospacedDigit().padding(.horizontal, 8).padding(.vertical, 4)
                        .foregroundStyle(.white).background(.black.opacity(0.32), in: Capsule())
                        .padding(9).allowsHitTesting(false)
                }
            HStack {
                if engine.connected {
                    Text(String(format: L("Touches %ld   ·   Pinches %ld"), engine.fingers, engine.gestures)).monospacedDigit()
                } else {
                    Text(engine.status)
                }
                Spacer()
                Button(L("Reset")) { ui.scale = 1 }
            }
            Text(L("Point at the image and pinch or spread two fingers."))
                .font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }.padding(.horizontal, 5).padding(.bottom, 6)
    }

    private var options: some View {
        VStack(alignment: .leading, spacing: 12) {
            backBar(L("Preferences"))
            Divider()
            Toggle(L("Suppress scrolling while pinching"), isOn: $engine.blockScroll)
            if engine.connected && engine.blockScroll && !engine.scrollReady {
                Text(L("Scroll suppression is unavailable. Pages may move as you zoom."))
                    .font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
            }
            Toggle(L("Open at login"), isOn: Binding(get: { engine.login }, set: engine.toggleLogin))
            if !engine.notice.isEmpty { Text(engine.notice).foregroundStyle(.orange) }
            Divider()
            HStack {
                Text(L("Excluded apps")).font(.headline)
                Spacer()
                Button(L("Add App…"), action: addApp)
            }
            if engine.excluded.isEmpty {
                Text(L("Zoom is enabled in all apps")).foregroundStyle(.secondary)
            } else {
                ScrollView {
                    ForEach(engine.excluded, id: \.self) { id in
                        HStack {
                            Text(id).lineLimit(1).truncationMode(.middle).help(id)
                            Spacer()
                            Button(L("Remove")) { engine.excluded.removeAll { $0 == id } }
                        }.padding(.vertical, 2)
                    }
                }.frame(height: min(120, CGFloat(engine.excluded.count) * 32))
            }
            Divider()
            Text(L("Touch data stays on this Mac. MagicZoom never records gestures or connects to the internet."))
                .foregroundStyle(.secondary).font(.caption).fixedSize(horizontal: false, vertical: true)
        }.toggleStyle(.switch).padding(.horizontal, 5).padding(.bottom, 6)
    }

    var body: some View {
        Group {
            switch ui.page {
            case .main: home
            case .test: test
            case .preferences: options
            }
        }
        .controlSize(.small)
        .padding(12)
        .frame(width: 324)
        .fixedSize(horizontal: false, vertical: true)
    }
}
