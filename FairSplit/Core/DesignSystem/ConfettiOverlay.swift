import SwiftUI

struct ConfettiParticle: Identifiable {
    let id = UUID()
    let originX: Double
    let velocityX: Double
    let velocityY: Double
    let spin: Double
    let color: Color
    let width: Double
    let height: Double
}

struct ConfettiOverlay: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var isShowing: Bool
    @State private var particles: [ConfettiParticle] = []
    @State private var startDate: Date = .now

    var body: some View {
        if isShowing && !reduceMotion {
            TimelineView(.animation) { timeline in
                Canvas { context, size in
                    let elapsed = timeline.date.timeIntervalSince(startDate)
                    let gravity = 520.0

                    for p in particles {
                        let x = size.width * p.originX + p.velocityX * elapsed
                        let y = -10 + p.velocityY * elapsed + 0.5 * gravity * elapsed * elapsed
                        let opacity = max(0, 1.0 - max(0, elapsed - 1.5) / 1.1)

                        guard y < size.height + 40 && opacity > 0.01 else { continue }

                        var piece = context
                        piece.opacity = opacity
                        piece.translateBy(x: x, y: y)
                        piece.rotate(by: .radians(p.spin * elapsed))
                        let rect = CGRect(x: -p.width / 2, y: -p.height / 2, width: p.width, height: p.height)
                        piece.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(p.color))
                    }
                }
            }
            .allowsHitTesting(false)
            .ignoresSafeArea()
            .onAppear {
                let palette: [Color] = [
                    FSTheme.brandPrimary,
                    FSTheme.moneyPositive,
                    FSTheme.accentBlue,
                    FSTheme.accentAmber,
                    FSTheme.accentPurple,
                    FSTheme.moneyNegative
                ]
                particles = (0..<72).map { idx in
                    ConfettiParticle(
                        originX: Double.random(in: 0.15...0.85),
                        velocityX: Double.random(in: -180...180),
                        velocityY: Double.random(in: -180...120),
                        spin: Double.random(in: -7...7),
                        color: palette[idx % palette.count],
                        width: Double.random(in: 6...11),
                        height: Double.random(in: 10...16)
                    )
                }
                startDate = .now
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(2.6))
                    withAnimation(.easeOut(duration: 0.25)) {
                        isShowing = false
                    }
                }
            }
        } else if isShowing && reduceMotion {
            Color.clear
                .onAppear { isShowing = false }
        }
    }
}
