import UniformTypeIdentifiers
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
    @Published var scale = 1.0
    @Published var tab = 0
}

struct Panel: View {
    @ObservedObject var engine: Engine
    @ObservedObject var ui: PanelState

    private var controlLabel: String {
        if #available(macOS 27.3, *) { return L("Accessibility") }
        if #available(macOS 27, *) { return L("Device Control and Data Access") }
        return L("Accessibility")
    }

    private func permission(_ input: Bool) -> some View {
        let allowed = input ? engine.listening : engine.control
        return HStack(spacing: 10) {
            Image(systemName: allowed ? "checkmark.circle.fill" : "lock.circle")
                .foregroundStyle(allowed ? Color.green : Color.secondary).font(.title2)
            VStack(alignment: .leading, spacing: 3) {
                Text(input ? L("Input Monitoring") : controlLabel).fontWeight(.medium)
                Text(input ? L("Read finger positions on your Magic Mouse") : L("Send zoom gestures to the active app"))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if allowed { Text(L("Allowed")).foregroundStyle(.secondary) }
            else {
                Button(L("Allow")) { engine.request(input) }.buttonStyle(.borderedProminent)
                Button(L("Settings")) { engine.settings(input) }
            }
        }.frame(height: 40)
    }

    private var test: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !engine.listening || !engine.control {
                VStack(alignment: .leading, spacing: 10) {
                    permission(true)
                    Divider()
                    permission(false)
                    Text(L("If you see no prompt, allow MagicZoom in System Settings, then quit and reopen it."))
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }.padding(14).background(.background, in: RoundedRectangle(cornerRadius: 13))
            }
            HStack {
                Label(engine.attached || engine.connected ? L("Magic Mouse connected") : L("Waiting for Magic Mouse"), systemImage: "computermouse")
                Spacer()
                if engine.connected {
                    Text(String(format: L("Touches %ld   ·   Pinches %ld"), engine.fingers, engine.gestures)).monospacedDigit()
                }
            }.foregroundStyle(.secondary)
            TestTarget(scale: $ui.scale)
                .frame(maxWidth: .infinity, minHeight: 104, maxHeight: 260)
                .clipShape(RoundedRectangle(cornerRadius: 13))
                .overlay(alignment: .topLeading) {
                    Text("\(Int((ui.scale * 100).rounded()))%").font(.system(.body, design: .rounded).weight(.semibold))
                        .monospacedDigit().padding(.horizontal, 10).padding(.vertical, 5)
                        .foregroundStyle(.white).background(.black.opacity(0.32), in: Capsule())
                        .padding(12).allowsHitTesting(false)
                }
            HStack {
                Text(L("Point at the image and pinch or spread two fingers.")).foregroundStyle(.secondary)
                Spacer()
                Button(L("Reset")) { ui.scale = 1 }
            }
            Divider()
            HStack {
                Text(L("Sensitivity"))
                Slider(value: $engine.sensitivity, in: 0.3...2.5, step: 0.1).accessibilityLabel(L("Sensitivity"))
                Text(String(format: "%.1f×", engine.sensitivity)).monospacedDigit().frame(width: 42)
                Button(L("Default")) { engine.sensitivity = 1 }
            }
        }
    }

    private var options: some View {
        VStack(alignment: .leading, spacing: 14) {
            Toggle(L("Suppress scrolling while pinching"), isOn: $engine.blockScroll)
            if engine.connected && engine.blockScroll && !engine.scrollReady {
                Text(L("Scroll suppression is unavailable. Pages may move as you zoom.")).foregroundStyle(.orange)
            }
            Toggle(L("Open at login"), isOn: Binding(get: { engine.login }, set: engine.toggleLogin))
            if !engine.notice.isEmpty { Text(engine.notice).foregroundStyle(.orange) }
            Divider()
            HStack {
                Text(L("Excluded apps")).font(.headline)
                Spacer()
                Button(L("Add App…")) {
                    let panel = NSOpenPanel()
                    panel.directoryURL = URL(fileURLWithPath: "/Applications")
                    panel.allowedContentTypes = [.applicationBundle]
                    guard panel.runModal() == .OK, let url = panel.url,
                          let id = Bundle(url: url)?.bundleIdentifier,
                          !engine.excluded.contains(id), id != Bundle.main.bundleIdentifier else { return }
                    engine.excluded.append(id)
                }
            }
            ScrollView {
                if engine.excluded.isEmpty {
                    Text(L("Zoom is enabled in all apps")).foregroundStyle(.secondary).padding(.vertical, 20)
                }
                ForEach(engine.excluded, id: \.self) { id in
                    HStack {
                        Text(id).lineLimit(1)
                        Spacer()
                        Button(L("Remove")) { engine.excluded.removeAll { $0 == id } }
                    }.padding(.vertical, 3)
                }
            }.frame(maxWidth: .infinity).padding(12).background(.background, in: RoundedRectangle(cornerRadius: 10))
            Text(L("Touch data stays on this Mac. MagicZoom never records gestures or connects to the internet."))
                .foregroundStyle(.secondary).font(.caption)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text("MagicZoom").font(.title2.bold())
                    HStack(spacing: 5) {
                        Circle().fill(engine.connected && !engine.disabledHere ? Color.green : Color.orange).frame(width: 7, height: 7)
                        Text(engine.status).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Toggle(L("Pinch to zoom"), isOn: $engine.enabled).toggleStyle(.switch)
            }
            Picker("", selection: $ui.tab) {
                Text(L("Test Zoom")).tag(0)
                Text(L("Preferences")).tag(1)
            }.labelsHidden().pickerStyle(.segmented)
            if ui.tab == 0 { test } else { options }
            Spacer(minLength: 0)
        }.padding(.horizontal, 24).padding(.top, 10).padding(.bottom, 16)
            .frame(width: 528, height: 592)
    }
}
