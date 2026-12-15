import AppKit

func sample(_ separation: Double, _ tick: Int, center: Double = 25, y: Double = 40, count: Int32 = 2) -> MouseFrame {
    MouseFrame(count: count, a: Finger(id: 11, x: Float((center-separation/2)/51.52), y: Float(y/90.56)),
               b: Finger(id: 22, x: Float((center+separation/2)/51.52), y: Float(y/90.56)), time: Double(tick)/100)
}
func drive(_ frames: [MouseFrame], gain: Double = 1) -> [Pinch.Output] {
    var recognizer = Pinch()
    return frames.flatMap { recognizer.update($0, sensitivity: gain) }
}
func changes(_ stream: [Pinch.Output]) -> [Double] {
    stream.compactMap { if case .change(let value) = $0 { return value }; return nil }
}
var checks = 0
func check(_ ok: Bool, _ name: String) {
    precondition(ok, name)
    checks += 1
    print("PASS", name)
}

let open = (0...20).map { sample(15 + Double($0) / 2, $0) }
let close = (21...44).map { sample(25 - Double($0 - 20) / 2, $0) }
let lift = sample(0, 45, count: 0)
let series = drive(open + close + [lift, lift])
check(series.first == .begin && series.last == .end && series.filter{$0 == .begin || $0 == .end}.count == 2, "one begin/end even across reversal")
check(changes(series).first! > 0 && changes(series).last! < 0, "spread and reverse")
check(changes(drive(close)).allSatisfy { $0 < 0 } && !changes(drive(close)).isEmpty, "pinch in")
check(changes(drive(open, gain: 2)).last! > changes(drive(open)).last!, "sensitivity")
check(drive((0...30).map { sample(20 + sin(Double($0)) * 0.45, $0) }).isEmpty, "jitter")
check(drive((0...30).map { sample(20, $0, y: 30+Double($0)) }).isEmpty, "parallel swipe")
check(drive((0...25).map { sample(20 + Double($0)/2, $0, center: 20 + Double($0)/4) }).isEmpty, "one resting finger")
check(drive((0...25).map { sample(20, $0, count: 1) }).isEmpty, "one finger")
check(drive(open + [sample(24, 21, count: 3)]).last == .end, "third finger cancels")
check(drive(open + [sample(24, 72)]).last == .end, "long gap")
check(drive(open + [sample(42, 21)]).last == .end, "implausible jump")
var swapped = sample(26, 21)
(swapped.a, swapped.b) = (swapped.b, swapped.a)
check(drive(open + [swapped]).last != .end, "contact reordering")
swapped.b.id = 80
check(drive(open + [swapped]).last == .end, "different finger")
check(drive(open + [sample(.nan, 21)]).last == .end, "bad coordinates")
check(changes(drive((0...400).map { sample(18 + Double($0)/100, $0) })).count > 20, "slow movement accumulates")
for (phase, delta, expected): (Int32, Double, NSEvent.Phase) in [(1,0,.began), (2,0.00625,.changed), (2,-0.017,.changed), (4,0,.ended)] {
    let anchor = CGPoint(x: 121, y: 256)
    let cg = makeMagnification(phase, delta, anchor)!
    let event = NSEvent(cgEvent: cg)!
    check(event.type == .magnify && event.phase == expected && cg.location == anchor &&
          abs(event.magnification - delta) < 1e-6, "AppKit event phase \(phase) delta \(delta)")
}
print("Magic Mouse in IORegistry: \(mouseAttached())")

check(ZoomPermission.input.settingsURL.query == "Privacy_ListenEvent", "input monitoring settings route")
check(ZoomPermission.control.settingsURL.query == "Privacy_Accessibility", "device control settings route")

func table(_ language: String, _ file: String) -> [String: String] {
    NSDictionary(contentsOfFile: "Resources/\(language).lproj/\(file).strings") as! [String: String]
}
for file in ["Localizable", "InfoPlist"] {
    let en = table("en", file)
    let zh = table("zh-Hans", file)
    check(!en.isEmpty && en.keys == zh.keys && zh.values.allSatisfy { !$0.isEmpty }, "\(file) language parity")
    for key in en.keys {
        precondition(en[key]!.components(separatedBy: "%ld").count == zh[key]!.components(separatedBy: "%ld").count)
    }
}
let localized = table("en", "Localizable")
let lookup = try! NSRegularExpression(pattern: #"\bL\("([^"]+)"\)"#)
for file in try! FileManager.default.contentsOfDirectory(atPath: "Sources") where file.hasSuffix(".swift") {
    let source = try! String(contentsOfFile: "Sources/" + file, encoding: .utf8) as NSString
    for hit in lookup.matches(in: source as String, range: NSRange(location: 0, length: source.length)) {
        let key = source.substring(with: hit.range(at: 1))
        precondition(localized[key] == key, "Missing string: " + key)
    }
}
print("\(checks) checks passed. Verified \(localized.count) interface strings.")
