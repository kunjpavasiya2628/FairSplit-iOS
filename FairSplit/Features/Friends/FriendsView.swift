import SwiftUI

struct FriendsView: View {
    @Environment(AppState.self) private var state
    @State private var showAddFriendSheet = false
    @State private var showInviteQR = false
    @State private var newName = ""
    @State private var newEmail = ""

    private var friends: [UserProfile] {
        state.users.filter { $0.id != state.currentUser.id }
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    // Net Summary Card
                    let total = state.totalOverallBalance()
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(total >= 0 ? "Friends owe you" : "You owe friends")
                                .font(.system(size: 13.5))
                                .foregroundStyle(FSTheme.textMuted)
                            AnimatedMoneyText(
                                cents: abs(total),
                                currency: .eur,
                                font: .system(size: 28, weight: .bold, design: .rounded),
                                color: total >= 0 ? FSTheme.moneyPositive : FSTheme.moneyNegative
                            )
                        }
                        Spacer()
                        Button {
                            showInviteQR = true
                        } label: {
                            Label("QR", systemImage: "qrcode")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(FSTheme.brandPrimary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(FSTheme.brandSoft))
                        }
                    }
                    .fsCard()

                    // Friend Rows
                    ForEach(Array(friends.enumerated()), id: \.element.id) { idx, friend in
                        let bal = state.balanceWithFriend(friend.id)
                        HStack(spacing: 12) {
                            AvatarView(user: friend, size: 42)
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(friend.displayName)
                                        .font(.system(size: 15.5, weight: .semibold))
                                        .foregroundStyle(FSTheme.textPrimary)
                                    if friend.isGhost {
                                        Text("Invited")
                                            .font(.system(size: 10.5, weight: .semibold))
                                            .foregroundStyle(FSTheme.accentAmber)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Capsule().fill(FSTheme.accentAmber.opacity(0.14)))
                                    }
                                }
                                Text(friend.email)
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(FSTheme.textMuted)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                if bal > 0 {
                                    Text("owes you").font(.system(size: 11)).foregroundStyle(FSTheme.textMuted)
                                    Text(CurrencyFormatter.format(cents: bal))
                                        .font(.system(size: 14.5, weight: .bold))
                                        .monospacedDigit()
                                        .foregroundStyle(FSTheme.moneyPositive)
                                } else if bal < 0 {
                                    Text("you owe").font(.system(size: 11)).foregroundStyle(FSTheme.textMuted)
                                    Text(CurrencyFormatter.format(cents: abs(bal)))
                                        .font(.system(size: 14.5, weight: .bold))
                                        .monospacedDigit()
                                        .foregroundStyle(FSTheme.moneyNegative)
                                } else {
                                    Text("settled up")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(FSTheme.textMuted)
                                }
                            }
                        }
                        .fsCard(padding: 14)
                        .fsStaggerAppear(index: idx)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .background(FSTheme.background.ignoresSafeArea())
            .navigationTitle("Friends")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddFriendSheet = true
                    } label: {
                        Image(systemName: "person.badge.plus")
                            .foregroundStyle(FSTheme.brandPrimary)
                    }
                }
            }
            .sheet(isPresented: $showAddFriendSheet) {
                NavigationStack {
                    Form {
                        Section("Add Roommate / Friend") {
                            TextField("Full name", text: $newName)
                            TextField("Email (optional)", text: $newEmail)
                                .keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never)
                        }
                        Text("If they haven't installed FairSplit yet, they'll be added as a ghost member and auto-claimed when they sign up via your invite link.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(FSTheme.textMuted)
                    }
                    .navigationTitle("Add Friend")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showAddFriendSheet = false } }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Add") {
                                state.addFriend(name: newName, email: newEmail)
                                newName = ""
                                newEmail = ""
                                showAddFriendSheet = false
                            }
                            .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                    }
                }
                .presentationDetents([.height(300)])
            }
            .sheet(isPresented: $showInviteQR) {
                InviteQRModal(title: "My FairSplit QR", code: "KUNJ2026", urlString: "fairsplit://friend/KUNJ2026")
            }
        }
    }
}
