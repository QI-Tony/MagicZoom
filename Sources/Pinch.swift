import Foundation

struct Pinch {
    enum Output: Equatable {
        case begin, change(Double), end
    }
    private struct Pair {
        let ids: [Int32]
        let a, b: CGPoint
        var distance: Double { hypot(b.x - a.x, b.y - a.y) }

        init?(_ frame: MouseFrame) {
            guard frame.count == 2 else { return nil }
            let l = frame.a, r = frame.b
            let (p, q) = l.id < r.id ? (l, r) : (r, l)
            // Magic Mouse sensor area is about 51.5 x 90.6 mm.
            func point(_ f: Finger) -> CGPoint {
                CGPoint(x: Double(f.x) * 51.52, y: Double(f.y) * 90.56)
            }
            ids = [p.id, q.id]
            a = point(p)
            b = point(q)
            guard p.id != q.id, distance.isFinite, distance > 3, distance < 110 else { return nil }
        }
    }

    private var start: Pair?
    private var previous: Pair?
    private var lastTime: Double = 0
    private var filtered = 0.0
    private var sent = 0.0
    private(set) var active = false

    mutating func finish() -> [Output] {
        let running = active
        self = Pinch()
        return running ? [.end] : []
    }

    mutating func update(_ frame: MouseFrame, sensitivity: Double) -> [Output] {
        guard let pair = Pair(frame) else { return finish() }
        defer { previous = pair; lastTime = frame.time }
        guard let origin = start, let last = previous, origin.ids == pair.ids,
              frame.time >= lastTime, frame.time - lastTime < 0.35,
              abs(last.distance - pair.distance) < 12 else {
            let result = finish()
            start = pair
            return result
        }
        let began = !active
        if !active {
            let spread = pair.distance - origin.distance
            let dx = (pair.a.x - origin.a.x + pair.b.x - origin.b.x) / 2
            let dy = (pair.a.y - origin.a.y + pair.b.y - origin.b.y) / 2
            let drift = hypot(dx, dy)
            // Parallel swipes or one resting finger should not become zooms.
            if drift > 3 && drift * 2.3 > abs(spread) {
                start = pair
                return []
            }
            guard abs(spread) >= 1.25, abs(spread) > 2.3 * drift else { return [] }
            active = true
            filtered = pair.distance
            sent = origin.distance + (spread > 0 ? 1 : -1)
        } else {
            // Smooth distance, not signed increments, so slow changes accumulate.
            let weight = 1 - exp(-max(0.004, frame.time - lastTime) / 0.014)
            filtered += weight * (pair.distance - filtered)
        }
        let delta = filtered - sent
        var events: [Output] = began ? [.begin] : []
        if abs(delta) >= 0.055 {
            let logScale = min(0.16, max(-0.16, delta * 0.047 * sensitivity))
            events.append(.change(expm1(logScale)))
            sent = filtered
        }
        return events
    }
}
