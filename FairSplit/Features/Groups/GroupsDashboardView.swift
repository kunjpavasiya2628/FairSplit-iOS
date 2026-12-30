import SwiftUI

enum GroupFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case active = "Active"
    case wg = "WG"
    case trips = "Trips"
    case settled = "Settled"
    var id: String { rawValue }
}

struct GroupsDashboardView: View {
    @Environment(AppState.self) private var state
    @Namespace private var filterNS

    @State private var selectedFilter: GroupFilter = .all
    @State private var searchText = ""
    @State private var showSearch = false
    @State private var showNewGroupSheet = false

    private var filteredGroups: [ExpenseGroup] {
        state.groups.filter { g in
            let matchesSearch = searchText.isEmpty || g.name.localizedCaseInsensitiveContains(searchText)
            let bal = state.myBalance(in: g.id)
            let matchesFilter: Bool
            switch selectedFilter {
            case .all: matchesFilter = true
            case .active: matchesFilter = bal != 0
            case .wg: matchesFilter = g.type == .home
            case .trips: matchesFilter = g.type == .trip
            case .settled: matchesFilter = bal == 0
            }
            return matchesSearch && matchesFilter
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    // Search bar (animated reveal)
                    if showSearch {
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass").foregroundStyle(FSTheme.textMuted)
                            TextField("Search groups...", text: $searchText)
                            if !searchText.isEmpty {
                                Button { searchText = "" } label: {
                                    Image(systemName: "xmark.circle.fill").foregroundStyle(FSTheme.textMuted)
                                }
                            }
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 14).fill(FSTheme.surfaceCard))
                        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(FSTheme.borderSubtle))
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    // Overall Balance Hero Card
                    overallSummaryCard

