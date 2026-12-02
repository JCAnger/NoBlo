import SwiftUI

private let noBloPurple = Color(red: 0.47, green: 0.12, blue: 0.93)

// MARK: - Écran principal

struct ContentView: View {
    @StateObject private var game = GameModel()
    @State private var showHelp = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            VStack(spacing: 0) {
                header
                BoardView(game: game)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                footer
            }
            .frame(maxWidth: 720)

            if showHelp {
                HelpOverlay(isPresented: $showHelp)
            }
            if game.isGameOver {
                GameOverOverlay(score: game.score, best: game.bestScore) {
                    game.newGame()
                }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            scoreBlock(title: "Score", value: game.score, alignment: .leading)
            Spacer()
            Text("NoBlo")
                .font(.system(size: 40, weight: .light))
                .foregroundColor(noBloPurple)
            Spacer()
            scoreBlock(title: "Best Score", value: game.bestScore, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func scoreBlock(title: LocalizedStringKey, value: Int, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            Text(title)
                .font(.system(size: 13))
                .foregroundColor(.gray)
            Text(String(value))
                .font(.system(size: 28, weight: .heavy, design: .rounded))
                .foregroundColor(noBloPurple)
        }
        .frame(minWidth: 90, alignment: alignment == .leading ? .leading : .trailing)
    }

    private var footer: some View {
        HStack {
            Button {
                showHelp = true
            } label: {
                Image(systemName: "info.circle").font(.system(size: 24))
            }
            Spacer()
            Button {
                game.newGame()
            } label: {
                Text("New Game").font(.system(size: 19, weight: .bold))
            }
            Spacer()
            Button {
                if let url = URL(string: "https://apps.apple.com/app/id882282865?action=write-review") {
                    openURL(url)
                }
            } label: {
                Image(systemName: "star.fill").font(.system(size: 24))
            }
        }
        .foregroundColor(noBloPurple)
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
    }
}

// MARK: - Plateau

struct BoardView: View {
    @ObservedObject var game: GameModel

    var body: some View {
        GeometryReader { geo in
            // La grille occupe tout l'espace disponible : lignes plus espacées que les colonnes si l'écran est haut
            let cellW = geo.size.width / CGFloat(GameModel.cols)
            let cellH = geo.size.height / CGFloat(GameModel.rows)
            let cell = min(cellW, cellH)
            let boardWidth = cellW * CGFloat(GameModel.cols)
            let boardHeight = cellH * CGFloat(GameModel.rows)

            ZStack(alignment: .topLeading) {
                // Les trous
                ForEach(0..<GameModel.rows, id: \.self) { r in
                    ForEach(0..<GameModel.cols, id: \.self) { c in
                        HoleView()
                            .frame(width: cell * 0.36, height: cell * 0.36)
                            .position(x: (CGFloat(c) + 0.5) * cellW,
                                      y: (CGFloat(r) + 0.5) * cellH)
                    }
                }

                // Les billes
                ForEach(game.balls) { ball in
                    BallView(kind: ball.kind)
                        .frame(width: cell * 0.86, height: cell * 0.86)
                        .contentShape(Circle())
                        .gesture(
                            DragGesture(minimumDistance: 12)
                                .onEnded { value in
                                    game.move(ball.id, direction(for: value.translation))
                                }
                        )
                        .position(x: (CGFloat(ball.col) + 0.5) * cellW,
                                  y: (CGFloat(ball.row) + 0.5) * cellH)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(width: boardWidth, height: boardHeight)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func direction(for translation: CGSize) -> Direction {
        if abs(translation.width) > abs(translation.height) {
            return translation.width > 0 ? .right : .left
        }
        return translation.height > 0 ? .down : .up
    }
}

struct BallView: View {
    let kind: BallKind

    var body: some View {
        Image(kind == .red ? "ball_red" : "ball_blue")
            .resizable()
            .scaledToFit()
            .shadow(color: .black.opacity(0.35), radius: 3, x: 0, y: 2)
    }
}

struct HoleView: View {
    var body: some View {
        Circle()
            .fill(RadialGradient(colors: [Color(white: 0.86), Color(white: 0.97)],
                                 center: .center, startRadius: 0, endRadius: 22))
            .overlay(Circle().stroke(Color(white: 0.78), lineWidth: 1))
    }
}

// MARK: - Aide

struct HelpOverlay: View {
    @Binding var isPresented: Bool

    var body: some View {
        ZStack {
            Color.black.opacity(0.25)
                .ignoresSafeArea()
                .onTapGesture { isPresented = false }

            VStack(alignment: .trailing, spacing: 8) {
                Button {
                    isPresented = false
                } label: {
                    Text("Close").font(.system(size: 15, weight: .semibold))
                }
                .foregroundColor(noBloPurple)

                Text("help.text")
                    .font(.system(size: 16))
                    .multilineTextAlignment(.center)
                    .foregroundColor(noBloPurple)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .padding(16)
            .background(Color.white.opacity(0.97))
            .cornerRadius(6)
            .shadow(radius: 10)
            .padding(.horizontal, 28)
            .frame(maxWidth: 520)
        }
    }
}

// MARK: - Fin de partie

struct GameOverOverlay: View {
    let score: Int
    let best: Int
    let onNewGame: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()

            VStack(spacing: 14) {
                Text("Game Over")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundColor(noBloPurple)
                HStack(spacing: 6) {
                    Text("Score")
                    Text(String(score)).fontWeight(.heavy)
                }
                .font(.system(size: 22))
                .foregroundColor(noBloPurple)
                if score > 0 && score == best {
                    Text("New best score!")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.red)
                }
                Button(action: onNewGame) {
                    Text("New Game")
                        .font(.system(size: 20, weight: .bold))
                        .padding(.horizontal, 28)
                        .padding(.vertical, 10)
                        .background(noBloPurple)
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }
                .padding(.top, 6)
            }
            .padding(30)
            .background(Color.white)
            .cornerRadius(18)
            .shadow(radius: 12)
        }
        .transition(.opacity)
    }
}

#Preview {
    ContentView()
}
