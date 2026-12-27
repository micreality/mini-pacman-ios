import SwiftUI

struct ContentView: View {
    @StateObject private var engine = GameEngine()
    private let timer = Timer.publish(every: 0.20, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 12) {
                // Header HUD
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SCORE")
                            .font(.caption2.weight(.bold))
                            .foregroundColor(.gray)
                        Text("\(engine.score)")
                            .font(.title3.monospacedDigit().weight(.black))
                            .foregroundColor(.white)
                    }

                    Spacer()

                    VStack(alignment: .center, spacing: 2) {
                        Text("HIGH")
                            .font(.caption2.weight(.bold))
                            .foregroundColor(.gray)
                        Text("\(engine.highScore)")
                            .font(.title3.monospacedDigit().weight(.black))
                            .foregroundColor(.yellow)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("LVL \(engine.level)")
                            .font(.caption2.weight(.bold))
                            .foregroundColor(.cyan)
                        HStack(spacing: 4) {
                            ForEach(0..<max(0, engine.lives), id: \.self) { _ in
                                Circle()
                                    .fill(Color.yellow)
                                    .frame(width: 12, height: 12)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                // Maze Area
                ZStack {
                    MazeView(engine: engine)
                        .aspectRatio(CGFloat(engine.cols) / CGFloat(engine.rows), contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color(red: 0.20, green: 0.35, blue: 0.90), lineWidth: 2)
                        )
                        .gesture(swipeGesture)

                    if engine.phase != .playing {
                        statusOverlay
                    }
                }
                .padding(.horizontal, 12)

                // On-screen D-Pad + Pause/Restart Controls
                HStack(spacing: 24) {
                    VStack(spacing: 8) {
                        Button(action: { engine.togglePause() }) {
                            Image(systemName: engine.phase == .paused ? "play.fill" : "pause.fill")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(width: 44, height: 44)
                                .background(Color.white.opacity(0.14))
                                .clipShape(Circle())
                        }
                        Button(action: { engine.restart() }) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(width: 44, height: 44)
                                .background(Color.white.opacity(0.14))
                                .clipShape(Circle())
                        }
                    }

                    dPad
                }
                .padding(.bottom, 12)
            }
        }
        .onReceive(timer) { _ in
            engine.step()
        }
        .preferredColorScheme(.dark)
    }

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 12)
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                if abs(dx) > abs(dy) {
                    engine.setDesiredDirection(dx > 0 ? .right : .left)
                } else {
                    engine.setDesiredDirection(dy > 0 ? .down : .up)
                }
            }
    }

    private var dPad: some View {
        VStack(spacing: 6) {
            dPadButton(symbol: "chevron.up", direction: .up)
            HStack(spacing: 42) {
                dPadButton(symbol: "chevron.left", direction: .left)
                dPadButton(symbol: "chevron.right", direction: .right)
            }
            dPadButton(symbol: "chevron.down", direction: .down)
        }
    }

    private func dPadButton(symbol: String, direction: Direction) -> some View {
        Button {
            engine.setDesiredDirection(direction)
        } label: {
            Image(systemName: symbol)
                .font(.title3.weight(.bold))
                .foregroundColor(.yellow)
                .frame(width: 50, height: 50)
                .background(Color.white.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var statusOverlay: some View {
        VStack(spacing: 12) {
            Text(overlayTitle)
                .font(.title2.weight(.black))
                .foregroundColor(overlayColor)

            if engine.phase == .gameOver {
                Text("Final Score: \(engine.score)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
            }

            Button(action: { engine.startOrResume() }) {
                Text(overlayButtonTitle)
                    .font(.headline.weight(.bold))
                    .foregroundColor(.black)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                    .background(Color.yellow)
                    .clipShape(Capsule())
            }
        }
        .padding(24)
        .background(Color.black.opacity(0.84))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.yellow.opacity(0.6), lineWidth: 1.5)
        )
    }

    private var overlayTitle: String {
        switch engine.phase {
        case .ready: return "MINI PAC-MAN"
        case .paused: return "PAUSED"
        case .levelClear: return "LEVEL CLEAR!"
        case .gameOver: return "GAME OVER"
        case .playing: return ""
        }
    }

    private var overlayColor: Color {
        switch engine.phase {
        case .ready, .paused: return .yellow
        case .levelClear: return .green
        case .gameOver: return .red
        case .playing: return .white
        }
    }

    private var overlayButtonTitle: String {
        switch engine.phase {
        case .ready: return "PLAY"
        case .paused: return "RESUME"
        case .levelClear: return "NEXT LEVEL"
        case .gameOver: return "PLAY AGAIN"
        case .playing: return ""
        }
    }
}
