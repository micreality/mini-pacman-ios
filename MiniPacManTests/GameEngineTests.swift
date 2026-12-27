import XCTest
@testable import MiniPacMan

@MainActor
final class GameEngineTests: XCTestCase {

    func testMazeDimensionsAndSpawns() {
        let engine = GameEngine()
        XCTAssertEqual(engine.grid.count, engine.rows)
        XCTAssertEqual(engine.rows, 17)
        for row in engine.grid {
            XCTAssertEqual(row.count, engine.cols)
            XCTAssertEqual(row.count, 15)
        }
        XCTAssertNotEqual(engine.grid[engine.pacman.y][engine.pacman.x], .wall)
        for ghost in engine.ghosts {
            XCTAssertNotEqual(engine.grid[ghost.position.y][ghost.position.x], .wall, "\(ghost.name) spawned in a wall")
        }
    }

    func testStartPauseResumeAndRestart() {
        let engine = GameEngine()
        XCTAssertEqual(engine.phase, .ready)

        engine.startOrResume()
        XCTAssertEqual(engine.phase, .playing)

        engine.togglePause()
        XCTAssertEqual(engine.phase, .paused)

        engine.togglePause()
        XCTAssertEqual(engine.phase, .playing)

        engine.score = 120
        engine.lives = 1
        engine.restart()
        XCTAssertEqual(engine.phase, .playing)
        XCTAssertEqual(engine.score, 0)
        XCTAssertEqual(engine.lives, 3)
    }

    func testDotCollectionIncreasesScore() {
        let engine = GameEngine()
        engine.startOrResume()

        // Move ghosts away so they don't interfere
        for i in engine.ghosts.indices {
            engine.ghosts[i].position = GridPoint(x: 1, y: 1)
        }

        let startX = engine.pacman.x
        let startY = engine.pacman.y
        XCTAssertEqual(engine.grid[startY][startX], .dot)

        engine.setDesiredDirection(.right)
        engine.step()

        XCTAssertEqual(engine.pacman, GridPoint(x: startX + 1, y: startY))
        XCTAssertEqual(engine.grid[startY][startX + 1], .empty)
        XCTAssertEqual(engine.score, 10)
    }

    func testHorizontalTunnelWrap() {
        let engine = GameEngine()
        engine.startOrResume()

        // Place Pac-Man on row 8 (wrap tunnel) at left edge moving left
        engine.pacman = GridPoint(x: 0, y: 8)
        engine.pacmanDirection = .left
        engine.nextDirection = .left
        for i in engine.ghosts.indices {
            engine.ghosts[i].position = GridPoint(x: 1, y: 15)
        }

        engine.step()
        XCTAssertEqual(engine.pacman, GridPoint(x: engine.cols - 1, y: 8))
    }

    func testPowerPelletFrightensGhostsAndAllowsEating() {
        let engine = GameEngine()
        engine.startOrResume()

        // Place power pellet directly to the right of Pac-Man
        let target = GridPoint(x: engine.pacman.x + 1, y: engine.pacman.y)
        engine.grid[target.y][target.x] = .powerPellet
        for i in engine.ghosts.indices {
            engine.ghosts[i].position = GridPoint(x: 1, y: 1)
        }

        engine.setDesiredDirection(.right)
        engine.step()

        XCTAssertEqual(engine.score, 50)
        XCTAssertGreaterThan(engine.frightenedTicks, 0)
        for ghost in engine.ghosts {
            XCTAssertEqual(ghost.state, .frightened)
        }

        // Move a frightened ghost onto the next tile Pac-Man steps into
        let eatTile = GridPoint(x: engine.pacman.x + 1, y: engine.pacman.y)
        engine.ghosts[0].position = eatTile
        engine.setDesiredDirection(.right)
        engine.step()

        XCTAssertEqual(engine.ghosts[0].state, .eaten)
        XCTAssertGreaterThanOrEqual(engine.score, 250)
    }

    func testNormalGhostCollisionLosesLifeAndGameOver() {
        let engine = GameEngine()
        engine.startOrResume()
        engine.lives = 2

        let nextTile = GridPoint(x: engine.pacman.x + 1, y: engine.pacman.y)
        engine.ghosts[0].position = nextTile
        engine.ghosts[0].state = .normal
        engine.setDesiredDirection(.right)
        engine.step()

        XCTAssertEqual(engine.lives, 1)
        XCTAssertEqual(engine.phase, .ready)

        // Trigger final life loss -> gameOver
        engine.startOrResume()
        let nextTile2 = GridPoint(x: engine.pacman.x + 1, y: engine.pacman.y)
        engine.ghosts[0].position = nextTile2
        engine.ghosts[0].state = .normal
        engine.setDesiredDirection(.right)
        engine.step()

        XCTAssertEqual(engine.lives, 0)
        XCTAssertEqual(engine.phase, .gameOver)
    }
}
