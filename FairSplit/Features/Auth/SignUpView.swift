import SwiftUI

struct SignUpView: View {
    @Environment(AppState.self) private var state
    let onBackToLogin: () -> Void

    @State private var fullName = "Kunj Patel"
    @State private var email = "kunj@example.de"
    @State private var password = "••••••••••"
    @State private var revealPassword = false
    @State private var currency: CurrencyCode = .eur
    @State private var language: AppLanguage = .en
    @State private var setupSEPANow = false
    @State private var iban = ""
    @State private var paypal = ""
    @State private var acceptedGDPR = true
    @State private var shakeTrigger: CGFloat = 0

    private var strengthScore: Int {
        var score = 0
        if password.count >= 6 { score += 1 }
        if password.count >= 8 { score += 1 }
        if password.contains(where: { $0.isUppercase || $0.isSymbol || $0.isPunctuation }) { score += 1 }
        if password.count >= 10 { score += 1 }
        return max(1, score)
    }

    private var strengthLabel: String {
        switch strengthScore {
        case 1: return "Weak"
        case 2: return "Fair"
        case 3: return "Good"
        default: return "Strong"
        }
    }

    private var strengthColor: Color {
        switch strengthScore {
        case 1: return FSTheme.moneyNegative
        case 2: return FSTheme.accentAmber
        case 3: return FSTheme.brandPrimary
        default: return FSTheme.moneyPositive
        }
    }

