import SwiftUI

struct GroupDetailView: View {
    @Environment(AppState.self) private var state
    let groupId: UUID

    @State private var showSettleUp = false
    @State private var showInviteSheet = false
    @State private var exportURL: URL? = nil
    @State private var showShareExport = false
    @State private var selectedExpense: Expense? = nil

    private var group: ExpenseGroup? { state.group(for: groupId) }

    private var groupExpenses: [Expense] { state.expenses(for: groupId) }

    private var groupedByMonth: [(String, [Expense])] {
        let df = DateFormatter()
        df.dateFormat = "MMMM yyyy"
        let dict = Dictionary(grouping: groupExpenses) { df.string(from: $0.date) }
        return dict.sorted { lhs, rhs in
            (lhs.value.first?.date ?? .distantPast) > (rhs.value.first?.date ?? .distantPast)
        }
    }

    var body: some View {
        if let group {
            let balance = state.myBalance(in: group.id)
            let members = group.memberIds.map { state.user(for: $0) }

            ZStack(alignment: .bottomTrailing) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        // Hero Header Card
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 8) {
                                        Text(group.name)
                                            .font(.system(size: 28, weight: .bold, design: .rounded))
                                            .foregroundStyle(FSTheme.textPrimary)
                                        Image(systemName: group.iconName)
                                            .font(.system(size: 14))
                                            .foregroundStyle(FSTheme.brandPrimary)
                                            .padding(6)
                                            .background(Circle().fill(FSTheme.brandSoft))
                                    }
                                    Text("\(members.count) roommates • \(group.defaultCurrency.label)")
                                        .font(.system(size: 13.5))
                                        .foregroundStyle(FSTheme.textMuted)
                                }
                                Spacer()
                                OverlappingAvatarsView(users: members, size: 30)
                            }

                            HStack(spacing: 6) {
                                Image(systemName: balance >= 0 ? "arrow.up.right" : "arrow.down.right")
                                    .font(.system(size: 13, weight: .bold))
                                Text(balance > 0
                                     ? "Overall you are owed \(CurrencyFormatter.format(cents: balance))"
                                     : balance < 0
                                        ? "Overall you owe \(CurrencyFormatter.format(cents: abs(balance)))"
                                        : "You are all settled up!")
                                    .font(.system(size: 13.5, weight: .semibold))
                            }
                            .foregroundStyle(balance >= 0 ? FSTheme.moneyPositive : FSTheme.moneyNegative)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 12).fill(balance >= 0 ? FSTheme.moneyPositiveBg : FSTheme.moneyNegativeBg))
                        }
                        .padding(16)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Color(hex: group.colorHex).opacity(0.14), FSTheme.surfaceCard],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                        )
                        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(FSTheme.borderSubtle.opacity(0.7)))

                        // Quick Action Pills
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                actionPill("Settle up", filled: true) { showSettleUp = true }
                                actionPill("Balances") { showSettleUp = true }
                                actionPill("Charts") { state.selectedTab = .charts }
                                actionPill("Export") { exportGroupCSV(group) }
                                actionPill("Invite") { showInviteSheet = true }
                            }
                        }

                        // Monthly Expense List
                        ForEach(groupedByMonth, id: \.0) { month, items in
                            let monthTotal = items.reduce(Int64(0)) { $0 + ($1.isRefund ? -$1.amountCents : $1.amountCents) }
                            VStack(spacing: 10) {
                                HStack {
                                    Text(month)
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(FSTheme.textPrimary)
                                    Spacer()
                                    Text("Total: \(CurrencyFormatter.format(cents: max(0, monthTotal)))")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(FSTheme.textMuted)
                                        .monospacedDigit()
                                }
                                .padding(.top, 4)

                                ForEach(Array(items.enumerated()), id: \.element.id) { idx, expense in
                                    Button {
                                        selectedExpense = expense
                                    } label: {
                                        expenseRow(expense)
                                    }
                                    .buttonStyle(FSPressScaleStyle())
                                    .fsStaggerAppear(index: idx)
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            state.toggleDeleteExpense(expense.id)
                                        } label: {
                                            Label("Delete Expense", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 84)
                }
                .background(FSTheme.background.ignoresSafeArea())

                // Floating Add Expense Button inside Group
                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    state.preselectedGroupForNewExpense = group.id
                    state.showAddExpenseSheet = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 54, height: 54)
                        .background(Circle().fill(FSTheme.brandPrimary))
                        .shadow(color: FSTheme.brandPrimary.opacity(0.38), radius: 10, x: 0, y: 5)
                }
                .buttonStyle(FSPressScaleStyle())
                .padding(.trailing, 20)
                .padding(.bottom, 16)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showInviteSheet = true } label: {
                        Image(systemName: "gearshape")
                            .foregroundStyle(FSTheme.textPrimary)
                    }
                }
            }
            .navigationDestination(isPresented: $showSettleUp) {
                SettleUpView(groupId: group.id)
            }
            .sheet(item: $selectedExpense) { exp in
                ExpenseDetailSheet(expenseId: exp.id)
                    .environment(state)
            }
            .sheet(isPresented: $showInviteSheet) {
                InviteQRModal(
                    title: "Invite to \(group.name)",
                    code: group.inviteCode,
                    urlString: "fairsplit://join/\(group.inviteCode)"
                )
            }
            .sheet(isPresented: $showShareExport) {
                if let url = exportURL {
                    ShareSheet(items: [url])
                }
            }
        }
    }

    private func actionPill(_ title: String, filled: Bool = false, action: @escaping () -> Void) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            Text(title)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(filled ? .white : FSTheme.textPrimary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    Capsule().fill(filled ? FSTheme.brandPrimary : FSTheme.surfaceCard)
                )
                .overlay(
                    Capsule().strokeBorder(filled ? .clear : FSTheme.borderSubtle, lineWidth: 1)
                )
        }
        .buttonStyle(FSPressScaleStyle())
    }

    private func expenseRow(_ expense: Expense) -> some View {
        let mine = state.myShare(in: expense)
        let payerName = expense.payers.count > 1
            ? "\(expense.payers.count) people paid"
            : "\(expense.payers.first?.userId == state.currentUser.id ? "You" : state.user(for: expense.payers.first?.userId ?? state.currentUser.id).shortName) \(expense.isRefund ? "received" : "paid")"
        let dayDF = DateFormatter()
        dayDF.dateFormat = "dd"
        let monDF = DateFormatter()
        monDF.dateFormat = "MMM"

        return HStack(spacing: 12) {
            VStack(spacing: 0) {
                Text(monDF.string(from: expense.date))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(FSTheme.textMuted)
                Text(dayDF.string(from: expense.date))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(FSTheme.textPrimary)
            }
            .frame(width: 34)

            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(hex: expense.category.colorHex).opacity(0.14))
                Image(systemName: expense.category.sfSymbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color(hex: expense.category.colorHex))
            }
            .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 3) {
                Text(expense.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(FSTheme.textPrimary)
                    .lineLimit(1)
                Text("\(payerName) \(CurrencyFormatter.format(cents: expense.amountCents, currency: expense.currency))")
                    .font(.system(size: 12.5))
                    .foregroundStyle(FSTheme.textMuted)

                HStack(spacing: 5) {
                    if expense.receiptName != nil { badge("Receipt") }
                    if expense.splitType == .itemized { badge("Itemized") }
                    if expense.isRecurring { badge("Recurring") }
                    if !expense.comments.isEmpty { badge("\(expense.comments.count) 💬") }
                }
            }
            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(mine >= 0 ? "you lent" : "you borrowed")
                    .font(.system(size: 11.5))
                    .foregroundStyle(FSTheme.textMuted)
                Text(CurrencyFormatter.format(cents: abs(mine), currency: expense.currency))
                    .font(.system(size: 14.5, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(mine >= 0 ? FSTheme.moneyPositive : FSTheme.moneyNegative)
            }
        }
        .fsCard(padding: 13)
    }

    private func badge(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10.5, weight: .medium))
            .foregroundStyle(FSTheme.textMuted)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(Capsule().fill(FSTheme.surfacePill))
    }

    private func exportGroupCSV(_ group: ExpenseGroup) {
        if let url = try? ExportService.exportCSV(expenses: groupExpenses, groups: [group], users: state.users) {
            exportURL = url
            showShareExport = true
        }
    }
}

