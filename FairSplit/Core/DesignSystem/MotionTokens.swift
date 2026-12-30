import SwiftUI

enum MotionTokens {
    /// Crisp interactive tap / pill switch
    static let snappy = Animation.spring(response: 0.28, dampingFraction: 0.80)
    /// Cards, sheets, tab transitions, list reorders
    static let smooth = Animation.spring(response: 0.42, dampingFraction: 0.86)
    /// Playful celebratory pop (Settle Up badge, FAB tap, checkmark)
    static let bouncy = Animation.spring(response: 0.36, dampingFraction: 0.62)
    /// Continuous numeric counters (€184.50 -> €210.00)
    static let counter = Animation.easeOut(duration: 0.45)
}

/// Horizontal shake effect for wrong password / validation error
struct ShakeEffect: GeometryEffect {
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        let offset = 9 * sin(animatableData * .pi * 4)
        return ProjectionTransform(CGAffineTransform(translationX: offset, y: 0))
    }
}

/// Smooth skeleton shimmer modifier for loading states
struct ShimmerModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase: CGFloat = -1.0

    func body(content: Content) -> some View {
        content
            .overlay {
                if !reduceMotion {
                    GeometryReader { geo in
                        LinearGradient(
                            colors: [.clear, Color.white.opacity(0.45), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: geo.size.width * 0.7)
                        .offset(x: phase * geo.size.width * 1.4)
                    }
                    .clipped()
                    .allowsHitTesting(false)
                    .onAppear {
                        withAnimation(.linear(duration: 1.35).repeatForever(autoreverses: false)) {
                            phase = 1.2
                        }
                    }
                }
            }
    }
}

/// Animated rolling entrance for list cards
struct StaggerAppearModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let index: Int
    @State private var visible = false

    func body(content: Content) -> some View {
        content
            .opacity(visible || reduceMotion ? 1 : 0)
            .offset(y: visible || reduceMotion ? 0 : 14)
            .onAppear {
                guard !reduceMotion else {
                    visible = true
                    return
                }
                let delay = min(Double(index) * 0.045, 0.32)
                withAnimation(MotionTokens.smooth.delay(delay)) {
                    visible = true
                }
            }
    }
}

/// Rolling numeric currency display using iOS 17+ contentTransition(.numericText())
struct AnimatedMoneyText: View {
    let cents: Int64
    let currency: CurrencyCode
    var showSign: Bool = false
    var font: Font = .system(size: 32, weight: .bold, design: .rounded)
    var color: Color = FSTheme.textPrimary

    var body: some View {
        Text(CurrencyFormatter.format(cents: cents, currency: currency, showSign: showSign))
            .font(font)
            .monospacedDigit()
            .foregroundStyle(color)
            .contentTransition(.numericText(value: Double(cents)))
            .animation(MotionTokens.counter, value: cents)
    }
}

/// Continuous pulsing status dot (e.g., Supabase live sync)
struct PulsingDotView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var color: Color = FSTheme.moneyPositive
    var size: CGFloat = 8
    @State private var pulse = false

    var body: some View {
        ZStack {
            if !reduceMotion {
                Circle()
                    .fill(color.opacity(0.35))
                    .frame(width: size * 2.1, height: size * 2.1)
                    .scaleEffect(pulse ? 1.25 : 0.7)
                    .opacity(pulse ? 0.0 : 0.85)
            }
            Circle()
                .fill(color)
                .frame(width: size, height: size)
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 1.5).repeatForever(autoreverses: false)) {
                pulse = true
            }
        }
    }
}

extension View {
    func fsShake(trigger: CGFloat) -> some View {
        modifier(ShakeEffect(animatableData: trigger))
    }

    func fsShimmer() -> some View {
        modifier(ShimmerModifier())
    }

    func fsStaggerAppear(index: Int) -> some View {
        modifier(StaggerAppearModifier(index: index))
    }
}
