import SwiftUI

struct AuthNavigationView: View {
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            LoginView(onOpenSignUp: {
                path.append("signup")
            })
            .navigationDestination(for: String.self) { dest in
                if dest == "signup" {
                    SignUpView(onBackToLogin: {
                        path.removeLast()
                    })
                }
            }
        }
    }
}

struct LoginView: View {
    @Environment(AppState.self) private var state
    let onOpenSignUp: () -> Void

    @State private var email = "kunj@example.de"
    @State private var password = "••••••••••"
    @State private var revealPassword = false
    @State private var isLoading = false
    @State private var shakeTrigger: CGFloat = 0
    @State private var errorMessage: String? = nil
    @State private var showForgotSheet = false
    @State private var showMagicLinkSheet = false
    @State private var cardAppeared = false

    var body: some View {
        ZStack(alignment: .top) {
            FSTheme.background.ignoresSafeArea()
            RadialGradient(
                colors: [FSTheme.brandPrimary.opacity(0.16), .clear],
                center: .top,
                startRadius: 10,
                endRadius: 340
            )
            .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    // Hero Section
                    VStack(spacing: 10) {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [FSTheme.brandPrimary, FSTheme.brandPrimaryDark],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 66, height: 66)
                            .shadow(color: FSTheme.brandPrimary.opacity(0.32), radius: 14, x: 0, y: 8)
                            .overlay {
                                Image(systemName: "arrow.triangle.branch")
                                    .font(.system(size: 30, weight: .bold))
                                    .foregroundStyle(.white)
                                    .rotationEffect(.degrees(-90))
                            }

                        Text("FairSplit")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(FSTheme.textPrimary)

                        Text("Split bills effortlessly. Every feature free forever.")
                            .font(.system(size: 14))
                            .foregroundStyle(FSTheme.textMuted)
                            .multilineTextAlignment(.center)

                        Text("100% Free • All Pro Unlocked")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(FSTheme.brandPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(FSTheme.brandSoft))
                    }
                    .padding(.top, 26)
                    .opacity(cardAppeared ? 1 : 0)
                    .offset(y: cardAppeared ? 0 : 12)

                    // Login Card
                    VStack(spacing: 12) {
                        // Email
                        HStack(spacing: 10) {
                            Image(systemName: "envelope")
                                .foregroundStyle(FSTheme.textMuted)
                                .frame(width: 20)
                            TextField("Email address", text: $email)
                                .textInputAutocapitalization(.never)
                                .keyboardType(.emailAddress)
                                .autocorrectionDisabled()
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: FSTheme.inputRadius).fill(FSTheme.surfaceElevated))
                        .overlay(RoundedRectangle(cornerRadius: FSTheme.inputRadius).strokeBorder(FSTheme.borderSubtle, lineWidth: 1))

                        // Password
                        HStack(spacing: 10) {
                            Image(systemName: "lock")
                                .foregroundStyle(FSTheme.textMuted)
                                .frame(width: 20)
                            Group {
                                if revealPassword {
                                    TextField("Password", text: $password)
                                } else {
                                    SecureField("Password", text: $password)
                                }
                            }
                            .textInputAutocapitalization(.never)
                            Button {
                                UISelectionFeedbackGenerator().selectionChanged()
                                withAnimation(MotionTokens.snappy) { revealPassword.toggle() }
                            } label: {
                                Image(systemName: revealPassword ? "eye.slash" : "eye")
                                    .foregroundStyle(FSTheme.textMuted)
                            }
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: FSTheme.inputRadius).fill(FSTheme.surfaceElevated))
                        .overlay(RoundedRectangle(cornerRadius: FSTheme.inputRadius).strokeBorder(FSTheme.borderSubtle, lineWidth: 1))

