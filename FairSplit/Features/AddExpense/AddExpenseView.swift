import SwiftUI

struct AddExpenseView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss
    @Namespace private var splitNS

    let preselectedGroupId: UUID?

    @State private var selectedGroupId: UUID?
    @State private var title = ""
    @State private var amountText = "68.40"
    @State private var currency: CurrencyCode = .eur
    @State private var category: ExpenseCategory = .groceries
    @State private var splitType: SplitType = .equal
    @State private var payerId: UUID?
    @State private var useMultiplePayers = false
    @State private var multiPayerInputs: [UUID: String] = [:]
    @State private var selectedMembers: Set<UUID> = []
    @State private var exactInputs: [UUID: String] = [:]
    @State private var percentInputs: [UUID: String] = [:]
    @State private var shareInputs: [UUID: Double] = [:]
    @State private var expenseDate = Date()
    @State private var isRecurring = false
    @State private var isRefund = false
    @State private var notes = ""
    @State private var attachedReceiptName: String? = "receipt_rewe.jpg"
    @State private var itemizedItems: [ExpenseItem] = []
    @State private var showItemizer = false
    @State private var showDatePicker = false
    @State private var showNotes = false
    @State private var shakeTrigger: CGFloat = 0

    private var activeGroup: ExpenseGroup? {
        state.group(for: selectedGroupId)
    }

    private var memberList: [UserProfile] {
        if let g = activeGroup {
            return g.memberIds.map { state.user(for: $0) }
        }
        return state.users
    }

    private var totalCents: Int64 {
        CurrencyFormatter.parseCents(from: amountText) ?? 0
    }

    private var computedSplits: [UUID: Int64] {
        let included = memberList.map(\.id).filter { selectedMembers.contains($0) }
        switch splitType {
        case .equal:
            return SplitCalculator.equalSplit(totalCents: totalCents, memberIds: included)
        case .exact:
            var map: [UUID: Int64] = [:]
            for id in included {
                map[id] = CurrencyFormatter.parseCents(from: exactInputs[id] ?? "0") ?? 0
            }
            return map
        case .percent:
            var map: [UUID: Double] = [:]
            for id in included {
                map[id] = Double((percentInputs[id] ?? "0").replacingOccurrences(of: ",", with: ".")) ?? 0
            }
            return SplitCalculator.percentSplit(totalCents: totalCents, percents: map)
        case .shares:
            var map: [UUID: Double] = [:]
            for id in included {
                map[id] = shareInputs[id] ?? 1.0
            }
            return SplitCalculator.sharesSplit(totalCents: totalCents, shares: map)
        case .adjustment:
            return SplitCalculator.equalSplit(totalCents: totalCents, memberIds: included)
        case .itemized:
            return SplitCalculator.itemizedSplit(items: itemizedItems)
        }
    }

    private var splitSumCents: Int64 {
        computedSplits.values.reduce(0, +)
    }

    private var isBalanced: Bool {
        totalCents > 0 && splitSumCents == totalCents
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    // Group Selector Row
                    HStack(spacing: 10) {
                        Text("With you and:")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(FSTheme.textMuted)
                        Menu {
                            ForEach(state.groups) { g in
                                Button {
                                    selectedGroupId = g.id
                                    syncMembers(for: g.id)
                                } label: {
                                    Label(g.name, systemImage: g.iconName)
                                }
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Text(activeGroup?.name ?? "Select group")
                                    .font(.system(size: 14, weight: .bold))
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 11, weight: .bold))
                            }
                            .foregroundStyle(FSTheme.brandPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(FSTheme.brandSoft))
                        }
                        Spacer()
                    }

                    // Main Description + Amount Card
                    VStack(spacing: 14) {
                        HStack(spacing: 12) {
                            Menu {
                                ForEach(ExpenseCategory.allCases) { cat in
                                    Button {
                                        category = cat
                                        isRefund = (cat == .pfand)
                                    } label: {
                                        Label(cat.label(in: state.language), systemImage: cat.sfSymbol)
                                    }
                                }
                            } label: {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color(hex: category.colorHex).opacity(0.14))
                                    Image(systemName: category.sfSymbol)
                                        .font(.system(size: 20, weight: .semibold))
                                        .foregroundStyle(Color(hex: category.colorHex))
                                }
                                .frame(width: 46, height: 46)
                            }

                            TextField("REWE Supermarket", text: $title)
                                .font(.system(size: 18, weight: .medium))
                                .foregroundStyle(FSTheme.textPrimary)
                        }

                        Divider()

                        HStack(spacing: 12) {
                            Menu {
                                ForEach(CurrencyCode.allCases) { c in
                                    Button(c.label) { currency = c }
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(currency.symbol)
                                        .font(.system(size: 17, weight: .bold))
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 10, weight: .bold))
                                }
                                .foregroundStyle(FSTheme.textPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(RoundedRectangle(cornerRadius: 10).fill(FSTheme.surfacePill))
                            }

                            TextField("0.00", text: $amountText)
                                .keyboardType(.decimalPad)
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(FSTheme.textPrimary)
                        }
                    }
                    .fsCard(padding: 16)
                    .fsShake(trigger: shakeTrigger)

                    // Payer Row
                    HStack {
                        Text("Paid by")
                            .font(.system(size: 14))
                            .foregroundStyle(FSTheme.textMuted)
                        if !useMultiplePayers {
                            Menu {
                                ForEach(memberList) { u in
                                    Button(u.id == state.currentUser.id ? "You (\(u.shortName))" : u.displayName) {
                                        payerId = u.id
                                    }
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(payerLabel)
                                        .font(.system(size: 14, weight: .semibold))
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 10, weight: .bold))
                                }
                                .foregroundStyle(FSTheme.textPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(FSTheme.surfaceCard))
                                .overlay(Capsule().strokeBorder(FSTheme.borderSubtle))
                            }
                        }
                        Spacer()
                        Button(useMultiplePayers ? "Single payer" : "Multiple payers?") {
                            withAnimation(MotionTokens.snappy) { useMultiplePayers.toggle() }
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(FSTheme.brandPrimary)
                    }

                    if useMultiplePayers {
                        VStack(spacing: 10) {
                            ForEach(memberList) { u in
                                HStack {
                                    AvatarView(user: u, size: 28)
                                    Text(u.shortName)
                                    Spacer()
                                    TextField("0.00", text: Binding(
                                        get: { multiPayerInputs[u.id] ?? "" },
                                        set: { multiPayerInputs[u.id] = $0 }
                                    ))
                                    .keyboardType(.decimalPad)
                                    .multilineTextAlignment(.trailing)
                                    .frame(width: 90)
                                    .padding(6)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(FSTheme.surfaceElevated))
                                }
                            }
                        }
                        .fsCard(padding: 12)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    // Sliding 5-Tab Split Mode Selector
                    HStack(spacing: 4) {
                        ForEach(SplitType.sheetTabs) { mode in
                            let active = splitType == mode
                            Button {
                                UISelectionFeedbackGenerator().selectionChanged()
                                withAnimation(MotionTokens.snappy) {
                                    splitType = mode
                                }
                                if mode == .itemized {
                                    if itemizedItems.isEmpty {
                                        itemizedItems = ReceiptOCRService.sampleREWEItems(
                                            kunj: state.kunjID,
                                            lukas: state.lukasID,
                                            anna: state.annaID,
                                            jonas: state.jonasID
                                        )
                                    }
                                    showItemizer = true
                                }
                            } label: {
                                VStack(spacing: 3) {
                                    if mode == .shares || mode == .itemized {
                                        Image(systemName: mode.symbol)
                                            .font(.system(size: 14, weight: .semibold))
                                    } else {
                                        Text(mode.symbol)
                                            .font(.system(size: 14, weight: .bold))
                                    }
                                    Text(mode.title)
                                        .font(.system(size: 10.5, weight: active ? .bold : .medium))
                                }
                                .foregroundStyle(active ? .white : FSTheme.textPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background {
                                    if active {
                                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                                            .fill(FSTheme.brandPrimary)
                                            .matchedGeometryEffect(id: "SPLIT_MODE_PILL", in: splitNS)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(4)
                    .background(RoundedRectangle(cornerRadius: 14).fill(FSTheme.surfaceCard))
                    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(FSTheme.borderSubtle))

                    // Member Breakdown Card
                    VStack(spacing: 0) {
                        ForEach(Array(memberList.enumerated()), id: \.element.id) { idx, user in
                            let checked = selectedMembers.contains(user.id)
                            let owed = computedSplits[user.id] ?? 0
                            HStack(spacing: 12) {
                                Button {
                                    UISelectionFeedbackGenerator().selectionChanged()
                                    withAnimation(MotionTokens.snappy) {
                                        if checked && selectedMembers.count > 1 {
                                            selectedMembers.remove(user.id)
                                        } else {
                                            selectedMembers.insert(user.id)
                                        }
                                    }
                                } label: {
                                    Image(systemName: checked ? "checkmark.square.fill" : "square")
                                        .font(.system(size: 21))
                                        .foregroundStyle(checked ? FSTheme.brandPrimary : FSTheme.textMuted)
                                        .symbolEffect(.bounce, value: checked)
                                }

                                AvatarView(user: user, size: 30)
                                Text(user.id == state.currentUser.id ? "You (\(user.shortName))" : user.shortName)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(checked ? FSTheme.textPrimary : FSTheme.textMuted)
                                Spacer()

                                if splitType == .exact && checked {
                                    TextField("0.00", text: Binding(
                                        get: { exactInputs[user.id] ?? "" },
                                        set: { exactInputs[user.id] = $0 }
                                    ))
                                    .keyboardType(.decimalPad)
                                    .multilineTextAlignment(.trailing)
                                    .frame(width: 78)
                                    .padding(6)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(FSTheme.surfaceElevated))
                                } else if splitType == .percent && checked {
                                    HStack(spacing: 2) {
                                        TextField("25", text: Binding(
                                            get: { percentInputs[user.id] ?? "25" },
                                            set: { percentInputs[user.id] = $0 }
                                        ))
                                        .keyboardType(.decimalPad)
                                        .multilineTextAlignment(.trailing)
                                        .frame(width: 52)
                                        Text("%").foregroundStyle(FSTheme.textMuted)
                                    }
                                    .padding(6)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(FSTheme.surfaceElevated))
                                } else if splitType == .shares && checked {
                                    Stepper(
                                        "\(Int(shareInputs[user.id] ?? 1))x",
                                        value: Binding(
                                            get: { shareInputs[user.id] ?? 1 },
                                            set: { shareInputs[user.id] = $0 }
                                        ),
                                        in: 1...10
                                    )
                                    .labelsHidden()
                                    Text("\(Int(shareInputs[user.id] ?? 1))x • \(CurrencyFormatter.format(cents: owed, currency: currency))")
                                        .font(.system(size: 13.5, weight: .bold))
                                        .monospacedDigit()
                                } else {
                                    Text(CurrencyFormatter.format(cents: checked ? owed : 0, currency: currency))
                                        .font(.system(size: 15, weight: .bold))
                                        .monospacedDigit()
                                        .foregroundStyle(checked ? FSTheme.textPrimary : FSTheme.textMuted)
                                        .contentTransition(.numericText(value: Double(owed)))
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            if idx < memberList.count - 1 {
                                Divider().padding(.leading, 56)
                            }
                        }

                        // Balanced Footer Strip
                        HStack {
                            Text("Total: \(CurrencyFormatter.format(cents: splitSumCents, currency: currency)) of \(CurrencyFormatter.format(cents: totalCents, currency: currency))")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(FSTheme.textMuted)
                                .monospacedDigit()
                            Spacer()
                            Label(isBalanced ? "Balanced" : "Check math", systemImage: isBalanced ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                                .font(.system(size: 12.5, weight: .bold))
                                .foregroundStyle(isBalanced ? FSTheme.moneyPositive : FSTheme.moneyNegative)
                                .symbolEffect(.bounce, value: isBalanced)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(isBalanced ? FSTheme.moneyPositiveBg.opacity(0.65) : FSTheme.moneyNegativeBg.opacity(0.75))
                    }
                    .background(RoundedRectangle(cornerRadius: FSTheme.cardRadius).fill(FSTheme.surfaceCard))
                    .clipShape(RoundedRectangle(cornerRadius: FSTheme.cardRadius))
                    .overlay(RoundedRectangle(cornerRadius: FSTheme.cardRadius).strokeBorder(FSTheme.borderSubtle))

                    // Utility Chip Row
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            utilChip(icon: "calendar", label: shortDate(expenseDate), active: showDatePicker) {
                                withAnimation(MotionTokens.snappy) { showDatePicker.toggle() }
                            }
                            utilChip(icon: "camera", label: "Scan Receipt", active: false) {
                                if itemizedItems.isEmpty {
                                    itemizedItems = ReceiptOCRService.sampleREWEItems(
                                        kunj: state.kunjID,
                                        lukas: state.lukasID,
                                        anna: state.annaID,
                                        jonas: state.jonasID
                                    )
                                }
                                showItemizer = true
                            }
                            utilChip(icon: "repeat", label: "Recurring", active: isRecurring) {
                                withAnimation(MotionTokens.snappy) { isRecurring.toggle() }
                            }
                            utilChip(icon: "note.text", label: "Notes", active: showNotes) {
                                withAnimation(MotionTokens.snappy) { showNotes.toggle() }
                            }
                            utilChip(icon: "arrow.3.trianglepath", label: "Pfand", active: isRefund) {
                                withAnimation(MotionTokens.snappy) {
                                    isRefund.toggle()
                                    if isRefund { category = .pfand }
                                }
                            }
                        }
                    }

                    if showDatePicker {
                        DatePicker("Expense Date", selection: $expenseDate, displayedComponents: .date)
                            .datePickerStyle(.graphical)
                            .fsCard(padding: 10)
                            .transition(.opacity)
                    }

                    if showNotes {
                        TextField("Add notes (e.g. paid at REWE Mitte)", text: $notes)
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 12).fill(FSTheme.surfaceCard))
                            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(FSTheme.borderSubtle))
                            .transition(.opacity)
                    }

                    // Attached receipt thumbnail
                    if let receipt = attachedReceiptName {
                        HStack(spacing: 12) {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(FSTheme.surfacePill)
                                .frame(width: 34, height: 42)
                                .overlay(Image(systemName: "doc.text.image").foregroundStyle(FSTheme.brandPrimary))
                            Text("\(receipt) attached")
                                .font(.system(size: 13))
                                .foregroundStyle(FSTheme.textMuted)
                            Spacer()
                            Button { attachedReceiptName = nil } label: {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(FSTheme.textMuted)
                            }
                        }
                        .fsCard(padding: 10)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(FSTheme.background.ignoresSafeArea())
            .navigationTitle("Add Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(FSTheme.textMuted)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveExpense() }
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(FSTheme.brandPrimary))
                }
            }
            .onAppear {
                let startGroup = preselectedGroupId ?? state.groups.first?.id
                selectedGroupId = startGroup
                payerId = state.currentUser.id
                if let gid = startGroup { syncMembers(for: gid) }
            }
            .sheet(isPresented: $showItemizer) {
                ReceiptItemizerView(items: $itemizedItems) { appliedTotalCents in
                    amountText = String(format: "%.2f", Double(appliedTotalCents) / 100.0)
                    splitType = .itemized
                    if title.isEmpty { title = "REWE Supermarket" }
                    attachedReceiptName = "receipt_rewe.jpg"
                }
                .environment(state)
            }
        }
    }

    private var payerLabel: String {
        let uid = payerId ?? state.currentUser.id
        return uid == state.currentUser.id ? "You" : state.user(for: uid).shortName
    }

    private func syncMembers(for groupId: UUID) {
        guard let g = state.group(for: groupId) else { return }
        selectedMembers = Set(g.memberIds)
        for id in g.memberIds {
            shareInputs[id] = 1
            percentInputs[id] = String(format: "%.0f", 100.0 / Double(max(1, g.memberIds.count)))
        }
    }

    private func utilChip(icon: String, label: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            Label(label, systemImage: icon)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(active ? FSTheme.brandPrimary : FSTheme.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 10).fill(active ? FSTheme.brandSoft : FSTheme.surfaceCard))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(active ? FSTheme.brandPrimary.opacity(0.4) : FSTheme.borderSubtle))
        }
        .buttonStyle(.plain)
    }

    private func shortDate(_ date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "MMM d"
        return df.string(from: date)
    }

    private func saveExpense() {
        let finalTitle = title.trimmingCharacters(in: .whitespaces).isEmpty ? "REWE Supermarket" : title
        guard totalCents > 0, isBalanced else {
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            withAnimation(.linear(duration: 0.42)) { shakeTrigger += 1 }
            return
        }

        let payers: [ExpensePayer]
        if useMultiplePayers {
            let entries = memberList.compactMap { u -> ExpensePayer? in
                let cents = CurrencyFormatter.parseCents(from: multiPayerInputs[u.id] ?? "0") ?? 0
                return cents > 0 ? ExpensePayer(userId: u.id, paidCents: cents) : nil
            }
            payers = entries.isEmpty ? [ExpensePayer(userId: payerId ?? state.currentUser.id, paidCents: totalCents)] : entries
        } else {
            payers = [ExpensePayer(userId: payerId ?? state.currentUser.id, paidCents: totalCents)]
        }

        let splits = computedSplits.map { ExpenseSplit(userId: $0.key, owedCents: $0.value) }
        let fx = state.fxRatesToEUR[currency] ?? 1.0

        let expense = Expense(
            id: UUID(),
            groupId: selectedGroupId,
            category: category,
            title: finalTitle,
            notes: notes,
            amountCents: totalCents,
            currency: currency,
            fxRateToEUR: fx,
            splitType: splitType,
            isRefund: isRefund,
            isRecurring: isRecurring,
            recurringFrequency: isRecurring ? .monthly : nil,
            receiptName: attachedReceiptName,
            date: expenseDate,
            payers: payers,
            splits: splits,
            items: splitType == .itemized ? itemizedItems : [],
            createdBy: state.currentUser.id
        )

        UINotificationFeedbackGenerator().notificationOccurred(.success)
        state.addExpense(expense)
        dismiss()
    }
}