struct ExpenseDetailSheet: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss
    let expenseId: UUID
    @State private var commentText = ""

    private var expense: Expense? {
        state.expenses.first(where: { $0.id == expenseId })
    }

    var body: some View {
        NavigationStack {
            if let expense {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color(hex: expense.category.colorHex).opacity(0.15))
                                Image(systemName: expense.category.sfSymbol)
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundStyle(Color(hex: expense.category.colorHex))
                            }
                            .frame(width: 56, height: 56)

                            VStack(alignment: .leading, spacing: 4) {
                                Text(expense.title)
                                    .font(.system(size: 20, weight: .bold))
                                Text(CurrencyFormatter.format(cents: expense.amountCents, currency: expense.currency))
                                    .font(.system(size: 26, weight: .bold, design: .rounded))
                                    .foregroundStyle(FSTheme.brandPrimary)
                            }
                        }
                        .fsCard()

                        // Split Breakdown
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Split Breakdown (\(expense.splitType.title))")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(FSTheme.textMuted)

                            ForEach(expense.payers) { payer in
                                HStack {
                                    AvatarView(user: state.user(for: payer.userId), size: 28)
                                    Text("\(state.user(for: payer.userId).displayName) paid")
                                    Spacer()
                                    Text(CurrencyFormatter.format(cents: payer.paidCents, currency: expense.currency))
                                        .fontWeight(.bold)
                                        .foregroundStyle(FSTheme.moneyPositive)
                                }
                                .font(.system(size: 14))
                            }
                            Divider()
                            ForEach(expense.splits) { split in
                                HStack {
                                    AvatarView(user: state.user(for: split.userId), size: 28)
                                    Text("\(state.user(for: split.userId).displayName) owes")
                                    Spacer()
                                    Text(CurrencyFormatter.format(cents: split.owedCents, currency: expense.currency))
                                        .fontWeight(.semibold)
                                        .foregroundStyle(FSTheme.textPrimary)
                                }
                                .font(.system(size: 14))
                            }
                        }
                        .fsCard()

                        // Comments
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Comments")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(FSTheme.textMuted)

                            ForEach(expense.comments) { c in
                                HStack(alignment: .top, spacing: 10) {
                                    AvatarView(user: state.user(for: c.userId), size: 28)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(state.user(for: c.userId).shortName)
                                            .font(.system(size: 12.5, weight: .bold))
                                        Text(c.body)
                                            .font(.system(size: 13.5))
                                    }
                                    Spacer()
                                }
                            }

                            HStack {
                                TextField("Add a comment...", text: $commentText)
                                    .padding(10)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(FSTheme.surfaceElevated))
                                Button {
                                    state.addComment(to: expense.id, body: commentText)
                                    commentText = ""
                                } label: {
                                    Image(systemName: "paperplane.fill")
                                        .foregroundStyle(.white)
                                        .padding(10)
                                        .background(Circle().fill(FSTheme.brandPrimary))
                                }
                            }
                        }
                        .fsCard()

                        Button(role: .destructive) {
                            state.toggleDeleteExpense(expense.id)
                            dismiss()
                        } label: {
                            Label(expense.isDeleted ? "Restore Expense" : "Delete Expense", systemImage: expense.isDeleted ? "arrow.uturn.backward" : "trash")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(RoundedRectangle(cornerRadius: 14).fill(FSTheme.moneyNegativeBg))
                        }
                    }
                    .padding(16)
                }
                .background(FSTheme.background)
                .navigationTitle("Expense Details")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
            }
        }
    }
}

struct InviteQRModal: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let code: String
    let urlString: String

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text(title)
                    .font(.system(size: 22, weight: .bold))
                if let img = GiroCodeGenerator.qrImage(for: urlString) {
                    Image(uiImage: img)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 210, height: 210)
                        .padding(16)
                        .background(RoundedRectangle(cornerRadius: 20).fill(Color.white))
                        .shadow(color: .black.opacity(0.08), radius: 14)
                }
                Text("Invite Code: \(code)")
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundStyle(FSTheme.brandPrimary)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(FSTheme.brandSoft))
                ShareLink(item: "Join my FairSplit group with code \(code): \(urlString)") {
                    Label("Share Invite Link", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(FSPrimaryButtonStyle())
                .padding(.horizontal, 28)
                Spacer()
            }
            .padding(.top, 28)
            .background(FSTheme.background)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