    var body: some View {
        ZStack {
            FSTheme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    // Header
                    VStack(alignment: .leading, spacing: 4) {
                        Text(language == .de ? "Konto erstellen" : "Create your account")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundStyle(FSTheme.textPrimary)
                        Text(language == .de
                             ? "Unbegrenzte Gruppen, Charts & Beleg-OCR — kostenlos."
                             : "Unlimited groups, charts & receipt OCR — free.")
                            .font(.system(size: 14))
                            .foregroundStyle(FSTheme.textMuted)
                    }

                    // Form Card
                    VStack(spacing: 14) {
                        iconField(icon: "person", placeholder: "Full name", text: $fullName)
                        Divider()
                        iconField(icon: "envelope", placeholder: "Email address", text: $email, keyboard: .emailAddress)
                        Divider()
                        VStack(spacing: 8) {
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
                                Button {
                                    withAnimation(MotionTokens.snappy) { revealPassword.toggle() }
                                } label: {
                                    Image(systemName: revealPassword ? "eye.slash" : "eye")
                                        .foregroundStyle(FSTheme.textMuted)
                                }
                            }

                            // Animated 4-segment Password Strength Bar
                            HStack(spacing: 6) {
                                ForEach(1...4, id: \.self) { seg in
                                    Capsule()
                                        .fill(seg <= strengthScore ? strengthColor : FSTheme.borderSubtle)
                                        .frame(height: 4)
                                        .animation(MotionTokens.snappy, value: strengthScore)
                                }
                            }
                            HStack {
                                Spacer()
                                Text(strengthLabel)
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(strengthColor)
                            }
                        }

                        // Currency & Language Row
                        HStack(spacing: 10) {
                            Menu {
                                ForEach(CurrencyCode.allCases) { code in
                                    Button(code.label) { currency = code }
                                }
                            } label: {
                                HStack {
                                    Text(currency.label)
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(FSTheme.textPrimary)
                                    Spacer()
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(FSTheme.textMuted)
                                }
                                .padding(.horizontal, 12)
                                .frame(height: 42)
                                .background(RoundedRectangle(cornerRadius: 12).fill(FSTheme.surfacePill))
                            }

                            Menu {
                                ForEach(AppLanguage.allCases) { lang in
                                    Button(lang.displayName) { language = lang }
                                }
                            } label: {
                                HStack {
                                    Text(language.displayName)
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(FSTheme.textPrimary)
                                    Spacer()
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(FSTheme.textMuted)
                                }
                                .padding(.horizontal, 12)
                                .frame(height: 42)
                                .background(RoundedRectangle(cornerRadius: 12).fill(FSTheme.surfacePill))
                            }
                        }
                    }
                    .fsCard(padding: 16)
                    .fsShake(trigger: shakeTrigger)

                    // Optional SEPA / PayPal.Me Quick Setup
                    VStack(spacing: 12) {
                        HStack(spacing: 12) {
                            Image(systemName: "creditcard.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(FSTheme.brandPrimary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Add SEPA / PayPal.Me now")
                                    .font(.system(size: 14.5, weight: .semibold))
                                    .foregroundStyle(FSTheme.textPrimary)
                                Text("Instant GiroCode QR settle-up in Germany")
                                    .font(.system(size: 12))
                                    .foregroundStyle(FSTheme.textMuted)
                            }
                            Spacer()
                            Toggle("", isOn: $setupSEPANow.animation(MotionTokens.smooth))
                                .labelsHidden()
                                .tint(FSTheme.brandPrimary)
                        }

                        if setupSEPANow {
                            VStack(spacing: 10) {
                                TextField("IBAN (e.g. DE89 3704 ...)", text: $iban)
                                    .textInputAutocapitalization(.characters)
                                    .padding(12)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(FSTheme.surfaceElevated))
                                TextField("PayPal.Me username (optional)", text: $paypal)
                                    .textInputAutocapitalization(.never)
                                    .padding(12)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(FSTheme.surfaceElevated))
                            }
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }
                    }
                    .fsCard(padding: 14)

                    // GDPR Checkbox
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        withAnimation(MotionTokens.snappy) { acceptedGDPR.toggle() }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: acceptedGDPR ? "checkmark.square.fill" : "square")
                                .font(.system(size: 20))
                                .foregroundStyle(acceptedGDPR ? FSTheme.brandPrimary : FSTheme.textMuted)
                                .symbolEffect(.bounce, value: acceptedGDPR)
                            Text("I agree to Privacy Policy (GDPR compliant) & Terms")
                                .font(.system(size: 13))
                                .foregroundStyle(FSTheme.textPrimary)
                                .multilineTextAlignment(.leading)
                        }
                    }
                    .buttonStyle(.plain)

                    // Primary CTA
                    Button {
                        createAccount()
                    } label: {
                        Text(language == .de ? "Kostenloses Konto erstellen" : "Create Free Account")
                    }
                    .buttonStyle(FSPrimaryButtonStyle(isEnabled: acceptedGDPR))

                    // Social Row
                    HStack(spacing: 12) {
                        Button {
                            state.signUp(name: fullName, email: email, currency: currency, language: language, iban: iban, paypal: paypal)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "apple.logo")
                                Text("Apple")
                            }
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(RoundedRectangle(cornerRadius: 13).fill(Color.black))
                        }
                        .buttonStyle(FSPressScaleStyle())

                        Button {
                            state.signUp(name: fullName, email: email, currency: currency, language: language, iban: iban, paypal: paypal)
                        } label: {
                            HStack(spacing: 6) {
                                Text("G")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(.blue)
                                Text("Google")
                                    .foregroundStyle(FSTheme.textPrimary)
                            }
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(RoundedRectangle(cornerRadius: 13).fill(FSTheme.surfaceCard))
                            .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(FSTheme.borderSubtle))
                        }
                        .buttonStyle(FSPressScaleStyle())
                    }

                    // Bottom Link
                    HStack(spacing: 4) {
                        Text("Already have an account?")
                            .foregroundStyle(FSTheme.textMuted)
                        Button("Log In") { onBackToLogin() }
                            .fontWeight(.bold)
                            .foregroundStyle(FSTheme.brandPrimary)
                    }
                    .font(.system(size: 14))
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                HStack(spacing: 6) {
                    Capsule().fill(FSTheme.brandPrimary).frame(width: 22, height: 6)
                    Circle().fill(setupSEPANow ? FSTheme.brandPrimary : FSTheme.borderSubtle).frame(width: 6, height: 6)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    withAnimation(MotionTokens.snappy) {
                        language = (language == .en) ? .de : .en
                    }
                } label: {
                    Text("\(language.shortLabel) / \(language == .en ? "DE" : "EN")")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(FSTheme.brandPrimary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(FSTheme.brandSoft))
                }
            }
        }
    }

    private func iconField(icon: String, placeholder: String, text: Binding<String>, keyboard: UIKeyboardType = .default) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(FSTheme.textMuted)
                .frame(width: 20)
            TextField(placeholder, text: text)
                .keyboardType(keyboard)
                .textInputAutocapitalization(keyboard == .emailAddress ? .never : .words)
                .autocorrectionDisabled(keyboard == .emailAddress)
        }
    }

    private func createAccount() {
        guard acceptedGDPR, !fullName.trimmingCharacters(in: .whitespaces).isEmpty, email.contains("@") else {
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            withAnimation(.linear(duration: 0.42)) { shakeTrigger += 1 }
            return
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        state.signUp(name: fullName, email: email, currency: currency, language: language, iban: iban, paypal: paypal)
    }
}
