import SwiftUI
import UIKit
import AVFoundation
import QuartzCore

@MainActor final class Session: ObservableObject {
    @Published private(set) var game = Game()
    @Published private(set) var best = UserDefaults.standard.integer(forKey: "zabuton.best.v1")
    @Published private(set) var isPaused = false
    @Published var sound = UserDefaults.standard.object(forKey: "zabuton.sound") as? Bool ?? true {
        didSet { UserDefaults.standard.set(sound, forKey: "zabuton.sound") }
    }
    @Published var haptics = UserDefaults.standard.object(forKey: "zabuton.haptics") as? Bool ?? true {
        didSet { UserDefaults.standard.set(haptics, forKey: "zabuton.haptics") }
    }
    @Published private(set) var record = false
    @Published private(set) var bestChain = UserDefaults.standard.integer(forKey: "zabuton.best.chain")
    @Published private(set) var dailyCourse = DailyCourse.at()
    @Published private(set) var activeDay: DailyCourse?
    @Published private(set) var dailyBest = 0
    @Published private(set) var lastReplay: RunReplay?
    @Published private(set) var watchingReplay = false
    @Published private(set) var replayMismatch = false
    private var dailyRecords:[String:Int] = UserDefaults.standard.dictionary(forKey:"zabuton.daily.records")?.compactMapValues{$0 as? Int} ?? [:]
    private var activeSeed: UInt64=1, ticks=0, taps:[Int]=[]
    private var cursor:ReplayCursor?
    private var replayOverflow=false
    private var recordChase=RecordChase(previousBest:0)
    private var recordFlashUntil=0.0
    var logicalHeight = 640.0
    init() {
        refreshDaily()
        if let data=UserDefaults.standard.data(forKey:"zabuton.replay.last"),data.count<1_000_000,
           let decoded=try? JSONDecoder().decode(RunReplay.self,from:data), decoded.valid {
            lastReplay=decoded
        }
    }
    func refreshDaily() {
        dailyCourse=DailyCourse.at()
        dailyBest=dailyRecords[dailyCourse.day] ?? 0
    }
    var displayedBest:Int { activeDay.map{dailyRecords[$0.day] ?? 0} ?? best }
    var recordRemaining:Int? {
        guard !watchingReplay else{return nil}
        return recordChase.remaining(score:game.score)
    }
    var celebratingRecord:Bool { !watchingReplay && game.time<recordFlashUntil }
    func daily() { refreshDaily(); start(practice:false,day:dailyCourse) }
    func retry() {
        if let day=activeDay {start(practice:false,day:day)}
        else {begin()}
    }
    func replay() {
        guard let replay=lastReplay,let playback=ReplayCursor(replay) else{return}
        start(practice:replay.guided,day:replay.day.map{DailyCourse(day:$0)},seed:replay.seed)
        watchingReplay=true;cursor=playback
    }
    private var link: CADisplayLink?, previous: CFTimeInterval = 0, accumulated = 0.0
    private let fx = Effects()
    func activate() {
        guard link == nil else { return }
        let display = CADisplayLink(target:self,selector:#selector(frame(_:)))
        display.preferredFramesPerSecond = 60; display.add(to:.main,forMode:.common); link=display
    }
    func deactivate() { link?.invalidate();link=nil;previous=0;accumulated=0 }
    func begin() { start(practice: !UserDefaults.standard.bool(forKey: "zabuton.coaching.complete")) }
    func practice() { start(practice: true) }
    private func start(practice: Bool,day:DailyCourse?=nil,seed:UInt64?=nil) {
        activeDay=day; activeSeed=seed ?? day?.seed ?? UInt64.random(in:1...UInt64.max)
        ticks=0;taps=[];cursor=nil;watchingReplay=false;replayOverflow=false;replayMismatch=false
        recordChase=RecordChase(previousBest:displayedBest);recordFlashUntil=0
        var next=Game();next.start(seed:activeSeed, guided:practice,daily:day != nil);game=next;record=false;isPaused=false;previous=0;accumulated=0
        fx.prepare()
    }
    func home() { game=Game();isPaused=false;record=false;previous=0;accumulated=0;cursor=nil;watchingReplay=false;replayMismatch=false;activeDay=nil;recordChase=RecordChase(previousBest:0);recordFlashUntil=0;refreshDaily() }
    func pause() { if game.mode == .playing || game.mode == .lost { isPaused=true } }
    func resume() { if replayMismatch {home();return};previous=0;accumulated=0;isPaused=false }
    func jump() {
        guard game.mode == .playing && !isPaused && !watchingReplay else{return}
        if taps.count<RunReplay.maxInputs && ticks<RunReplay.maxTicks {taps.append(ticks)} else {replayOverflow=true}
        var next=game;let events=next.jump();game=next;events.forEach(feedback)
    }
    @objc private func frame(_ display: CADisplayLink) {
        let now=display.timestamp
        defer {previous=now}
        guard previous>0 && !isPaused && (game.mode == .playing || game.mode == .lost) else {accumulated=0;return}
        accumulated += min(0.1,max(0,now-previous))
        var next=game
        var events:[Game.Event]=[]
        while accumulated >= Game.fixedStep && next.mode != .result {
            if var playback=cursor {
                events += playback.advance(&next,height:logicalHeight);cursor=playback
                if playback.finished || next.mode == .result {
                    replayMismatch = !playback.finished || next.mode != .result || next.score != playback.replay.score
                    if replayMismatch { isPaused=true;accumulated=0;break }
                }
            } else {
                events += next.step(height:logicalHeight);ticks+=1
            }
            accumulated -= Game.fixedStep
        }
        let finished=game.mode != .result && next.mode == .result
        game=next;events.forEach(feedback)
        if finished && !watchingReplay {saveReplay()}
    }
    private func saveReplay() {
        guard !replayOverflow else{lastReplay=nil;UserDefaults.standard.removeObject(forKey:"zabuton.replay.last");return}
        let replay=RunReplay(seed:activeSeed,guided:game.coaching,day:activeDay?.day,jumps:taps,endTick:ticks,score:game.score)
        guard replay.valid,let data=try? JSONEncoder().encode(replay) else{lastReplay=nil;UserDefaults.standard.removeObject(forKey:"zabuton.replay.last");return}
        lastReplay=replay;UserDefaults.standard.set(data,forKey:"zabuton.replay.last")
    }
    private func feedback(_ e:Game.Event) {
        if watchingReplay {return} // no record writes, game input or vibration during viewing
        switch e {
        case .jump: fx.play("jump",sound:sound,haptics:haptics,style:.soft)
        case let .landed(perfect):
            if recordChase.crosses(score:game.score) { recordFlashUntil=game.time+1.1 }
            if game.coaching && game.score>=3 { UserDefaults.standard.set(true,forKey:"zabuton.coaching.complete") }
            if let day=activeDay {
                if game.score>(dailyRecords[day.day] ?? 0) {
                    dailyRecords[day.day]=game.score;record=true
                    // Bound storage without changing the active course if midnight passes.
                    let keep=Set(dailyRecords.keys.sorted().suffix(60))
                    dailyRecords=dailyRecords.filter{keep.contains($0.key)}
                    UserDefaults.standard.set(dailyRecords,forKey:"zabuton.daily.records")
                    refreshDaily()
                }
            } else {
                if game.bestChain>bestChain { bestChain=game.bestChain;UserDefaults.standard.set(bestChain,forKey:"zabuton.best.chain") }
                if game.score>best { best=game.score;record=true;UserDefaults.standard.set(best,forKey:"zabuton.best.v1") }
            }
            fx.play(perfect ? "perfect":"land",sound:sound,haptics:haptics,style:perfect ? .rigid:.medium)
        case .dodged: fx.play("fan",sound:sound,haptics:haptics,style:.light)
        case .milestone: fx.play("milestone",sound:sound,haptics:haptics,style:.heavy)
        case .practiceRetry: fx.play("lose",sound:sound,haptics:haptics,style:.soft)
        case .lost: fx.play("lose",sound:sound,haptics:haptics,style:.heavy)
        }
    }
}

@MainActor private final class Effects {
    private var players:[String:AVAudioPlayer]=[:]
    func prepare() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        try? AVAudioSession.sharedInstance().setActive(true)
        for name in ["jump","land","perfect","fan","milestone","lose"] where players[name] == nil {
            if let u=Bundle.main.url(forResource:name,withExtension:"wav"), let p=try? AVAudioPlayer(contentsOf:u) {p.prepareToPlay();players[name]=p}
        }
    }
    func play(_ name:String,sound:Bool,haptics:Bool,style:UIImpactFeedbackGenerator.FeedbackStyle) {
        if sound,let p=players[name]{p.currentTime=0;p.play()}
        if haptics{UIImpactFeedbackGenerator(style:style).impactOccurred()}
    }
}
