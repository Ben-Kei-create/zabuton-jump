import XCTest
@testable import ZabutonCore
final class GameTests: XCTestCase {
    func testIdleLoses() { var g = Game(); g.start(seed: 1); for _ in 0..<500 { _ = g.step() }; XCTAssertEqual(g.mode,.result); XCTAssertEqual(g.reason,.cushion) }
    func testDeterministicFirstLanding() { var g = Game(); g.start(seed: 42); for _ in 0..<1000 { if let p = g.incoming, p.kind == .cushion, !g.airborne, abs(p.x) < 98 { _ = g.jump() }; _ = g.step(); if g.score > 0 { break } }; XCTAssertEqual(g.score,1); XCTAssertEqual(g.top,20) }
    func testReplayAndRanks() { var g = Game(); g.start(seed: 7); _ = g.jump(); g.start(seed: 7); XCTAssertFalse(g.airborne); XCTAssertEqual(g.score,0); XCTAssertEqual(Game.rank(35),"名人"); XCTAssertEqual(Game.zone(300),"天の高座") }
    func testAirTapBuffersWithoutDoubleJump() { var g = Game(); g.start(seed: 1); XCTAssertEqual(g.jump(),[.jump]); let v = g.vy; XCTAssertTrue(g.jump().isEmpty); XCTAssertEqual(g.vy,v) }
}
