import SwiftUI

enum ActivityFilter: String, CaseIterable, Identifiable {
    case all = "All Activity"
    case expenses = "Expenses"
    case settlements = "Settlements"
    case comments = "Comments"
    case edits = "Edits"
    var id: String { rawValue }
}

struct ActivityView: View {
    @Environment(AppState.self) private var state
    @Namespace private var activityNS
    @State private var selectedFilter: ActivityFilter = .all
    @State private var showInviteQR = false

    private var filtered: [ActivityItem] {
        state.activities.filter { item in
            switch selectedFilter {
            case .all: return true
            case .expenses: return item.kind == .expenseAdded || item.kind == .recurring
            case .settlements: return item.kind == .settlement
            case .comments: return item.kind == .comment
            case .edits: return item.kind == .expenseEdited || item.kind == .expenseDeleted || item.kind == .expenseRestored
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    // Sliding Filter Pills
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(ActivityFilter.allCases) { chip in
                                let active = selectedFilter == chip
                                Button {
                                    UISelectionFeedbackGenerator().selectionChanged()
                                    withAnimation(MotionTokens.snappy) { selectedFilter = chip }
                                } label: {
                                    Text(chip.rawValue)
                                        .font(.system(size: 13, weight: active ? .semibold : .medium))
                                        .foregroundStyle(active ? .white : FSTheme.textPrimary)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background {
                                            if active {
                                                Capsule()
                                                    .fill(FSTheme.brandPrimary)
                                                    .matchedGeometryEffect(id: "ACT_FILTER", in: activityNS)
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

                    // Feed Rows
                    ForEach(Array(filtered.enumerated()), id: \.element.id) { idx, item in
                        activityCard(item)
                            .fsStaggerAppear(index: idx)
                    }

                    // Invite Banner Card
                    HStack(spacing: 12) {
                        Image(systemName: "qrcode")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(FSTheme.brandPrimary)
                        Text("Add Friends via Link or QR")
                            .font(.system(size: 14.5, weight: .bold))
                            .foregroundStyle(FSTheme.textPrimary)
                        Spacer()
                        Button("Share") {
                            showInviteQR = true
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(FSTheme.brandPrimary))
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 16).fill(FSTheme.brandSoft))
                    .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(FSTheme.brandPrimary.opacity(0.28)))
                    .padding(.top, 4)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .background(FSTheme.background.ignoresSafeArea())
            .navigationTitle("Activity")
            .sheet(isPresented: $showInviteQR) {
                InviteQRModal(
                    title: "Add Friends on FairSplit",
                    code: "KUNJ2026",
                    urlString: "fairsplit://friend/KUNJ2026"
                )
            }
        }
    }

    private func activityCard(_ item: ActivityItem) -> some View {
        let style = iconStyle(for: item.kind)
        return HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle().fill(style.color.opacity(0.14))
                Image(systemName: style.icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(style.color)
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.headline)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(FSTheme.textPrimary)
                Text(item.subtitle)
                    .font(.system(size: 12.5))
                    .foregroundStyle(
                        item.isPositive == true
                            ? FSTheme.moneyPositive
                            : item.isPositive == false
                                ? FSTheme.moneyNegative
                                : FSTheme.textMuted
                    )

                if item.kind == .expenseDeleted, let eid = item.entityId {
                    Button("Restore Expense") {
                        state.toggleDeleteExpense(eid)
                    }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(FSTheme.brandPrimary)
                    .padding(.top, 3)
                }
            }
            Spacer()
        }
        .fsCard(padding: 14)
    }

    private func iconStyle(for kind: ActivityKind) -> (icon: String, color: Color) {
        switch kind {
        case .expenseAdded: return ("doc.text.fill", FSTheme.moneyPositive)
        case .expenseEdited: return ("pencil", FSTheme.accentAmber)
        case .expenseDeleted: return ("trash.fill", FSTheme.moneyNegative)
        case .expenseRestored: return ("arrow.uturn.backward", FSTheme.brandPrimary)
        case .settlement: return ("checkmark.circle.fill", FSTheme.brandPrimary)
        case .comment: return ("bubble.left.fill", FSTheme.accentBlue)
        case .recurring: return ("repeat", FSTheme.accentPurple)
        }
    }
}
