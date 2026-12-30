import Foundation

// Coordinates and tuning are carried over from GiveTex's original 360-unit game.
public struct Game {
    public static let width: Double = 360, padWidth: Double = 108, padHeight: Double = 20
    public static let jumpSpeed: Double = 640, gravity: Double = 2050, fixedStep = 1.0 / 120
    public enum Mode: Equatable { case title, playing, lost, result }
    public enum Kind: Equatable { case cushion, fan }
    public enum Reason: String, Equatable { case missed = "座布団をのがしました", cushion = "座布団にはじかれました", fan = "扇子にはじかれました" }
    public enum Event: Equatable { case jump, landed(perfect: Bool), dodged, milestone(Int), lost(Reason) }
    public struct Pad: Equatable { public var x: Double; public var color: Int }
    public struct Incoming: Equatable { public var kind: Kind; public var x, velocity: Double; public var color: Int; public var passed = false }
    public struct Notice: Equatable { public var text: String; public var life: Double; public var important: Bool }
    public private(set) var mode = Mode.title
    public private(set) var pads: [Pad] = []
    public private(set) var incoming: Incoming?
    public private(set) var y = 0.0, x = 0.0, vy = 0.0, vx = 0.0, rotation = 0.0, squash = 0.0, camera = 0.0, time = 0.0
    public private(set) var airborne = false, chain = 0, perfectCount = 0, dodgedCount = 0
    public private(set) var reason: Reason?, notice: Notice?
    private var wait = 0.7, buffer = 0.0, deathTime = 0.0, fans = 0, introducedFan = false
    private var rng: UInt64 = 1
    public var score: Int { pads.count }
    public var top: Double { Double(score) * Self.padHeight }
    public init() {}
    public mutating func start(seed: UInt64) { self = Game(); rng = max(1, seed); mode = .playing }
    private mutating func random() -> Double { rng = 2862933555777941757 &* rng &+ 3037000493; return Double(rng >> 11) / 9007199254740992.0 }
    public mutating func jump() -> [Event] {
        guard mode == .playing else { return [] }
        if airborne { buffer = 0.09; return [] }
        airborne = true; vy = Self.jumpSpeed; squash = -0.22; buffer = 0
        return [.jump]
    }
    private mutating func spawn() {
        let n = score; let side: Double = n == 0 ? 1 : (random() < 0.5 ? -1 : 1)
        let base = min(270, 165 + Double(n) * 3.2)
        let speed = min(290, base * (n < 4 ? 1 : 0.86 + random() * 0.3))
        if n >= 5 && (!introducedFan || (fans < 2 && random() < 0.24)) {
            if !introducedFan { say("扇子は、とびこえろ！") }
            introducedFan = true; fans += 1
            incoming = Incoming(kind: .fan, x: side * 214, velocity: -side * max(230, speed), color: 0)
        } else { fans = 0; incoming = Incoming(kind: .cushion, x: side * 240, velocity: -side * speed, color: n % 5) }
    }
    private mutating func say(_ text: String, important: Bool = false) { notice = Notice(text: text, life: important ? 1.5 : 1, important: important) }
    private mutating func land(_ pad: Incoming) -> [Event] {
        pads.append(Pad(x: pad.x, color: pad.color)); incoming = nil; y = top; vy = 0; airborne = false; squash = 0.34
        let mid = abs(pad.x) <= 11; chain = mid ? chain + 1 : 0; if mid { perfectCount += 1 }
        wait = max(0.16, 0.5 - Double(score) * 0.012) + (score > 8 ? random() * 0.35 : 0)
        var events: [Event] = [.landed(perfect: mid)]
        if score % 10 == 0 { say("\(score)枚！", important: true); events.append(.milestone(score)) }
        else if mid { say(chain > 1 ? "お見事 ×\(chain)" : "お見事！") }
        if buffer > 0 { events += jump() }
        return events
    }
    private mutating func end(_ object: Incoming, reason: Reason) -> [Event] {
        mode = .lost; self.reason = reason; deathTime = 0
        if reason != .missed { vx = object.velocity > 0 ? 190 : -190; vy = 430; airborne = true }
        return [.lost(reason)]
    }
    public mutating func step(height: Double = 640) -> [Event] {
        let dt = Self.fixedStep; time += dt; squash *= pow(0.0006, dt); buffer = max(0, buffer - dt)
        if var n = notice { n.life -= dt; notice = n.life > 0 ? n : nil }
        camera += (max(0, top - max(30, height * 0.12)) - camera) * min(1, dt * 6)
        guard mode != .title && mode != .result else { return [] }
        if mode == .lost {
            deathTime += dt; vy -= Self.gravity * (reason == .missed ? 1 : 0.6) * dt; y += vy * dt; x += vx * dt; rotation += vx * 0.03 * dt
            if reason == .missed && y <= top { y = top; vy = 0; airborne = false }
            if var p = incoming { p.x += p.velocity * dt; incoming = p }
            if deathTime >= 1 { mode = .result }
            return []
        }
        let base = top; if airborne { vy -= Self.gravity * dt; y += vy * dt }
        if var p = incoming {
            p.x += p.velocity * dt; incoming = p; let near = abs(p.x), feet = y - base
            if p.kind == .fan {
                if near < 28 && feet < 28 { return end(p, reason: .fan) }
                if !p.passed && p.x * p.velocity > 0 && near >= 28 { p.passed = true; incoming = p; dodgedCount += 1; say("ひらり！"); return [.dodged] }
                if p.passed && near > 214 { incoming = nil; wait = 0.2 }
            } else {
                if airborne && vy <= 0 && near < 63 && feet <= 20 && feet >= 5 { return land(p) }
                if near < 70 && feet < 11 && p.x * p.velocity < 0 { return end(p, reason: .cushion) }
                if p.x * p.velocity > 0 && near >= 63 { return end(p, reason: .missed) }
            }
        } else { wait -= dt; if wait <= 0 { spawn() } }
        if airborne && y <= base { y = base; vy = 0; airborne = false; squash = 0.2; if buffer > 0 { return jump() } }
        return []
    }
    public static let ranks: [(Int, String)] = [(0,"見習い"),(5,"前座"),(10,"二ツ目"),(20,"真打"),(35,"名人"),(50,"生ける伝説"),(80,"雲の上の人"),(120,"宇宙一の噺家"),(200,"極楽の人気者"),(300,"落語の神様")]
    public static let zones: [(Int, String)] = [(0,"寄席"),(30,"青空"),(50,"夕焼け"),(80,"夜空"),(120,"宇宙"),(160,"天の川"),(200,"極楽"),(250,"黄金の空"),(300,"天の高座")]
    public static func rank(_ n: Int) -> String { ranks.last(where: {$0.0 <= n})?.1 ?? "見習い" }
    public static func zone(_ n: Int) -> String { zones.last(where: {$0.0 <= n})?.1 ?? "寄席" }
}