                    // Sliding Filter Chips
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(GroupFilter.allCases) { chip in
                                let active = selectedFilter == chip
                                Button {
                                    UISelectionFeedbackGenerator().selectionChanged()
                                    withAnimation(MotionTokens.snappy) { selectedFilter = chip }
                                } label: {
                                    Text(chip.rawValue)
                                        .font(.system(size: 13.5, weight: active ? .semibold : .medium))
                                        .foregroundStyle(active ? .white : FSTheme.textPrimary)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 8)
                                        .background {
                                            if active {
                                                Capsule()
                                                    .fill(FSTheme.brandPrimary)
                                                    .matchedGeometryEffect(id: "GROUP_FILTER_CHIP", in: filterNS)
                                            } else {
                                                Capsule()
                                                    .fill(FSTheme.surfaceCard)
                                                    .overlay(Capsule().strokeBorder(FSTheme.borderSubtle))
                                            }
                                        }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Groups List
                    LazyVStack(spacing: 12) {
                        ForEach(Array(filteredGroups.enumerated()), id: \.element.id) { idx, group in
                            NavigationLink {
                                GroupDetailView(groupId: group.id)
                            } label: {
                                groupCard(group)
                            }
                            .buttonStyle(FSPressScaleStyle())
                            .fsStaggerAppear(index: idx)
                        }
                    }

                    if filteredGroups.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "tray")
                                .font(.system(size: 32))
                                .foregroundStyle(FSTheme.textMuted)
                            Text("No groups match this filter")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(FSTheme.textMuted)
                        }
                        .padding(.vertical, 40)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .background(FSTheme.background.ignoresSafeArea())
            .refreshable {
                await state.refreshFXRates()
                state.showToast("Balances synced!")
            }
            .navigationTitle("Groups")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 10) {
                        Button {
                            withAnimation(MotionTokens.snappy) { showSearch.toggle() }
                        } label: {
                            Image(systemName: "magnifyingglass")
                                .foregroundStyle(FSTheme.textPrimary)
                        }

                        Button {
                            state.showAccountSheet = true
                        } label: {
                            AvatarView(user: state.currentUser, size: 30, showRing: true)
                        }

                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            showNewGroupSheet = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "plus")
                                Text("New")
                            }
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(FSTheme.brandPrimary))
                        }
                    }
                }
            }
            .sheet(isPresented: $showNewGroupSheet) {
                NewGroupSheet()
                    .environment(state)
            }
        }
    }

    private var overallSummaryCard: some View {
        let total = state.totalOverallBalance()
        let owedToMe = state.totalOwedToMe()
        let iOwe = state.totalIOwe()

        return VStack(alignment: .leading, spacing: 10) {
            Text(total >= 0 ? "Overall, you are owed" : "Overall, you owe")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(FSTheme.textMuted)

            AnimatedMoneyText(
                cents: abs(total),
                currency: .eur,
                font: .system(size: 34, weight: .bold, design: .rounded),
                color: total >= 0 ? FSTheme.moneyPositive : FSTheme.moneyNegative
            )

            HStack(spacing: 10) {
                Text("Owed to you: \(CurrencyFormatter.format(cents: owedToMe))")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(FSTheme.moneyPositive)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(FSTheme.moneyPositiveBg))

                Text("You owe: \(CurrencyFormatter.format(cents: iOwe))")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(FSTheme.moneyNegative)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(FSTheme.moneyNegativeBg))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(FSTheme.surfaceCard)
                .overlay(alignment: .top) {
                    LinearGradient(
                        colors: [FSTheme.brandPrimary.opacity(0.65), FSTheme.brandPrimary.opacity(0.08)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(height: 5)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 20, topTrailingRadius: 20))
                }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(FSTheme.borderSubtle.opacity(0.7), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 12, x: 0, y: 5)
    }

    private func groupCard(_ group: ExpenseGroup) -> some View {
        let balance = state.myBalance(in: group.id)
        let transfers = state.suggestedTransfers(for: group.id, simplified: group.simplifyDebts)
            .filter { $0.fromUserId == state.currentUser.id || $0.toUserId == state.currentUser.id }
            .prefix(2)

        return HStack(alignment: .top, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(hex: group.colorHex))
                Image(systemName: group.iconName)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 48, height: 48)

            VStack(alignment: .leading, spacing: 4) {
                Text(group.name)
                    .font(.system(size: 16.5, weight: .bold))
                    .foregroundStyle(FSTheme.textPrimary)

                HStack(spacing: 5) {
                    Text("\(group.memberIds.count) members •")
                        .foregroundStyle(FSTheme.textMuted)
                    if balance > 0 {
                        Text("you are owed \(CurrencyFormatter.format(cents: balance, currency: group.defaultCurrency))")
                            .foregroundStyle(FSTheme.moneyPositive)
                            .fontWeight(.semibold)
                    } else if balance < 0 {
                        Text("you owe \(CurrencyFormatter.format(cents: abs(balance), currency: group.defaultCurrency))")
                            .foregroundStyle(FSTheme.moneyNegative)
                            .fontWeight(.semibold)
                    } else {
                        Text("settled up")
                            .foregroundStyle(FSTheme.textMuted)
                    }
                }
                .font(.system(size: 13))

                if !transfers.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(Array(transfers)) { t in
                            if t.toUserId == state.currentUser.id {
                                Text("\(state.user(for: t.fromUserId).shortName) owes you \(CurrencyFormatter.format(cents: t.amountCents))")
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(FSTheme.textMuted)
                            } else {
                                Text("You owe \(state.user(for: t.toUserId).shortName) \(CurrencyFormatter.format(cents: t.amountCents))")
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(FSTheme.textMuted)
                            }
                        }
                    }
                    .padding(.top, 2)
                }
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(FSTheme.textMuted.opacity(0.6))
                .padding(.top, 6)
        }
        .fsCard(padding: 15)
    }
}

private struct NewGroupSheet: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var groupType: GroupType = .home
    @State private var currency: CurrencyCode = .eur
    @State private var selectedMembers: Set<UUID> = []

    var body: some View {
        NavigationStack {
            Form {
                Section("Group Info") {
                    TextField("e.g. WG Berlin, Lisbon Trip", text: $name)
                    Picker("Type", selection: $groupType) {
                        ForEach(GroupType.allCases) { type in
                            Label(type.title, systemImage: type.defaultIcon).tag(type)
                        }
                    }
                    Picker("Currency", selection: $currency) {
                        ForEach(CurrencyCode.allCases) { c in
                            Text(c.label).tag(c)
                        }
                    }
                }

                Section("Add Friends") {
                    ForEach(state.users.filter { $0.id != state.currentUser.id }) { user in
                        Button {
                            if selectedMembers.contains(user.id) {
                                selectedMembers.remove(user.id)
                            } else {
                                selectedMembers.insert(user.id)
                            }
                        } label: {
                            HStack {
                                AvatarView(user: user, size: 32)
                                Text(user.displayName).foregroundStyle(FSTheme.textPrimary)
                                Spacer()
                                Image(systemName: selectedMembers.contains(user.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selectedMembers.contains(user.id) ? FSTheme.brandPrimary : FSTheme.textMuted)
                            }
                        }
                    }
                }
            }
            .navigationTitle("New Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        state.createGroup(name: name, type: groupType, currency: currency, memberIds: Array(selectedMembers))
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                    .fontWeight(.bold)
                }
            }
        }
    }
}
