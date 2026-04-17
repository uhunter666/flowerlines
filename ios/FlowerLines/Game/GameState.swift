import Foundation

// MARK: - Constants
let GRID_SIZE   = 9
let NUM_TYPES   = 7       // normal flower types: 0..<NUM_TYPES
let RAINBOW     = 7       // wildcard type — matches any color in findLines
let LINE_MIN    = 5
let SPAWN_COUNT = 3
let AD_COOLDOWN_MS: Double = 30_000

// MARK: - Game Phase
enum GamePhase {
    case idle, selected, animating, gameover
}

// MARK: - Grid Position
struct GridPos: Hashable, Equatable {
    let row: Int
    let col: Int
}

// MARK: - Game State
class GameState {
    var board: [[Int?]]          // nil = empty, 0-6 = flower type
    var score: Int
    var highScore: Int
    var selected: GridPos?
    var validMoves: Set<GridPos>?
    var nextFlowers: [Int]       // 3 upcoming types
    var animQueue: [AnimItem]
    var phase: GamePhase
    var pendingPhase: String?
    var eliminatingCells: [AnimCell]?
    var spawningCells: [AnimCell]?
    var animStart: Double        // timestamp ms
    var lastAdAt: Double         // timestamp ms of last successful ad reward

    init(highScore: Int = 0) {
        self.board = Array(repeating: Array(repeating: nil, count: GRID_SIZE), count: GRID_SIZE)
        self.score = 0
        self.highScore = highScore
        self.selected = nil
        self.validMoves = nil
        self.nextFlowers = []
        self.animQueue = []
        self.phase = .idle
        self.pendingPhase = nil
        self.eliminatingCells = nil
        self.spawningCells = nil
        self.animStart = 0
        self.lastAdAt = 0
    }

    func emptyCells() -> [GridPos] {
        var cells: [GridPos] = []
        for r in 0..<GRID_SIZE {
            for c in 0..<GRID_SIZE {
                if board[r][c] == nil { cells.append(GridPos(row: r, col: c)) }
            }
        }
        return cells
    }

    /// True if any rainbow flower is currently pending in `nextFlowers` or placed on the board.
    var hasRainbow: Bool {
        if nextFlowers.contains(RAINBOW) { return true }
        for r in 0..<GRID_SIZE {
            for c in 0..<GRID_SIZE {
                if board[r][c] == RAINBOW { return true }
            }
        }
        return false
    }

    /// Whether the rainbow ad button is currently actionable.
    /// Disabled while rainbows exist (no stacking) or within the cooldown window.
    func canWatchAd(now: Double) -> Bool {
        return !hasRainbow && (now - lastAdAt) >= AD_COOLDOWN_MS
    }
}
