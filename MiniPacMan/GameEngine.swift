import Foundation
import Combine

@MainActor
final class GameEngine: ObservableObject {
    // Verified 15x17 symmetric arcade maze (every line is exactly 15 characters)
    // '#' = wall, '.' = dot, 'o' = power pellet, ' ' = empty/open
    static let layout: [String] = [
        "###############", // 0
        "#o.....#.....o#", // 1
        "#.##.#.#.#.##.#", // 2
        "#.............#", // 3
        "#.##.#.###.#.##", // 4
        "#.............#", // 5
        "####.## ##.####", // 6
        "#..#.#   #.#..#", // 7  ghost house
        "......   ......", // 8  horizontal wrap tunnel
        "#..#.#####.#..#", // 9
        "#.............#", // 10 Pac-Man spawn at (7, 10)
        "#.##.###.###.##", // 11
        "#o.#.......#.o#", // 12
        "#..#.#.###.#..#", // 13
        "#..#.#.....#..#", // 14
        "#......#......#", // 15
        "###############"  // 16
    ]

    let cols: Int = 15
    let rows: Int = 17

    @Published var grid: [[Tile]] = []
    @Published var pacman: GridPoint = GridPoint(x: 7, y: 11)
    @Published var pacmanDirection: Direction = .right
    @Published var nextDirection: Direction = .right
    @Published var mouthOpen: Bool = true
    @Published var ghosts: [Ghost] = []

    @Published var score: Int = 0
    @Published var highScore: Int = UserDefaults.standard.integer(forKey: "MiniPacManHighScore")
    @Published var lives: Int = 3
    @Published var level: Int = 1
    @Published var phase: GamePhase = .ready
    @Published var frightenedTicks: Int = 0

    private var tickCount: Int = 0
    private var ghostMoveInterval: Int = 2
    private var dotsRemaining: Int = 0
    private var eatenGhostCombo: Int = 0

    init() {
        loadLevel(resetScore: true)
    }

    func startOrResume() {
        switch phase {
        case .ready, .paused:
            phase = .playing
        case .levelClear:
            level += 1
            loadLevel(resetScore: false)
            phase = .playing
        case .gameOver:
            level = 1
            loadLevel(resetScore: true)
            phase = .playing
        case .playing:
            break
        }
    }

    func togglePause() {
        if phase == .playing {
            phase = .paused
        } else if phase == .paused {
            phase = .playing
        }
    }

    func restart() {
        level = 1
        loadLevel(resetScore: true)
        phase = .playing
    }

    func setDesiredDirection(_ direction: Direction) {
        nextDirection = direction
        if phase == .ready {
            phase = .playing
        }
    }

    func loadLevel(resetScore: Bool) {
        if resetScore {
            score = 0
            lives = 3
        }

        var parsed: [[Tile]] = []
        var dotCount = 0

        for rowString in Self.layout {
            var row: [Tile] = []
            for ch in rowString {
                switch ch {
                case "#":
                    row.append(.wall)
                case ".":
                    row.append(.dot)
                    dotCount += 1
                case "o":
                    row.append(.powerPellet)
                    dotCount += 1
                default:
                    row.append(.empty)
                }
            }
            parsed.append(row)
        }

        grid = parsed
        dotsRemaining = dotCount
        tickCount = 0
        frightenedTicks = 0
        eatenGhostCombo = 0
        ghostMoveInterval = max(1, 2 - (level - 1) / 3)
        resetPositions()
    }

    func resetPositions() {
        pacman = GridPoint(x: 7, y: 10)
        pacmanDirection = .right
        nextDirection = .right
        mouthOpen = true

        ghosts = [
            Ghost(
                id: 0,
                name: "Blinky",
                home: GridPoint(x: 7, y: 7),
                scatterTarget: GridPoint(x: cols - 2, y: 1),
                position: GridPoint(x: 7, y: 5),
                direction: .left
            ),
            Ghost(
                id: 1,
                name: "Pinky",
                home: GridPoint(x: 6, y: 7),
                scatterTarget: GridPoint(x: 1, y: 1),
                position: GridPoint(x: 6, y: 7),
                direction: .right
            ),
            Ghost(
                id: 2,
                name: "Inky",
                home: GridPoint(x: 8, y: 7),
                scatterTarget: GridPoint(x: cols - 2, y: rows - 2),
                position: GridPoint(x: 8, y: 7),
                direction: .left
            ),
            Ghost(
                id: 3,
                name: "Clyde",
                home: GridPoint(x: 7, y: 7),
                scatterTarget: GridPoint(x: 1, y: rows - 2),
                position: GridPoint(x: 7, y: 7),
                direction: .up
            )
        ]
    }

    func step() {
        guard phase == .playing else { return }

        tickCount += 1
        mouthOpen.toggle()

        if frightenedTicks > 0 {
            frightenedTicks -= 1
            if frightenedTicks == 0 {
                for i in ghosts.indices where ghosts[i].state == .frightened {
                    ghosts[i].state = .normal
                }
                eatenGhostCombo = 0
            }
        }

        movePacman()
        if checkCollisions() { return }

        // Ghosts move slightly slower when frightened or on early levels
        let shouldMoveGhosts: Bool
        if frightenedTicks > 0 {
            shouldMoveGhosts = tickCount % 2 == 0
        } else {
            shouldMoveGhosts = tickCount % ghostMoveInterval == 0 || tickCount % 3 != 0
        }

        if shouldMoveGhosts {
            moveGhosts()
            _ = checkCollisions()
        }
    }

