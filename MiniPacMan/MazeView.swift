import SwiftUI

struct MazeView: View {
    @ObservedObject var engine: GameEngine

    var body: some View {
        Canvas { context, size in
            guard !engine.grid.isEmpty else { return }

            let cellW = size.width / CGFloat(engine.cols)
            let cellH = size.height / CGFloat(engine.rows)
            let cell = min(cellW, cellH)
            let offsetX = (size.width - cell * CGFloat(engine.cols)) / 2
            let offsetY = (size.height - cell * CGFloat(engine.rows)) / 2

            // Draw maze walls, dots, and power pellets
            for row in 0..<engine.rows {
                for col in 0..<engine.cols {
                    let tile = engine.grid[row][col]
                    let rect = CGRect(
                        x: offsetX + CGFloat(col) * cell,
                        y: offsetY + CGFloat(row) * cell,
                        width: cell,
                        height: cell
                    )

                    switch tile {
                    case .wall:
                        let inset = cell * 0.08
                        let wallRect = rect.insetBy(dx: inset, dy: inset)
                        let path = Path(roundedRect: wallRect, cornerRadius: cell * 0.22)
                        context.fill(path, with: .color(Color(red: 0.10, green: 0.20, blue: 0.85)))
                        context.stroke(
                            path,
                            with: .color(Color(red: 0.35, green: 0.55, blue: 1.0)),
                            lineWidth: max(1, cell * 0.06)
                        )
                    case .dot:
                        let d = cell * 0.20
                        let dotRect = CGRect(
                            x: rect.midX - d / 2,
                            y: rect.midY - d / 2,
                            width: d,
                            height: d
                        )
                        context.fill(Path(ellipseIn: dotRect), with: .color(Color(red: 1.0, green: 0.88, blue: 0.65)))
                    case .powerPellet:
                        let d = cell * 0.46
                        let pelletRect = CGRect(
                            x: rect.midX - d / 2,
                            y: rect.midY - d / 2,
                            width: d,
                            height: d
                        )
                        context.fill(Path(ellipseIn: pelletRect), with: .color(.yellow))
                    case .empty:
                        break
                    }
                }
            }

            // Draw Pac-Man
            let pacCenter = CGPoint(
                x: offsetX + (CGFloat(engine.pacman.x) + 0.5) * cell,
                y: offsetY + (CGFloat(engine.pacman.y) + 0.5) * cell
            )
            let pacRadius = cell * 0.42
            let mouthAngle: Double = engine.mouthOpen ? 0.28 * .pi : 0.04 * .pi
            let baseAngle = engine.pacmanDirection.angleRadians

            var pacPath = Path()
            pacPath.move(to: pacCenter)
            pacPath.addArc(
                center: pacCenter,
                radius: pacRadius,
                startAngle: Angle(radians: baseAngle + mouthAngle),
                endAngle: Angle(radians: baseAngle + 2 * .pi - mouthAngle),
                clockwise: false
            )
            pacPath.closeSubpath()
            context.fill(pacPath, with: .color(.yellow))

            // Draw Ghosts
            for ghost in engine.ghosts {
                let gx = offsetX + (CGFloat(ghost.position.x) + 0.5) * cell
                let gy = offsetY + (CGFloat(ghost.position.y) + 0.5) * cell
                let r = cell * 0.40

                let bodyColor: Color
                switch ghost.state {
                case .frightened:
                    let flashing = engine.frightenedTicks < 8 && engine.frightenedTicks % 2 == 0
                    bodyColor = flashing ? .white : Color(red: 0.12, green: 0.25, blue: 0.95)
                case .eaten:
                    bodyColor = .clear
                case .normal:
                    bodyColor = ghostColor(for: ghost.id)
                }

                if ghost.state != .eaten {
                    var body = Path()
                    body.addArc(
                        center: CGPoint(x: gx, y: gy - r * 0.15),
                        radius: r,
                        startAngle: .degrees(180),
                        endAngle: .degrees(0),
                        clockwise: false
                    )
                    let bottomY = gy + r * 0.85
                    let wave = r * 0.22
                    body.addLine(to: CGPoint(x: gx + r, y: bottomY))
                    body.addLine(to: CGPoint(x: gx + r * 0.5, y: bottomY - wave))
                    body.addLine(to: CGPoint(x: gx, y: bottomY))
                    body.addLine(to: CGPoint(x: gx - r * 0.5, y: bottomY - wave))
                    body.addLine(to: CGPoint(x: gx - r, y: bottomY))
                    body.closeSubpath()
                    context.fill(body, with: .color(bodyColor))
                }

                // Draw Ghost Eyes
                let eyeRadius = r * 0.26
                let pupilRadius = r * 0.13
                let eyeOffsetX = r * 0.34
                let eyeOffsetY = -r * 0.18
                let lookX = CGFloat(ghost.direction.dx) * r * 0.10
                let lookY = CGFloat(ghost.direction.dy) * r * 0.10

                for side in [-1.0, 1.0] {
                    let ex = gx + CGFloat(side) * eyeOffsetX
                    let ey = gy + eyeOffsetY
                    let eyeRect = CGRect(
                        x: ex - eyeRadius,
                        y: ey - eyeRadius,
                        width: eyeRadius * 2,
                        height: eyeRadius * 2
                    )
                    context.fill(Path(ellipseIn: eyeRect), with: .color(.white))

                    let pupilColor: Color = (ghost.state == .frightened) ? .yellow : Color(red: 0.05, green: 0.15, blue: 0.85)
                    let pupilRect = CGRect(
                        x: ex + lookX - pupilRadius,
                        y: ey + lookY - pupilRadius,
                        width: pupilRadius * 2,
                        height: pupilRadius * 2
                    )
                    context.fill(Path(ellipseIn: pupilRect), with: .color(pupilColor))
                }
            }
        }
        .background(Color.black)
    }

    private func ghostColor(for id: Int) -> Color {
        switch id {
        case 0: return Color(red: 1.0, green: 0.20, blue: 0.20)   // Blinky (Red)
        case 1: return Color(red: 1.0, green: 0.65, blue: 0.85)   // Pinky (Pink)
        case 2: return Color(red: 0.20, green: 0.90, blue: 1.0)   // Inky (Cyan)
        default: return Color(red: 1.0, green: 0.68, blue: 0.20)  // Clyde (Orange)
        }
    }
}
