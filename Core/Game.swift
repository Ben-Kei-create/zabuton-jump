import Foundation

// The same one-touch game, with authored difficulty bands and shared rendering / collision sizes.
public struct Game {
    public static let width: Double = 360, padWidth: Double = 108, padHeight: Double = 20
    public static let jumpSpeed: Double = 640, gravity: Double = 2050, fixedStep = 1.0 / 120
    public static let fanRadius: Double = 25, fanClearance: Double = 46
    public enum Mode: Equatable { case title, playing, lost, result }
    public enum Kind: Equatable { case cushion, fan }
    public enum Reason: String, Equatable { case missed = "座布団をのがしました", cushion = "座布団にはじかれました", fan = "扇子にはじかれました" }
    public enum Event: Equatable { case jump, landed(perfect: Bool), dodged, milestone(Int), practiceRetry, lost(Reason) }
    public struct Pad: Equatable { public var x: Double; public var color: Int; public var width: Double }
    public struct Incoming: Equatable { public var kind: Kind; public var x, velocity: Double; public var color: Int; public var width: Double; public var passed = false }
    public enum LandingTiming: Equatable {
        case perfect, early, late
        public static func at(x:Double, velocity:Double)->Self {
            if abs(x)<=11 { return .perfect }
            return x*velocity<0 ? .early : .late
        }
        public var hint:String {
            switch self {
            case .perfect: return "お見事！"
            case .early: return "着地成功 · 次は少し遅く"
            case .late: return "着地成功 · 次は少し早く"
            }
        }
    }
    public struct Notice: Equatable { public var text: String; public var life: Double; public var important: Bool }
    public struct Level: Equatable {
        public let name: String, speed: Double, width: Double, rest: Double, fans: Int
        public static func at(_ n: Int) -> Level {
            let score = max(0,n)
            switch score {
            case 0..<3: return Level(name:"基本", speed:140+Double(score)*8, width:124, rest:0.68, fans:0)
            case 3..<10: return Level(name:"左右と扇子", speed:166+Double(score-3)*4, width:118, rest:0.50, fans:score == 5 || score == 8 ? 1 : 0)
            case 10..<20: return Level(name:"速度を読む", speed:190+Double(score-10)*2 + Double([0,-10,8,0][score%4]), width:112, rest:0.42, fans:[13,18].contains(score) ? 1 : 0)
            case 20..<30: return Level(name:"リズム", speed:210+Double(score-20)*2 + Double([0,10,-12,5][score%4]), width:108, rest:score%5==0 ? 0.72 : 0.32, fans:score%5==3 ? 1 : 0)
            case 30..<50: return Level(name:"幅と速度", speed:230+Double(score-30)*1.5 + Double([0,-14,12,5][score%4]), width:score%3==0 ? 96 : 108, rest:score%5==0 ? 0.63 : 0.30, fans:score%5==2 || score%10==7 ? 1 : 0)
            default:
                let speed = min(320, 260+Double(score-50)*0.22 + Double([0,12,-15,5][score%4]))
                let size = max(88,100-Double(min(100,score-50))*0.12)
                let fans = score%12==10 ? 2 : (score%4==2 || score%6==1 ? 1 : 0)
                return Level(name:"名人の一席", speed:speed, width:score%3==0 ? size : min(110,size+10), rest:score%6==0 ? 0.64 : 0.27, fans:fans)
            }
        }
    }
    public private(set) var mode = Mode.title
    public private(set) var pads: [Pad] = []
    public private(set) var incoming: Incoming?
    public private(set) var y = 0.0, x = 0.0, vy = 0.0, vx = 0.0, rotation = 0.0, squash = 0.0, camera = 0.0, time = 0.0
    public private(set) var airborne = false, chain = 0, bestChain = 0, perfectCount = 0, dodgedCount = 0
    public private(set) var reason: Reason?, notice: Notice?
    public private(set) var coaching = false, failureHint = ""
    private var wait = 0.7, buffer = 0.0, deathTime = 0.0, fans = 0, attemptedJump = false
    private var rng: UInt64 = 1
    private var dailyPattern = false
    public var score: Int { pads.count }
    public var top: Double { Double(score) * Self.padHeight }
    public var level: Level { Level.at(score) }
    public var isPracticing: Bool { coaching && score < 3 }
    public var fanWarning: Bool { incoming.map { $0.kind == .fan && !$0.passed } ?? (fans < level.fans) }
    public var nextRank: (Int,String)? { Self.ranks.first(where: {$0.0 > score}) }
    // Training timing cue only: show the optimal press window before the target reaches the center.
    public var timingReady: Bool {
        guard isPracticing, let p = incoming, !airborne else { return false }
        let untilCenter = -p.x / p.velocity
        return untilCenter >= 0.46 && untilCenter <= 0.79
    }
    public init() {}
    public mutating func start(seed: UInt64, guided: Bool = false, daily:Bool = false) {
        self = Game(); rng = max(1, seed); mode = .playing; coaching = guided; dailyPattern=daily
    }
    private mutating func random() -> Double { rng = 2862933555777941757 &* rng &+ 3037000493; return Double(rng >> 11) / 9007199254740992.0 }
    public mutating func jump() -> [Event] {
        guard mode == .playing else { return [] }
        if airborne { buffer = 0.09; return [] }
        if incoming != nil { attemptedJump = true }
        airborne = true; vy = Self.jumpSpeed; squash = -0.22; buffer = 0
        return [.jump]
    }
    private mutating func spawn() {
        let n = score, tuning = level
        let side: Double = dailyPattern ? (random() < 0.5 ? -1 : 1) : (n < 3 ? 1 : (n < 20 ? (n%2==0 ? 1 : -1) : (random() < 0.5 ? -1 : 1)))
        let fan = fans < tuning.fans
        let speed = fan ? max(235,min(320,tuning.speed+32)) : tuning.speed
        // The wide first blocks are intentionally slower and the entry distance is fixed.
        incoming = Incoming(kind:fan ? .fan : .cushion, x:side*(fan ? 214 : 240), velocity:-side*speed, color:fan ? 0 : n%5, width:fan ? Self.fanRadius*2 : tuning.width)
        if fan { fans += 1 }
        attemptedJump = airborne
    }
    private mutating func say(_ text: String, important: Bool = false) { notice = Notice(text:text, life:important ? 1.45 : 0.85, important:important) }
    private mutating func land(_ pad: Incoming) -> [Event] {
        pads.append(Pad(x:pad.x,color:pad.color,width:pad.width)); incoming=nil; y=top; vy=0; airborne=false; squash=0.34; fans=0
        let timing=LandingTiming.at(x:pad.x,velocity:pad.velocity)
        let mid=timing == .perfect
        chain=mid ? chain+1 : 0
        bestChain=max(bestChain,chain)
        if mid { perfectCount += 1 }
        wait=max(level.rest,level.fans>0 ? 0.75 : 0)
        var events:[Event]=[.landed(perfect:mid)]
        if coaching && score==3 { say("練習完了！",important:true) }
        else if Self.ranks.contains(where:{$0.0==score}) { say("昇段・"+Self.rank(score),important:true); events.append(.milestone(score)) }
        else if score%10==0 { say("\(score)枚！",important:true); events.append(.milestone(score)) }
        else if mid { say(chain>1 ? "お見事 ×\(chain)" : timing.hint) }
        else { say(timing.hint) }
        if buffer>0 && !isPracticing { events += jump() }
        return events
    }
    private mutating func end(_ object: Incoming, reason: Reason) -> [Event] {
        let approaching=object.x*object.velocity<0
        let hint: String
        if reason == .fan { hint = !attemptedJump ? "扇子が近づいたらジャンプ" : (vy > 0 ? "もう少し早く跳ぼう" : "もう少し遅く跳ぼう") }
        else if !attemptedJump { hint="もう少し早く跳ぼう" }
        else if reason == .cushion && approaching { hint=airborne && vy>0 ? "もう少し早く跳ぼう" : "もう少し遅く跳ぼう" }
        else { hint="座布団が中央に来る少し前に跳ぼう" }
        failureHint=hint
        if isPracticing {
            incoming=nil; airborne=false; y=top; vy=0; buffer=0; wait=0.70; chain=0; squash=0
            say(hint,important:true)
            return [.practiceRetry]
        }
        mode = .lost; self.reason=reason; deathTime=0
        if reason != .missed { vx=object.velocity>0 ? 190 : -190; vy=430; airborne=true }
        return [.lost(reason)]
    }
    public mutating func step(height: Double = 640) -> [Event] {
        let dt=Self.fixedStep; time+=dt; squash*=pow(0.0006,dt); buffer=max(0,buffer-dt)
        if var n=notice { n.life-=dt; notice=n.life>0 ? n : nil }
        camera+=(max(0,top-max(30,height*0.12))-camera)*min(1,dt*6)
        guard mode != .title && mode != .result else { return [] }
        if mode == .lost {
            deathTime+=dt; vy-=Self.gravity*(reason == .missed ? 1 : 0.6)*dt; y+=vy*dt; x+=vx*dt; rotation+=vx*0.03*dt
            if reason == .missed && y<=top {y=top;vy=0;airborne=false}
            if var p=incoming {p.x+=p.velocity*dt;incoming=p}
            if deathTime>=0.48 {mode = .result}
            return []
        }
        let base=top, oldFeet=y-base
        if airborne {vy-=Self.gravity*dt;y+=vy*dt}
        if var p=incoming {
            let oldX=p.x
            p.x+=p.velocity*dt;incoming=p
            let near=abs(p.x), feet=y-base
            if p.kind == .fan {
                if near<Self.fanRadius && feet<Self.fanClearance { return end(p,reason:.fan) }
                if !p.passed && p.x*p.velocity>0 && near>=Self.fanRadius {p.passed=true;incoming=p;dodgedCount+=1;say("ひらり！");return [.dodged]}
                if p.passed && near>214 {incoming=nil;wait=fans<level.fans ? 0.55 : 0.34}
            } else {
                // Land only while crossing the actual top face, not after falling through it.
                // Both foot centers fit inside; adjacent pads always overlap by >= 24 points.
                let edge=p.width/2-12
                if airborne && vy<=0 && oldFeet>=Self.padHeight && feet<=Self.padHeight {
                    let fraction=(oldFeet-Self.padHeight)/max(0.0001,oldFeet-feet)
                    let landingX=oldX+(p.x-oldX)*fraction
                    if abs(landingX)<=edge {p.x=landingX;return land(p)}
                }
                if near<p.width/2+12 && feet<11 && p.x*p.velocity<0 {return end(p,reason:.cushion)}
                if p.x*p.velocity>0 && near>=p.width/2+12 {return end(p,reason:.missed)}
            }
        } else {wait-=dt;if wait<=0 {spawn()}}
        if airborne && y<=base {y=base;vy=0;airborne=false;squash=0.2;if buffer>0 {return jump()}}
        return []
    }
    public static let ranks: [(Int, String)] = [(0,"見習い"),(5,"前座"),(10,"二ツ目"),(20,"真打"),(35,"名人"),(50,"生ける伝説"),(80,"雲の上の人"),(120,"宇宙一の噺家"),(200,"極楽の人気者"),(300,"落語の神様")]
    public static let zones: [(Int, String)] = [(0,"寄席"),(30,"青空"),(50,"夕焼け"),(80,"夜空"),(120,"宇宙"),(160,"天の川"),(200,"極楽"),(250,"黄金の空"),(300,"天の高座")]
    public static func rank(_ n: Int) -> String { ranks.last(where: {$0.0 <= n})?.1 ?? "見習い" }
    public static func zone(_ n: Int) -> String { zones.last(where: {$0.0 <= n})?.1 ?? "寄席" }
}

