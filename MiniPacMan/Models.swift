import Foundation

enum Direction: CaseIterable {
    case up, down, left, right

    var dx: Int {
        switch self {
        case .left: return -1
        case .right: return 1
        case .up, .down: return 0
        }
    }

    var dy: Int {
        switch self {
        case .up: return -1
        case .down: return 1
        case .left, .right: return 0
        }
    }

    var opposite: Direction {
        switch self {
        case .up: return .down
        case .down: return .up
        case .left: return .right
        case .right: return .left
        }
    }

    var angleRadians: Double {
        switch self {
        case .right: return 0
        case .down: return .pi / 2
        case .left: return .pi
        case .up: return -.pi / 2
        }
    }
}

struct GridPoint: Equatable, Hashable {
    var x: Int
    var y: Int
}

enum Tile {
    case wall
    case empty
    case dot
    case powerPellet
}

enum GhostState {
    case normal
    case frightened
    case eaten
}

struct Ghost: Identifiable {
    let id: Int
    let name: String
    let home: GridPoint
    let scatterTarget: GridPoint
    var position: GridPoint
    var direction: Direction
    var state: GhostState = .normal
}

enum GamePhase {
    case ready
    case playing
    case paused
    case levelClear
    case gameOver
}
