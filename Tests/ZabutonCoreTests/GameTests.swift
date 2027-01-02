import XCTest
@testable import ZabutonCore

final class GameTests: XCTestCase {
    func testIdleLoses() {
        var g=Game();g.start(seed:1)
        for _ in 0..<500 { _=g.step() }
        XCTAssertEqual(g.mode,.result);XCTAssertEqual(g.reason,.cushion)
    }

    func testGuidedMistakeDoesNotEndRun() {
        var g=Game();g.start(seed:1,guided:true)
        var found=false
        for _ in 0..<500 {
            if g.step().contains(.practiceRetry) { found=true;break }
        }
        XCTAssertTrue(found);XCTAssertEqual(g.mode,.playing)
        XCTAssertTrue(g.isPracticing);XCTAssertEqual(g.score,0)
        XCTAssertFalse(g.failureHint.isEmpty)
    }

    func testReplayAndRanks() {
        var g=Game();g.start(seed:7);_=g.jump();g.start(seed:7)
        XCTAssertFalse(g.airborne);XCTAssertEqual(g.score,0)
        XCTAssertEqual(Game.rank(35),"名人");XCTAssertEqual(Game.zone(300),"天の高座")
    }

    func testAirTapBuffersWithoutDoubleJump() {
        var g=Game();g.start(seed:1)
        XCTAssertEqual(g.jump(),[.jump]);let v=g.vy
        XCTAssertTrue(g.jump().isEmpty);XCTAssertEqual(g.vy,v)
    }

    func testLevelBandsDoNotPlateauAtThirty() {
        XCTAssertEqual(Game.Level.at(0).fans,0)
        XCTAssertEqual(Game.Level.at(5).fans,1)
        XCTAssertGreaterThan(Game.Level.at(100).speed,Game.Level.at(30).speed)
        XCTAssertLessThan(Game.Level.at(150).width,Game.Level.at(0).width)
        XCTAssertEqual(Game.Level.at(58).fans,2)
        for n in 0...400 {
            let level=Game.Level.at(n)
            XCTAssertTrue((140...320).contains(level.speed))
            XCTAssertTrue((88...124).contains(level.width))
            XCTAssertTrue((0...2).contains(level.fans))
        }
    }

    // Scripted central jumps exercise all authored phases with different seeded directions.
    // A deterministic successful strategy is not a claim that the game is human-balanced.
    func testThreeFullRunsThroughAllZones() {
        for seed in [UInt64(1),42,2026] {
            var g=Game();g.start(seed:seed,guided:true)
            var pressed=false, previousObject: Game.Incoming?
            var seenFan=false, seenDouble=false
            var fansAtScore=0, lastScore=0
            for _ in 0..<160_000 {
                if g.score>=300 || g.mode != .playing { break }
                if let p=g.incoming {
                    if previousObject==nil {
                        pressed=false
                        if p.kind == .fan {
                            seenFan=true;fansAtScore+=1
                            if fansAtScore>=2 {seenDouble=true}
                        }
                    }
                    if !p.passed && !pressed && !g.airborne {
                        let untilCenter = -p.x / p.velocity
                        let target = p.kind == .fan ? 0.30 : 0.58
                        if untilCenter<=target && untilCenter>0 { _=g.jump();pressed=true }
                    }
                } else { pressed=false }
                previousObject=g.incoming
                _=g.step()
                if g.score != lastScore {lastScore=g.score;fansAtScore=0}
            }
            XCTAssertEqual(g.score,300,"seed \(seed), \(g.reason?.rawValue ?? "no loss")")
            XCTAssertTrue(seenFan);XCTAssertTrue(seenDouble)
            XCTAssertFalse(g.isPracticing);XCTAssertGreaterThan(g.perfectCount,250)
            XCTAssertGreaterThan(g.bestChain,0);XCTAssertGreaterThan(g.dodgedCount,0)
            for (a,b) in zip(g.pads,g.pads.dropFirst()) {
                XCTAssertGreaterThanOrEqual((a.width+b.width)/2-abs(a.x-b.x),24-0.001)
            }
        }
    }