// Snapshot the prior record once per run. The goal must not move while playing.
public struct RecordChase: Equatable {
    public let previousBest:Int
    public init(previousBest:Int) { self.previousBest=max(0,previousBest) }
    public func remaining(score:Int)->Int? {
        guard previousBest>0,previousBest<Int.max,score<=previousBest else{return nil}
        return previousBest-max(0,score)+1
    }
    public func crosses(score:Int)->Bool {
        previousBest>0 && score>previousBest && score-previousBest==1
    }
}

// Stable calendar and seed, independent of locale and Swift's randomized Hasher.
public struct DailyCourse: Equatable, Codable {
    public let day: String
    public var seed: UInt64 {
        day.utf8.reduce(14695981039346656037) { ($0 ^ UInt64($1)) &* 1099511628211 }
    }
    public static func at(_ date: Date = Date()) -> DailyCourse {
        var calendar=Calendar(identifier:.gregorian)
        calendar.timeZone=TimeZone(secondsFromGMT:9*3600)!
        let c=calendar.dateComponents([.year,.month,.day],from:date)
        return DailyCourse(day:String(format:"%04d-%02d-%02d",c.year!,c.month!,c.day!))
    }
    public init(day:String) { self.day=day }
}

public struct RunReplay: Codable, Equatable {
    public static let version=1
    public static let maxTicks=864_000
    public static let maxInputs=20_000
    public let format:Int
    public let seed:UInt64
    public let guided:Bool
    public let day:String?
    public let jumps:[Int]
    public let endTick:Int
    public let score:Int
    public init(seed:UInt64,guided:Bool,day:String?,jumps:[Int],endTick:Int,score:Int) {
        format=Self.version;self.seed=seed;self.guided=guided;self.day=day;self.jumps=jumps;self.endTick=endTick;self.score=score
    }
    public var valid:Bool {
        format==Self.version && (1...Self.maxTicks).contains(endTick) && score>=0 &&
        jumps.count<=Self.maxInputs && jumps.allSatisfy{(0..<endTick).contains($0)} &&
        zip(jumps,jumps.dropFirst()).allSatisfy{$0.0<=$0.1}
    }
}

// The recorded tap is applied BEFORE its simulation tick, including buffered
// airborne taps. No wall-clock timing or rendering size affects game rules.
public struct ReplayCursor {
    public let replay:RunReplay
    public private(set) var tick=0
    private var nextInput=0
    public init?(_ replay:RunReplay) {
        guard replay.valid else{return nil}
        self.replay=replay
    }
    public mutating func advance(_ game:inout Game,height:Double=640)->[Game.Event] {
        guard tick<replay.endTick, game.mode != .result else{return []}
        var events:[Game.Event]=[]
        while nextInput<replay.jumps.count && replay.jumps[nextInput]==tick {
            events += game.jump();nextInput+=1
        }
        events += game.step(height:height);tick+=1
        return events
    }
    public var finished:Bool { tick>=replay.endTick }
}