                        if let errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(FSTheme.moneyNegative)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .transition(.opacity)
                        }

                        HStack {
                            Spacer()
                            Button("Forgot password?") {
                                showForgotSheet = true
                            }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(FSTheme.brandPrimary)
                        }

                        Button {
                            attemptLogin()
                        } label: {
                            if isLoading {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text("Log In")
                            }
                        }
                        .buttonStyle(FSPrimaryButtonStyle(isEnabled: !isLoading))
                    }
                    .fsCard(padding: 18)
                    .fsShake(trigger: shakeTrigger)
                    .opacity(cardAppeared ? 1 : 0)
                    .offset(y: cardAppeared ? 0 : 18)

                    // Divider
                    HStack(spacing: 12) {
                        Rectangle().fill(FSTheme.borderSubtle).frame(height: 1)
                        Text("or continue with")
                            .font(.system(size: 12.5))
                            .foregroundStyle(FSTheme.textMuted)
                            .fixedSize()
                        Rectangle().fill(FSTheme.borderSubtle).frame(height: 1)
                    }

                    // Social & Magic Link Buttons
                    VStack(spacing: 10) {
                        Button {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            state.login(email: email)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "apple.logo")
                                    .font(.system(size: 17, weight: .semibold))
                                Text("Sign in with Apple")
                                    .font(.system(size: 15.5, weight: .semibold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Color.black))
                        }
                        .buttonStyle(FSPressScaleStyle())

                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            state.login(email: email)
                        } label: {
                            HStack(spacing: 8) {
                                Text("G")
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                                    .foregroundStyle(
                                        LinearGradient(
                                            colors: [.red, .yellow, .green, .blue],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                Text("Continue with Google")
                                    .font(.system(size: 15.5, weight: .semibold))
                                    .foregroundStyle(FSTheme.textPrimary)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(RoundedRectangle(cornerRadius: 14).fill(FSTheme.surfaceCard))
                            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(FSTheme.borderSubtle, lineWidth: 1))
                        }
                        .buttonStyle(FSPressScaleStyle())

                        Button {
                            showMagicLinkSheet = true
                        } label: {
                            Text("Email Magic Link")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(FSTheme.textPrimary)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 10)
                                .background(Capsule().fill(FSTheme.surfaceCard))
                                .overlay(Capsule().strokeBorder(FSTheme.borderSubtle, lineWidth: 1))
                        }
                        .buttonStyle(FSPressScaleStyle())
                        .padding(.top, 2)
                    }

                    // Trust Row
                    HStack(spacing: 6) {
                        Image(systemName: "shield")
                            .font(.system(size: 12))
                        Text("EU Frankfurt Servers • GDPR Safe • Face ID")
                            .font(.system(size: 12))
                    }
                    .foregroundStyle(FSTheme.textMuted)
                    .padding(.top, 4)

                    // Sign Up Link
                    HStack(spacing: 4) {
                        Text("Don't have an account?")
                            .foregroundStyle(FSTheme.textMuted)
                        Button("Sign Up") {
                            onOpenSignUp()
                        }
                        .fontWeight(.bold)
                        .foregroundStyle(FSTheme.brandPrimary)
                    }
                    .font(.system(size: 14))
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 20)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            withAnimation(MotionTokens.smooth) { cardAppeared = true }
        }
        .sheet(isPresented: $showForgotSheet) {
            AuthUtilitySheet(
                title: "Reset Password",
                subtitle: "Enter your email and we'll send a secure Supabase reset link.",
                buttonTitle: "Send Reset Link",
                email: email
            ) {
                showForgotSheet = false
            }
            .presentationDetents([.height(290)])
        }
        .sheet(isPresented: $showMagicLinkSheet) {
            AuthUtilitySheet(
                title: "Email Magic Link",
                subtitle: "Log in instantly with zero password — click the link sent to your inbox.",
                buttonTitle: "Send Magic Link",
                email: email
            ) {
                showMagicLinkSheet = false
            }
            .presentationDetents([.height(290)])
        }
    }

    private func attemptLogin() {
        errorMessage = nil
        guard email.contains("@"), password.count >= 4 else {
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            errorMessage = "Please enter a valid email and password."
            withAnimation(.linear(duration: 0.42)) { shakeTrigger += 1 }
            return
        }
        isLoading = true
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            isLoading = false
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            state.login(email: email)
        }
    }
}

private struct AuthUtilitySheet: View {
    let title: String
    let subtitle: String
    let buttonTitle: String
    @State var email: String
    @State private var sent = false
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(FSTheme.textPrimary)
            Text(subtitle)
                .font(.system(size: 14))
                .foregroundStyle(FSTheme.textMuted)
            TextField("Email address", text: $email)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 12).fill(FSTheme.surfaceElevated))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(FSTheme.borderSubtle))
            if sent {
                Label("Link sent! Check your inbox.", systemImage: "checkmark.circle.fill")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(FSTheme.moneyPositive)
                    .transition(.opacity)
            }
            Button {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                withAnimation(MotionTokens.bouncy) { sent = true }
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(0.9))
                    onClose()
                }
            } label: {
                Text(sent ? "Sent ✓" : buttonTitle)
            }
            .buttonStyle(FSPrimaryButtonStyle())
            Spacer()
        }
        .padding(24)
        .background(FSTheme.background)
    }
}