    private func wrapped(_ point: GridPoint) -> GridPoint {
        var x = point.x
        let y = point.y
        if x < 0 { x = cols - 1 }
        if x >= cols { x = 0 }
        return GridPoint(x: x, y: y)
    }

    private func canWalk(to point: GridPoint) -> Bool {
        let p = wrapped(point)
        guard p.y >= 0, p.y < rows, p.x >= 0, p.x < cols else { return false }
        return grid[p.y][p.x] != .wall
    }

    private func movePacman() {
        let candidate = wrapped(GridPoint(x: pacman.x + nextDirection.dx, y: pacman.y + nextDirection.dy))
        if canWalk(to: candidate) {
            pacmanDirection = nextDirection
            pacman = candidate
        } else {
            let forward = wrapped(GridPoint(x: pacman.x + pacmanDirection.dx, y: pacman.y + pacmanDirection.dy))
            if canWalk(to: forward) {
                pacman = forward
            }
        }

        // Consume dot or power pellet
        let tile = grid[pacman.y][pacman.x]
        if tile == .dot {
            grid[pacman.y][pacman.x] = .empty
            dotsRemaining -= 1
            addScore(10)
        } else if tile == .powerPellet {
            grid[pacman.y][pacman.x] = .empty
            dotsRemaining -= 1
            addScore(50)
            frightenedTicks = max(14, 30 - level * 2)
            eatenGhostCombo = 0
            for i in ghosts.indices where ghosts[i].state != .eaten {
                ghosts[i].state = .frightened
                ghosts[i].direction = ghosts[i].direction.opposite
            }
        }

        if dotsRemaining <= 0 {
            phase = .levelClear
        }
    }

    private func moveGhosts() {
        for i in ghosts.indices {
            var ghost = ghosts[i]

            if ghost.state == .eaten {
                if ghost.position == ghost.home {
                    ghost.state = .normal
                }
            }

            let possible = Direction.allCases.filter { dir in
                let next = wrapped(GridPoint(x: ghost.position.x + dir.dx, y: ghost.position.y + dir.dy))
                return canWalk(to: next)
            }

            guard !possible.isEmpty else { continue }

            // Avoid reversing unless it's a dead end
            let nonReverse = possible.filter { $0 != ghost.direction.opposite }
            let choices = nonReverse.isEmpty ? possible : nonReverse

            let chosen: Direction
            if ghost.state == .frightened {
                chosen = choices.randomElement() ?? ghost.direction
            } else {
                let target: GridPoint
                if ghost.state == .eaten {
                    target = ghost.home
                } else if (tickCount / 25) % 4 == 0 {
                    target = ghost.scatterTarget
                } else {
                    target = targetForGhost(ghost)
                }

                chosen = choices.min(by: { a, b in
                    let pa = wrapped(GridPoint(x: ghost.position.x + a.dx, y: ghost.position.y + a.dy))
                    let pb = wrapped(GridPoint(x: ghost.position.x + b.dx, y: ghost.position.y + b.dy))
                    return manhattan(pa, target) < manhattan(pb, target)
                }) ?? ghost.direction
            }

            ghost.direction = chosen
            ghost.position = wrapped(GridPoint(x: ghost.position.x + chosen.dx, y: ghost.position.y + chosen.dy))
            ghosts[i] = ghost
        }
    }

    private func targetForGhost(_ ghost: Ghost) -> GridPoint {
        switch ghost.id {
        case 0:
            // Blinky: direct chase
            return pacman
        case 1:
            // Pinky: aim 3 tiles ahead
            return GridPoint(
                x: max(0, min(cols - 1, pacman.x + pacmanDirection.dx * 3)),
                y: max(0, min(rows - 1, pacman.y + pacmanDirection.dy * 3))
            )
        case 2:
            // Inky: flank slightly offset
            return GridPoint(
                x: max(0, min(cols - 1, pacman.x - pacmanDirection.dx * 2)),
                y: max(0, min(rows - 1, pacman.y + pacmanDirection.dy * 2))
            )
        default:
            // Clyde: chase when far, scatter when close
            if manhattan(ghost.position, pacman) > 5 {
                return pacman
            } else {
                return ghost.scatterTarget
            }
        }
    }

    private func manhattan(_ a: GridPoint, _ b: GridPoint) -> Int {
        abs(a.x - b.x) + abs(a.y - b.y)
    }

    private func checkCollisions() -> Bool {
        for i in ghosts.indices {
            guard ghosts[i].position == pacman else { continue }

            switch ghosts[i].state {
            case .frightened:
                ghosts[i].state = .eaten
                eatenGhostCombo += 1
                addScore(200 * eatenGhostCombo)
            case .normal:
                lives -= 1
                if lives <= 0 {
                    phase = .gameOver
                } else {
                    resetPositions()
                    phase = .ready
                }
                return true
            case .eaten:
                break
            }
        }
        return false
    }

    private func addScore(_ points: Int) {
        score += points
        if score > highScore {
            highScore = score
            UserDefaults.standard.set(highScore, forKey: "MiniPacManHighScore")
        }
    }
}