    func testLandingNearEdgeStillHasSupport() {
        var g=Game();g.start(seed:7)
        // Aim near alternating left/right edges during the first ten landings.
        var pressed=false
        for _ in 0..<20_000 {
            if g.score>=10 || g.mode != .playing {break}
            if let p=g.incoming, !p.passed && !pressed && !g.airborne {
                let delay = p.kind == .fan ? 0.30 : 0.58 + (p.width/2-19)/abs(p.velocity)
                if -p.x/p.velocity<=delay { _=g.jump();pressed=true }
            }
            if g.incoming==nil {pressed=false}
            _=g.step()
        }
        XCTAssertEqual(g.score,10)
        for (a,b) in zip(g.pads,g.pads.dropFirst()) {
            XCTAssertGreaterThanOrEqual((a.width+b.width)/2-abs(a.x-b.x),24-0.001)
        }
    }

    func testDailyCourseBoundaryAndSeed() {
        let before=Date(timeIntervalSince1970:0)
        XCTAssertEqual(DailyCourse.at(before).day,"1970-01-01")
        let edge=Date(timeIntervalSince1970:15*3600)
        XCTAssertEqual(DailyCourse.at(edge.addingTimeInterval(-1)).day,"1970-01-01")
        XCTAssertEqual(DailyCourse.at(edge).day,"1970-01-02")
        XCTAssertNotEqual(DailyCourse.at(edge).seed,DailyCourse.at(before).seed)
        XCTAssertEqual(DailyCourse.at(edge).seed,DailyCourse(day:"1970-01-02").seed)
    }
    func testReplayMatchesDailyRunWithBufferedTaps() throws {
        let course=DailyCourse(day:"2027-01-02")
        var original=Game();original.start(seed:course.seed,daily:true)
        var taps:[Int]=[];var tick=0
        while original.mode != .result && tick<20_000 {
            if let p=original.incoming, original.score<5, !original.airborne, -p.x/p.velocity<=0.58, -p.x/p.velocity>0 {
                _=original.jump();taps.append(tick)
            }
            _=original.step(height:800);tick+=1
        }
        XCTAssertEqual(original.mode,.result)
        let replay=RunReplay(seed:course.seed,guided:false,day:course.day,jumps:taps,endTick:tick,score:original.score)
        let decoded=try JSONDecoder().decode(RunReplay.self,from:JSONEncoder().encode(replay))
        var cursor=try XCTUnwrap(ReplayCursor(decoded))
        var copy=Game();copy.start(seed:decoded.seed,guided:decoded.guided,daily:true)
        while !cursor.finished && copy.mode != .result {_=cursor.advance(&copy,height:960)}
        XCTAssertTrue(cursor.finished)
        XCTAssertEqual(copy.mode,.result)
        XCTAssertEqual(copy.pads,original.pads);XCTAssertEqual(copy.reason,original.reason)
        XCTAssertEqual(copy.perfectCount,original.perfectCount)
    }
    func testLandingTimingInBothDirections() {
        XCTAssertEqual(Game.LandingTiming.at(x:11,velocity:-200),.perfect)
        XCTAssertEqual(Game.LandingTiming.at(x:-11,velocity:200),.perfect)
        XCTAssertEqual(Game.LandingTiming.at(x:12,velocity:-200),.early)
        XCTAssertEqual(Game.LandingTiming.at(x:-12,velocity:200),.early)
        XCTAssertEqual(Game.LandingTiming.at(x:12,velocity:200),.late)
        XCTAssertEqual(Game.LandingTiming.at(x:-12,velocity:-200),.late)
        XCTAssertTrue(Game.LandingTiming.early.hint.contains("遅く"))
        XCTAssertTrue(Game.LandingTiming.late.hint.contains("早く"))
    }
    func testRecordChaseSnapshotAndCrossing() {
        let chase=RecordChase(previousBest:8)
        XCTAssertEqual(chase.remaining(score:0),9)
        XCTAssertEqual(chase.remaining(score:8),1)
        XCTAssertFalse(chase.crosses(score:8))
        XCTAssertTrue(chase.crosses(score:9))
        XCTAssertNil(chase.remaining(score:9))
        XCTAssertFalse(chase.crosses(score:10))
        XCTAssertNil(RecordChase(previousBest:0).remaining(score:0))
        XCTAssertFalse(RecordChase(previousBest:0).crosses(score:1))
        XCTAssertNil(RecordChase(previousBest:Int.max).remaining(score:0))
    }
    func testMalformedReplayRejected() {
        XCTAssertNil(ReplayCursor(RunReplay(seed:1,guided:false,day:nil,jumps:[4,3],endTick:5,score:0)))
        XCTAssertNil(ReplayCursor(RunReplay(seed:1,guided:false,day:nil,jumps:[5],endTick:5,score:0)))
    }
}
