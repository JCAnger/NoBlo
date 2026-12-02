import SwiftUI

// MARK: - Modèle

enum BallKind {
    case blue   // bille violette, peut être mangée
    case red    // bille rouge, ne peut pas être mangée
}

struct Ball: Identifiable, Equatable {
    let id = UUID()
    var kind: BallKind
    var row: Int
    var col: Int
}

enum Direction: CaseIterable {
    case up, down, left, right

    var dRow: Int {
        switch self {
        case .up: return -1
        case .down: return 1
        case .left, .right: return 0
        }
    }

    var dCol: Int {
        switch self {
        case .left: return -1
        case .right: return 1
        case .up, .down: return 0
        }
    }
}

// MARK: - Moteur de jeu

final class GameModel: ObservableObject {

    // Réglages à ajuster pour retrouver exactement les règles d'origine
    static let rows = 8
    static let cols = 6
    static let pointsPerCapture = 1          // points par bille mangée
    static let pointsPerClearedRow = 0       // bonus par ligne vide qui disparaît
    static let newRowFillProbability = 0.6   // chance qu'une case de la nouvelle ligne contienne une bille
    static let newRowRedProbability = 0.15   // chance qu'une bille de la nouvelle ligne soit rouge

    @Published private(set) var balls: [Ball] = []
    @Published private(set) var score = 0
    @Published private(set) var bestScore = UserDefaults.standard.integer(forKey: "bestScore")
    @Published private(set) var isGameOver = false

    private var isBusy = false

    init() {
        newGame()
    }

    // MARK: Nouvelle partie : plateau plein, une seule bille violette en moins

    func newGame() {
        var all: [Ball] = []
        for r in 0..<Self.rows {
            for c in 0..<Self.cols {
                all.append(Ball(kind: .blue, row: r, col: c))
            }
        }
        all.remove(at: Int.random(in: 0..<all.count))

        withAnimation(.easeInOut(duration: 0.25)) {
            balls = all
            score = 0
            isGameOver = false
        }
        isBusy = false
    }

    // MARK: Règles

    private func inBounds(_ row: Int, _ col: Int) -> Bool {
        row >= 0 && row < Self.rows && col >= 0 && col < Self.cols
    }

    private func ballAt(row: Int, col: Int) -> Ball? {
        balls.first { $0.row == row && $0.col == col }
    }

    /// Une bille saute par-dessus sa voisine violette pour atterrir dans un trou, deux cases plus loin.
    func canMove(_ ball: Ball, _ direction: Direction) -> Bool {
        let targetRow = ball.row + 2 * direction.dRow
        let targetCol = ball.col + 2 * direction.dCol
        guard inBounds(targetRow, targetCol) else { return false }
        guard let middle = ballAt(row: ball.row + direction.dRow, col: ball.col + direction.dCol),
              middle.kind == .blue else { return false }
        return ballAt(row: targetRow, col: targetCol) == nil
    }

    private func hasAnyMove() -> Bool {
        for ball in balls {
            for direction in Direction.allCases where canMove(ball, direction) {
                return true
            }
        }
        return false
    }

    // MARK: Jouer un coup

    func move(_ id: UUID, _ direction: Direction) {
        guard !isBusy, !isGameOver,
              let ball = balls.first(where: { $0.id == id }),
              canMove(ball, direction),
              let eaten = ballAt(row: ball.row + direction.dRow, col: ball.col + direction.dCol)
        else { return }

        isBusy = true
        withAnimation(.easeInOut(duration: 0.18)) {
            balls.removeAll { $0.id == eaten.id }
            if let i = balls.firstIndex(where: { $0.id == id }) {
                balls[i].row += 2 * direction.dRow
                balls[i].col += 2 * direction.dCol
            }
        }
        addScore(Self.pointsPerCapture)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) { [weak self] in
            self?.refillAndCheck()
        }
    }

    // MARK: Ligne vide : elle disparaît, les lignes du dessus descendent, une nouvelle arrive en haut

    private func refillAndCheck() {
        while let emptyRow = firstEmptyRow() {
            withAnimation(.easeInOut(duration: 0.3)) {
                for i in balls.indices where balls[i].row < emptyRow {
                    balls[i].row += 1
                }
                balls.append(contentsOf: makeTopRow())
            }
            addScore(Self.pointsPerClearedRow)
        }
        isBusy = false
        if !hasAnyMove() {
            withAnimation(.easeInOut(duration: 0.3)) {
                isGameOver = true
            }
        }
    }

    private func firstEmptyRow() -> Int? {
        for r in stride(from: Self.rows - 1, through: 0, by: -1) {
            if !balls.contains(where: { $0.row == r }) { return r }
        }
        return nil
    }

    private func makeTopRow() -> [Ball] {
        var row: [Ball] = []
        repeat {
            row = (0..<Self.cols).compactMap { c -> Ball? in
                guard Double.random(in: 0...1) < Self.newRowFillProbability else { return nil }
                let kind: BallKind = Double.random(in: 0...1) < Self.newRowRedProbability ? .red : .blue
                return Ball(kind: kind, row: 0, col: c)
            }
        } while row.isEmpty
        return row
    }

    // MARK: Score

    private func addScore(_ points: Int) {
        guard points > 0 else { return }
        score += points
        if score > bestScore {
            bestScore = score
            UserDefaults.standard.set(bestScore, forKey: "bestScore")
        }
    }
}
