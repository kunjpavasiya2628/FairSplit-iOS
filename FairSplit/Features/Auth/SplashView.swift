import SwiftUI

struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let onFinish: () -> Void
    @State private var scale: CGFloat = 0.72
    @State private var opacity: Double = 0
    @State private var ringScale: CGFloat = 0.75
    @State private var ringOpacity: Double = 0.8

    var body: some View {
        ZStack {
            FSTheme.background.ignoresSafeArea()
            RadialGradient(
                colors: [FSTheme.brandPrimary.opacity(0.18), .clear],
                center: .center,
                startRadius: 20,
                endRadius: 260
            )
            .ignoresSafeArea()

            VStack(spacing: 18) {
                ZStack {
                    if !reduceMotion {
                        Circle()
                            .stroke(FSTheme.brandPrimary.opacity(0.35), lineWidth: 3)
                            .frame(width: 96, height: 96)
                            .scaleEffect(ringScale)
                            .opacity(ringOpacity)
                    }
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [FSTheme.brandPrimary, FSTheme.brandPrimaryDark],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 84, height: 84)
                        .shadow(color: FSTheme.brandPrimary.opacity(0.38), radius: 18, x: 0, y: 10)
                        .overlay {
                            Image(systemName: "arrow.triangle.branch")
                                .font(.system(size: 38, weight: .bold))
                                .foregroundStyle(.white)
                                .rotationEffect(.degrees(-90))
                        }
                }
                .scaleEffect(scale)
                .opacity(opacity)

                VStack(spacing: 6) {
                    Text("FairSplit")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(FSTheme.textPrimary)
                    Text("100% Free • All Pro Unlocked")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(FSTheme.brandPrimary)
                }
                .opacity(opacity)
            }
        }
        .onAppear {
            if reduceMotion {
                scale = 1
                opacity = 1
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(350))
                    onFinish()
                }
                return
            }
            withAnimation(MotionTokens.bouncy) {
                scale = 1.0
                opacity = 1.0
            }
            withAnimation(.easeOut(duration: 1.0)) {
                ringScale = 1.75
                ringOpacity = 0.0
            }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(1050))
                onFinish()
            }
        }
    }
}
