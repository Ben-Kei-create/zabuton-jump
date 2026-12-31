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
    var logicalHeight = 640.0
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
    private func start(practice: Bool) {
        var next=Game();next.start(seed:UInt64.random(in:1...UInt64.max), guided:practice);game=next;record=false;isPaused=false;previous=0;accumulated=0
        fx.prepare()
    }
    func home() { game=Game();isPaused=false;record=false;previous=0;accumulated=0 }
    func pause() { if game.mode == .playing || game.mode == .lost { isPaused=true } }
    func resume() { previous=0;accumulated=0;isPaused=false }
    func jump() {
        guard game.mode == .playing && !isPaused else{return}
        var next=game;let events=next.jump();game=next;events.forEach(feedback)
    }
    @objc private func frame(_ display: CADisplayLink) {
        let now=display.timestamp
        defer {previous=now}
        guard previous>0 && !isPaused && (game.mode == .playing || game.mode == .lost) else {accumulated=0;return}
        accumulated += min(0.1,max(0,now-previous))
        var next=game
        var events:[Game.Event]=[]
        while accumulated >= Game.fixedStep {
            events += next.step(height:logicalHeight); accumulated -= Game.fixedStep
        }
        game=next;events.forEach(feedback)
    }
    private func feedback(_ e:Game.Event) {
        switch e {
        case .jump: fx.play("jump",sound:sound,haptics:haptics,style:.soft)
        case let .landed(perfect):
            if game.coaching && game.score>=3 { UserDefaults.standard.set(true,forKey:"zabuton.coaching.complete") }
            if game.bestChain>bestChain { bestChain=game.bestChain;UserDefaults.standard.set(bestChain,forKey:"zabuton.best.chain") }
            if game.score>best { best=game.score;record=true;UserDefaults.standard.set(best,forKey:"zabuton.best.v1") }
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
