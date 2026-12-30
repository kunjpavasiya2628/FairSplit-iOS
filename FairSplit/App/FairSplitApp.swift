import SwiftUI

@main
struct FairSplitApp: App {
    @State private var appState = AppState()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ZStack {
                if appState.showSplash {
                    SplashView {
                        withAnimation(MotionTokens.smooth) {
                            appState.showSplash = false
                        }
                    }
                    .transition(.opacity.combined(with: .scale(scale: 1.04)))
                } else if !appState.isAuthenticated {
                    AuthNavigationView()
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else {
                    RootTabView()
                        .transition(.opacity)
                }

                // Face ID / Privacy Lock Overlay
                if appState.isAuthenticated && appState.isLocked {
                    faceIDLockOverlay
                        .transition(.opacity)
                }
            }
            .environment(appState)
            .preferredColorScheme(appState.isDarkMode ? .dark : .light)
            .task {
                await appState.refreshFXRates()
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .background && appState.faceIDLockEnabled && appState.isAuthenticated {
                    appState.isLocked = true
                }
            }
        }
    }

    private var faceIDLockOverlay: some View {
        ZStack {
            Rectangle().fill(.ultraThinMaterial).ignoresSafeArea()
            VStack(spacing: 20) {
                ZStack {
                    Circle()
                        .fill(FSTheme.brandSoft)
                        .frame(width: 84, height: 84)
                    Image(systemName: "faceid")
                        .font(.system(size: 38, weight: .semibold))
                        .foregroundStyle(FSTheme.brandPrimary)
                }
                Text("FairSplit Locked")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(FSTheme.textPrimary)
                Text("Unlock with \(BiometricService.biometricName()) to view your balances.")
                    .font(.system(size: 14))
                    .foregroundStyle(FSTheme.textMuted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                Button {
                    Task {
                        let ok = await BiometricService.authenticate()
                        if ok {
                            withAnimation(MotionTokens.smooth) {
                                appState.isLocked = false
                            }
                        }
                    }
                } label: {
                    Label("Unlock", systemImage: "lock.open.fill")
                }
                .buttonStyle(FSPrimaryButtonStyle())
                .padding(.horizontal, 48)
                .padding(.top, 8)
            }
        }
    }
}
