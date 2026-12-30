import SwiftUI

struct AccountView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss

    @State private var showQR = false
    @State private var exportURL: URL? = nil
    @State private var showShare = false

    var body: some View {
        @Bindable var state = state

        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    // Profile Hero Card
                    HStack(spacing: 14) {
                        AvatarView(user: state.currentUser, size: 58, showRing: true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(state.currentUser.displayName)
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(FSTheme.textPrimary)
                            Text(state.currentUser.email)
                                .font(.system(size: 13.5))
                                .foregroundStyle(FSTheme.textMuted)
                            Text("100% Free • All Features Unlocked")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(FSTheme.brandPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(FSTheme.brandSoft))
                        }
                        Spacer()
                    }
                    .fsCard(padding: 16)

                    // Payment Methods (Germany)
                    sectionHeader("PAYMENT METHODS (GERMANY)")
                    VStack(spacing: 0) {
                        settingsRow(icon: "building.columns.fill", title: "SEPA / IBAN", value: maskedIBAN(state.currentUser.iban))
                        Divider().padding(.leading, 48)
                        settingsRow(icon: "link", title: "PayPal.Me Link", value: "paypal.me/\(state.currentUser.paypalMeHandle)")
                        Divider().padding(.leading, 48)
                        Button { showQR = true } label: {
                            settingsRow(icon: "qrcode", title: "GiroCode QR", value: "Ready for instant scan")
                        }
                        .buttonStyle(.plain)
                    }
                    .background(RoundedRectangle(cornerRadius: FSTheme.cardRadius).fill(FSTheme.surfaceCard))
                    .overlay(RoundedRectangle(cornerRadius: FSTheme.cardRadius).strokeBorder(FSTheme.borderSubtle))

                    // Preferences
                    sectionHeader("PREFERENCES")
                    VStack(spacing: 0) {
                        Menu {
                            ForEach(CurrencyCode.allCases) { c in
                                Button(c.label) { state.currentUser.defaultCurrency = c }
                            }
                        } label: {
                            settingsRow(icon: "eurosign.circle", title: "Default Currency", value: state.currentUser.defaultCurrency.label)
                        }
                        Divider().padding(.leading, 48)
                        Menu {
                            ForEach(AppLanguage.allCases) { l in
                                Button(l.displayName) { state.language = l }
                            }
                        } label: {
                            settingsRow(icon: "globe", title: "App Language", value: "English / Deutsch (\(state.language.shortLabel))")
                        }
                        Divider().padding(.leading, 48)
                        HStack(spacing: 12) {
                            Image(systemName: state.isDarkMode ? "moon.fill" : "sun.max.fill")
                                .foregroundStyle(FSTheme.textPrimary)
                                .symbolEffect(.bounce, value: state.isDarkMode)
                                .frame(width: 24)
                            Text("Appearance")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(FSTheme.textPrimary)
                            Spacer()
                            Text(state.isDarkMode ? "Dark Mode" : "Light Mode")
                                .font(.system(size: 13))
                                .foregroundStyle(FSTheme.textMuted)
                            Toggle("", isOn: $state.isDarkMode.animation(MotionTokens.smooth))
                                .labelsHidden()
                                .tint(FSTheme.brandPrimary)
                        }
                        .padding(14)
                        Divider().padding(.leading, 48)
                        HStack(spacing: 12) {
                            Image(systemName: "bell")
                                .foregroundStyle(FSTheme.textPrimary)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Push Notifications")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(FSTheme.textPrimary)
                                Text("Expenses & Reminders")
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(FSTheme.textMuted)
                            }
                            Spacer()
                            Toggle("", isOn: $state.pushNotificationsEnabled)
                                .labelsHidden()
                                .tint(FSTheme.brandPrimary)
                        }
                        .padding(14)
                        Divider().padding(.leading, 48)
                        HStack(spacing: 12) {
                            Image(systemName: "faceid")
                                .foregroundStyle(FSTheme.textPrimary)
                                .frame(width: 24)
                            Text("\(BiometricService.biometricName()) App Lock")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(FSTheme.textPrimary)
                            Spacer()
                            Toggle("", isOn: $state.faceIDLockEnabled)
                                .labelsHidden()
                                .tint(FSTheme.brandPrimary)
                        }
                        .padding(14)
                    }
                    .background(RoundedRectangle(cornerRadius: FSTheme.cardRadius).fill(FSTheme.surfaceCard))
                    .overlay(RoundedRectangle(cornerRadius: FSTheme.cardRadius).strokeBorder(FSTheme.borderSubtle))

                    // Data & Sync
                    sectionHeader("DATA & SYNC")
                    VStack(spacing: 0) {
                        HStack(spacing: 12) {
                            Image(systemName: "cloud")
                                .foregroundStyle(FSTheme.textPrimary)
                                .frame(width: 24)
                            Text("Cloud Sync (Supabase)")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(FSTheme.textPrimary)
                            Spacer()
                            PulsingDotView(color: FSTheme.moneyPositive, size: 7)
                            Text(state.syncStatusText)
                                .font(.system(size: 12.5))
                                .foregroundStyle(FSTheme.textMuted)
                        }
                        .padding(14)
                        Divider().padding(.leading, 48)
                        Menu {
                            Button("Export JSON (Full GDPR Backup)") { exportJSON() }
                            Button("Export CSV (Excel / Numbers)") { exportCSV() }
                        } label: {
                            settingsRow(icon: "square.and.arrow.up", title: "Export Full Backup", value: "CSV / PDF / JSON")
                        }
                    }
                    .background(RoundedRectangle(cornerRadius: FSTheme.cardRadius).fill(FSTheme.surfaceCard))
                    .overlay(RoundedRectangle(cornerRadius: FSTheme.cardRadius).strokeBorder(FSTheme.borderSubtle))

                    // Sign Out
                    Button(role: .destructive) {
                        dismiss()
                        state.signOut()
                    } label: {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 14).fill(FSTheme.surfaceCard))
                            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(FSTheme.borderSubtle))
                    }
                    .padding(.top, 4)
                }
                .padding(16)
            }
            .background(FSTheme.background.ignoresSafeArea())
            .navigationTitle("Account")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 14) {
                        Button { showQR = true } label: {
                            Image(systemName: "qrcode")
                                .foregroundStyle(FSTheme.textPrimary)
                        }
                        Button("Done") { dismiss() }
                            .fontWeight(.bold)
                            .foregroundStyle(FSTheme.brandPrimary)
                    }
                }
            }
            .sheet(isPresented: $showQR) {
                InviteQRModal(
                    title: "My GiroCode / Invite QR",
                    code: "KUNJ2026",
                    urlString: GiroCodeGenerator.payload(
                        recipientName: state.currentUser.displayName,
                        iban: state.currentUser.iban,
                        bic: state.currentUser.bic,
                        amountCents: 0,
                        reference: "FairSplit"
                    )
                )
            }
            .sheet(isPresented: $showShare) {
                if let url = exportURL { ShareSheet(items: [url]) }
            }
        }
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11.5, weight: .bold))
            .foregroundStyle(FSTheme.textMuted)
            .padding(.leading, 6)
    }

    private func settingsRow(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(FSTheme.textPrimary)
                .frame(width: 24)
            Text(title)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(FSTheme.textPrimary)
            Spacer()
            Text(value)
                .font(.system(size: 13))
                .foregroundStyle(FSTheme.textMuted)
                .lineLimit(1)
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(FSTheme.textMuted.opacity(0.7))
        }
        .padding(14)
    }

    private func maskedIBAN(_ iban: String) -> String {
        guard iban.count >= 10 else { return iban.isEmpty ? "Not set" : iban }
        return "\(iban.prefix(4)) •••• \(iban.suffix(6))"
    }

    private func exportJSON() {
        if let url = try? ExportService.exportJSON(
            expenses: state.expenses,
            groups: state.groups,
            settlements: state.settlements,
            users: state.users
        ) {
            exportURL = url
            showShare = true
        }
    }

    private func exportCSV() {
        if let url = try? ExportService.exportCSV(
            expenses: state.expenses,
            groups: state.groups,
            users: state.users
        ) {
            exportURL = url
            showShare = true
        }
    }
}
