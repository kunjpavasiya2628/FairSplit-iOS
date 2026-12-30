import SwiftUI

struct SettleUpView: View {
    @Environment(AppState.self) private var state
    let groupId: UUID

    @State private var simplifyEnabled = true
    @State private var selectedTransfer: TransferSuggestion? = nil
    @State private var paymentMethod: PaymentMethod = .sepa
    @State private var amountText = "42.00"
    @State private var showGiroCodeModal = false
    @State private var copiedIBAN = false

    private var group: ExpenseGroup? { state.group(for: groupId) }

    private var rawTransfers: [TransferSuggestion] {
        state.suggestedTransfers(for: groupId, simplified: false)
    }

    private var simplifiedTransfers: [TransferSuggestion] {
        state.suggestedTransfers(for: groupId, simplified: true)
    }

    private var activeTransfers: [TransferSuggestion] {
        simplifyEnabled ? simplifiedTransfers : rawTransfers
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                // Smart Simplify Toggle Card
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(FSTheme.brandSoft)
                            .frame(width: 40, height: 40)
                        Image(systemName: "sparkles")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(FSTheme.brandPrimary)
                            .symbolEffect(.bounce, value: simplifyEnabled)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Simplify Group Debts")
                            .font(.system(size: 15.5, weight: .bold))
                            .foregroundStyle(FSTheme.textPrimary)
                        Text(simplifyEnabled
                             ? "Reduced from \(max(rawTransfers.count, activeTransfers.count)) transfers down to \(simplifiedTransfers.count)"
                             : "Showing all \(rawTransfers.count) direct pairwise balances")
                            .font(.system(size: 12.5))
                            .foregroundStyle(FSTheme.textMuted)
                    }
                    Spacer()
                    Toggle("", isOn: $simplifyEnabled.animation(MotionTokens.smooth))
                        .labelsHidden()
                        .tint(FSTheme.brandPrimary)
                }
                .fsCard(padding: 15)

                Text("Suggested Transfers")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(FSTheme.textMuted)
                    .padding(.horizontal, 4)

                // Transfers List
                VStack(spacing: 12) {
                    ForEach(activeTransfers) { transfer in
                        transferCard(transfer)
                            .transition(.asymmetric(
                                insertion: .scale(scale: 0.94).combined(with: .opacity),
                                removal: .opacity
                            ))
                    }
                    if activeTransfers.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 38))
                                .foregroundStyle(FSTheme.moneyPositive)
                            Text("All settled up!")
                                .font(.system(size: 17, weight: .bold))
                            Text("Nobody owes anything in this group.")
                                .font(.system(size: 13.5))
                                .foregroundStyle(FSTheme.textMuted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 30)
                        .fsCard()
                    }
                }

                // Expanded Record Payment Sheet Card
                if let recipient = selectedTransfer.map({ state.user(for: $0.toUserId) }) ?? state.users.first(where: { $0.id == state.jonasID }) {
                    recordPaymentCard(for: recipient)
                }
            }
            .padding(16)
        }
        .background(FSTheme.background.ignoresSafeArea())
        .navigationTitle("Settle Up & Balances")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if let first = simplifiedTransfers.first {
                selectedTransfer = first
                amountText = String(format: "%.2f", Double(first.amountCents) / 100.0)
            }
        }
        .sheet(isPresented: $showGiroCodeModal) {
            giroCodeSheet
        }
    }

    private func transferCard(_ t: TransferSuggestion) -> some View {
        let fromUser = state.user(for: t.fromUserId)
        let toUser = state.user(for: t.toUserId)
        let isToMe = t.toUserId == state.currentUser.id

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                AvatarView(user: fromUser, size: 38)
                Image(systemName: "arrow.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(isToMe ? FSTheme.moneyPositive : FSTheme.moneyNegative)
                AvatarView(user: toUser, size: 38)
                Spacer()
                if isToMe {
                    ShareLink(item: "Hey \(fromUser.shortName), quick FairSplit reminder for \(group?.name ?? "our group"): \(CurrencyFormatter.format(cents: t.amountCents)). IBAN: \(GiroCodeGenerator.formatIBAN(state.currentUser.iban))") {
                        Label("Send Reminder", systemImage: "bell")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(FSTheme.brandPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Capsule().strokeBorder(FSTheme.brandPrimary.opacity(0.6), lineWidth: 1))
                    }
                } else {
                    Button("Settle") {
                        UISelectionFeedbackGenerator().selectionChanged()
                        withAnimation(MotionTokens.smooth) {
                            selectedTransfer = t
                            amountText = String(format: "%.2f", Double(t.amountCents) / 100.0)
                        }
                    }
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(FSTheme.brandPrimary))
                }
            }

            HStack(spacing: 4) {
                Text(isToMe ? "\(fromUser.shortName) owes you" : "\(fromUser.shortName) owes \(toUser.shortName)")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(FSTheme.textPrimary)
                Text(CurrencyFormatter.format(cents: t.amountCents))
                    .font(.system(size: 15, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(isToMe ? FSTheme.moneyPositive : FSTheme.moneyNegative)
            }
        }
        .fsCard(padding: 15)
    }

    private func recordPaymentCard(for recipient: UserProfile) -> some View {
        let ibanDisplay = recipient.iban.isEmpty ? "DE89 3704 0044 0532 0130 00" : GiroCodeGenerator.formatIBAN(recipient.iban)

        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Record Payment")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(FSTheme.textPrimary)
                HStack(spacing: 6) {
                    Text("You paid \(recipient.shortName)")
                        .font(.system(size: 13.5))
                        .foregroundStyle(FSTheme.textMuted)
                    if let g = group {
                        Text("for \(g.name)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(FSTheme.textMuted)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(FSTheme.surfacePill))
                    }
                }
            }

            // Amount Input Row
            HStack {
                Text("€")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(FSTheme.textPrimary)
                TextField("0.00", text: $amountText)
                    .keyboardType(.decimalPad)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Spacer()
                Button("Full amount") {
                    if let t = selectedTransfer {
                        amountText = String(format: "%.2f", Double(t.amountCents) / 100.0)
                    }
                }
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(FSTheme.brandPrimary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(FSTheme.brandSoft))
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 14).fill(FSTheme.surfaceElevated))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(FSTheme.borderSubtle))

            // Payment Method Tiles
            HStack(spacing: 8) {
                ForEach([PaymentMethod.sepa, .paypal, .cash]) { method in
                    let selected = paymentMethod == method
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        withAnimation(MotionTokens.snappy) { paymentMethod = method }
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: method.icon)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(selected ? FSTheme.brandPrimary : FSTheme.textPrimary)
                            Text(method.title)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(selected ? FSTheme.brandPrimary : FSTheme.textPrimary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 13).fill(selected ? FSTheme.brandSoft.opacity(0.6) : FSTheme.surfaceCard))
                        .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(selected ? FSTheme.brandPrimary : FSTheme.borderSubtle, lineWidth: selected ? 1.8 : 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            // SEPA / GiroCode Info Box
            if paymentMethod == .sepa {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("IBAN: \(ibanDisplay)")
                            .font(.system(size: 13, weight: .medium, design: .monospaced))
                            .foregroundStyle(FSTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Spacer()
                        Button(copiedIBAN ? "Copied ✓" : "Copy") {
                            UIPasteboard.general.string = ibanDisplay
                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                            withAnimation { copiedIBAN = true }
                            Task { @MainActor in
                                try? await Task.sleep(for: .seconds(1.5))
                                copiedIBAN = false
                            }
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(copiedIBAN ? FSTheme.moneyPositive : FSTheme.textPrimary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(FSTheme.surfaceCard))
                        .overlay(Capsule().strokeBorder(FSTheme.borderSubtle))
                    }

                    Button {
                        showGiroCodeModal = true
                    } label: {
                        Label("Scan GiroCode QR (Sparkasse / N26 / DKB / ING)", systemImage: "qrcode")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(FSTheme.brandPrimary)
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(FSTheme.surfaceElevated))
            } else if paymentMethod == .paypal {
                let handle = recipient.paypalMeHandle.isEmpty ? "friend" : recipient.paypalMeHandle
                Link(destination: URL(string: "https://paypal.me/\(handle)/\(amountText)EUR")!) {
                    HStack {
                        Image(systemName: "arrow.up.right.square.fill")
                        Text("Open paypal.me/\(handle)/\(amountText)EUR")
                            .fontWeight(.semibold)
                    }
                    .font(.system(size: 13.5))
                    .foregroundStyle(FSTheme.accentBlue)
                    .frame(maxWidth: .infinity)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(FSTheme.accentBlue.opacity(0.1)))
                }
            }

            Button {
                let cents = CurrencyFormatter.parseCents(from: amountText) ?? 0
                guard cents > 0 else { return }
                let fromId = selectedTransfer?.fromUserId ?? state.currentUser.id
                let toId = selectedTransfer?.toUserId ?? recipient.id
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                state.recordSettlement(
                    groupId: groupId,
                    fromUserId: fromId,
                    toUserId: toId,
                    amountCents: cents,
                    method: paymentMethod,
                    note: "\(paymentMethod.title) settle-up"
                )
            } label: {
                Text("Mark as Settled")
            }
            .buttonStyle(FSPrimaryButtonStyle())
        }
        .fsCard(padding: 18)
    }

    private var giroCodeSheet: some View {
        let cents = CurrencyFormatter.parseCents(from: amountText) ?? 4200
        let payload = GiroCodeGenerator.payload(
            recipientName: "Jonas Becker",
            iban: "DE89370400440532013000",
            bic: "COBADEFFXXX",
            amountCents: cents,
            reference: "FairSplit \(group?.name ?? "Settle Up")"
        )
        return NavigationStack {
            VStack(spacing: 18) {
                Text("GiroCode SEPA QR")
                    .font(.system(size: 22, weight: .bold))
                Text("Open Sparkasse, N26, DKB, ING or Commerzbank and scan to pre-fill the transfer.")
                    .font(.system(size: 13.5))
                    .foregroundStyle(FSTheme.textMuted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                if let img = GiroCodeGenerator.qrImage(for: payload) {
                    Image(uiImage: img)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 220, height: 220)
                        .padding(16)
                        .background(RoundedRectangle(cornerRadius: 20).fill(Color.white))
                        .shadow(color: .black.opacity(0.08), radius: 14)
                }
                Text(CurrencyFormatter.format(cents: cents))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(FSTheme.brandPrimary)
                Spacer()
            }
            .padding(.top, 26)
            .background(FSTheme.background)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showGiroCodeModal = false }
                }
            }
        }
    }
}
