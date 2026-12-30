import Foundation
import Observation
import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case groups, friends, activity, charts
    var id: String { rawValue }
    var title: String {
        switch self {
        case .groups: return "Groups"
        case .friends: return "Friends"
        case .activity: return "Activity"
        case .charts: return "Charts"
        }
    }
    var icon: String {
        switch self {
        case .groups: return "person.2.fill"
        case .friends: return "person.2"
        case .activity: return "bell.fill"
        case .charts: return "chart.bar.fill"
        }
    }
}

@MainActor
@Observable
final class AppState {
    // MARK: - Auth & UI Shell State
    var showSplash: Bool = true
    var isAuthenticated: Bool = false
    var isLocked: Bool = false
    var faceIDLockEnabled: Bool = false
    var pushNotificationsEnabled: Bool = true
    var isDarkMode: Bool = false
    var language: AppLanguage = .en
    var selectedTab: AppTab = .groups
    var showAddExpenseSheet: Bool = false
    var preselectedGroupForNewExpense: UUID? = nil
    var showAccountSheet: Bool = false
    var showConfetti: Bool = false
    var toastMessage: String? = nil
    var syncStatusText: String = "Local Preview Ready"

    // MARK: - Domain Data
    var currentUser: UserProfile
    var users: [UserProfile]
    var groups: [ExpenseGroup]
    var expenses: [Expense]
    var settlements: [Settlement]
    var activities: [ActivityItem]
    var fxRatesToEUR: [CurrencyCode: Double] = FXRateService.fallbackToEUR

    // Fixed seed UUIDs for consistent previews & demo math
    let kunjID = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
    let lukasID = UUID(uuidString: "22222222-2222-2222-2222-222222222222")!
    let annaID = UUID(uuidString: "33333333-3333-3333-3333-333333333333")!
    let jonasID = UUID(uuidString: "44444444-4444-4444-4444-444444444444")!
    let miraID = UUID(uuidString: "55555555-5555-5555-5555-555555555555")!

    let wgBerlinID = UUID(uuidString: "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA")!
    let alpsTripID = UUID(uuidString: "BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB")!
    let munichID = UUID(uuidString: "CCCCCCCC-CCCC-CCCC-CCCC-CCCCCCCCCCCC")!
    let gymID = UUID(uuidString: "DDDDDDDD-DDDD-DDDD-DDDD-DDDDDDDDDDDD")!

    init() {
        let kunj = UserProfile(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            displayName: "Kunj Patel",
            shortName: "Kunj",
            email: "kunj@example.de",
            avatarColorHex: "#14B892",
            defaultCurrency: .eur,
            language: .en,
            iban: "DE89370400440532013000",
            bic: "COBADEFFXXX",
            accountHolder: "Kunj Patel",
            paypalMeHandle: "kunjpatel"
        )
        let lukas = UserProfile(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            displayName: "Lukas Meyer",
            shortName: "Lukas",
            email: "lukas@example.de",
            avatarColorHex: "#3B82F6",
            iban: "DE44500105175407324931",
            accountHolder: "Lukas Meyer",
            paypalMeHandle: "lukasmeyer"
        )
        let anna = UserProfile(
            id: UUID(uuidString: "33333333-3333-3333-3333-333333333333")!,
            displayName: "Anna Weber",
            shortName: "Anna",
            email: "anna@example.de",
            avatarColorHex: "#F97316",
            iban: "DE12100110012624321098",
            accountHolder: "Anna Weber",
            paypalMeHandle: "annaweber"
        )
        let jonas = UserProfile(
            id: UUID(uuidString: "44444444-4444-4444-4444-444444444444")!,
            displayName: "Jonas Becker",
            shortName: "Jonas",
            email: "jonas@example.de",
            avatarColorHex: "#8B5CF6",
            iban: "DE89370400440532013000",
            bic: "COBADEFFXXX",
            accountHolder: "Jonas Becker",
            paypalMeHandle: "jonasbecker"
        )
        let mira = UserProfile(
            id: UUID(uuidString: "55555555-5555-5555-5555-555555555555")!,
            displayName: "Mira Klein",
            shortName: "Mira",
            email: "mira@example.de",
            avatarColorHex: "#EC4899"
        )

        self.currentUser = kunj
        self.users = [kunj, lukas, anna, jonas, mira]

        self.groups = [
            ExpenseGroup(
                id: wgBerlinID,
                name: "WG Berlin",
                type: .home,
                iconName: "house.fill",
                colorHex: "#14B892",
                defaultCurrency: .eur,
                simplifyDebts: true,
                inviteCode: "WGBERLIN26",
                memberIds: [kunj.id, lukas.id, anna.id, jonas.id]
            ),
            ExpenseGroup(
                id: alpsTripID,
                name: "Alps Ski Trip",
                type: .trip,
                iconName: "mountain.2.fill",
                colorHex: "#3B82F6",
                defaultCurrency: .eur,
                simplifyDebts: true,
                inviteCode: "ALPS2026",
                memberIds: [kunj.id, lukas.id, anna.id, jonas.id, mira.id]
            ),
            ExpenseGroup(
                id: munichID,
                name: "Weekend Munich",
                type: .trip,
                iconName: "tram.fill",
                colorHex: "#8B5CF6",
                defaultCurrency: .eur,
                simplifyDebts: true,
                inviteCode: "MUNICH26",
                memberIds: [kunj.id, lukas.id, mira.id]
            ),
            ExpenseGroup(
                id: gymID,
                name: "Fitness & Gym",
                type: .other,
                iconName: "dumbbell.fill",
                colorHex: "#64748B",
                defaultCurrency: .eur,
                simplifyDebts: true,
                inviteCode: "GYM2026",
                memberIds: [kunj.id, lukas.id]
            )
        ]

        let cal = Calendar.current
        func daysAgo(_ d: Int) -> Date { cal.date(byAdding: .day, value: -d, to: Date()) ?? Date() }

        let reweID = UUID()
        let wifiID = UUID()
        let pfandID = UUID()
        let elecID = UUID()
        let rentID = UUID()

        self.expenses = [
            // --- WG Berlin (December 2026) ---
            Expense(
                id: reweID, groupId: wgBerlinID, category: .groceries,
                title: "REWE Groceries", notes: "Weekly supermarket run incl. Pfand",
                amountCents: 6840, currency: .eur, splitType: .itemized,
                receiptName: "receipt_rewe.jpg", date: daysAgo(1),
                payers: [ExpensePayer(userId: kunj.id, paidCents: 6840)],
                splits: [
                    ExpenseSplit(userId: kunj.id, owedCents: 1710),
                    ExpenseSplit(userId: lukas.id, owedCents: 1710),
                    ExpenseSplit(userId: anna.id, owedCents: 1710),
                    ExpenseSplit(userId: jonas.id, owedCents: 1710)
                ],
                items: ReceiptOCRService.sampleREWEItems(kunj: kunj.id, lukas: lukas.id, anna: anna.id, jonas: jonas.id),
                comments: [
                    ExpenseComment(id: UUID(), userId: anna.id, body: "Thanks for grabbing the oat milk!", createdAt: daysAgo(1))
                ],
                createdBy: kunj.id
            ),
            Expense(
                id: wifiID, groupId: wgBerlinID, category: .internet,
                title: "Vodafone Internet", notes: "Monthly fiber 250 Mbit/s",
                amountCents: 3999, currency: .eur, splitType: .equal,
                isRecurring: true, recurringFrequency: .monthly, date: daysAgo(4),
                payers: [ExpensePayer(userId: lukas.id, paidCents: 3999)],
                splits: [
                    ExpenseSplit(userId: kunj.id, owedCents: 1000),
                    ExpenseSplit(userId: lukas.id, owedCents: 1000),
                    ExpenseSplit(userId: anna.id, owedCents: 1000),
                    ExpenseSplit(userId: jonas.id, owedCents: 999)
                ],
                comments: [
                    ExpenseComment(id: UUID(), userId: lukas.id, body: "Next month speed upgrades!", createdAt: daysAgo(0))
                ],
                createdBy: lukas.id
            ),
            Expense(
                id: pfandID, groupId: wgBerlinID, category: .pfand,
                title: "Pfand Bottle Return", notes: "Returned crates at Lidl",
                amountCents: 1248, currency: .eur, splitType: .equal,
                isRefund: true, date: daysAgo(7),
                payers: [ExpensePayer(userId: anna.id, paidCents: 1248)],
                splits: [
                    ExpenseSplit(userId: kunj.id, owedCents: 312),
                    ExpenseSplit(userId: lukas.id, owedCents: 312),
                    ExpenseSplit(userId: anna.id, owedCents: 312),
                    ExpenseSplit(userId: jonas.id, owedCents: 312)
                ],
                createdBy: anna.id
            ),
            Expense(
                id: elecID, groupId: wgBerlinID, category: .utilities,
                title: "Vattenfall Electricity", notes: "Monthly Abschlag",
                amountCents: 12400, currency: .eur, splitType: .equal,
                isRecurring: true, recurringFrequency: .monthly, date: daysAgo(12),
                payers: [ExpensePayer(userId: kunj.id, paidCents: 12400)],
                splits: [
                    ExpenseSplit(userId: kunj.id, owedCents: 3100),
                    ExpenseSplit(userId: lukas.id, owedCents: 3100),
                    ExpenseSplit(userId: anna.id, owedCents: 3100),
                    ExpenseSplit(userId: jonas.id, owedCents: 3100)
                ],
                createdBy: kunj.id
            ),
            Expense(
                id: rentID, groupId: wgBerlinID, category: .rent,
                title: "Monthly WG Rent", notes: "Warmmiete December",
                amountCents: 90400, currency: .eur, splitType: .equal,
                isRecurring: true, recurringFrequency: .monthly, date: daysAgo(21),
                payers: [ExpensePayer(userId: jonas.id, paidCents: 90400)],
                splits: [
                    ExpenseSplit(userId: kunj.id, owedCents: 22600),
                    ExpenseSplit(userId: lukas.id, owedCents: 22600),
                    ExpenseSplit(userId: anna.id, owedCents: 22600),
                    ExpenseSplit(userId: jonas.id, owedCents: 22600)
                ],
                createdBy: jonas.id
            ),
            // --- Alps Ski Trip ---
            Expense(
                id: UUID(), groupId: alpsTripID, category: .travel,
                title: "Ski Lodge Booking", notes: "Innsbruck chalet deposit",
                amountCents: 21000, currency: .eur, splitType: .equal, date: daysAgo(9),
                payers: [ExpensePayer(userId: jonas.id, paidCents: 21000)],
                splits: [
                    ExpenseSplit(userId: kunj.id, owedCents: 4200),
                    ExpenseSplit(userId: lukas.id, owedCents: 4200),
                    ExpenseSplit(userId: anna.id, owedCents: 4200),
                    ExpenseSplit(userId: jonas.id, owedCents: 4200),
                    ExpenseSplit(userId: mira.id, owedCents: 4200)
                ],
                createdBy: jonas.id
            ),
            // --- Weekend Munich ---
            Expense(
                id: UUID(), groupId: munichID, category: .transport,
                title: "ICE Train Tickets", notes: "Berlin → Munich round trip",
                amountCents: 14715, currency: .eur, splitType: .equal, date: daysAgo(16),
                payers: [ExpensePayer(userId: kunj.id, paidCents: 14715)],
                splits: [
                    ExpenseSplit(userId: kunj.id, owedCents: 4905),
                    ExpenseSplit(userId: lukas.id, owedCents: 4905),
                    ExpenseSplit(userId: mira.id, owedCents: 4905)
                ],
                createdBy: kunj.id
            ),
            // --- Historical Analytics Data (Oct, Nov, Summer — unlocks rich 3M/6M/1Y charts!) ---
            Expense(
                id: UUID(), groupId: wgBerlinID, category: .groceries,
                title: "Lidl Bulk Shop", notes: "November groceries",
                amountCents: 26800, currency: .eur, splitType: .equal, date: daysAgo(38),
                payers: [ExpensePayer(userId: kunj.id, paidCents: 26800)],
                splits: [
                    ExpenseSplit(userId: kunj.id, owedCents: 6700),
                    ExpenseSplit(userId: lukas.id, owedCents: 6700),
                    ExpenseSplit(userId: anna.id, owedCents: 6700),
                    ExpenseSplit(userId: jonas.id, owedCents: 6700)
                ],
                createdBy: kunj.id
            ),
            Expense(
                id: UUID(), groupId: wgBerlinID, category: .dining,
                title: "Döner & Pizza Night", notes: "Team dinner",
                amountCents: 11200, currency: .eur, splitType: .equal, date: daysAgo(44),
                payers: [ExpensePayer(userId: lukas.id, paidCents: 11200)],
                splits: [
                    ExpenseSplit(userId: kunj.id, owedCents: 2800),
                    ExpenseSplit(userId: lukas.id, owedCents: 2800),
                    ExpenseSplit(userId: anna.id, owedCents: 2800),
                    ExpenseSplit(userId: jonas.id, owedCents: 2800)
                ],
                createdBy: lukas.id
            ),
            Expense(
                id: UUID(), groupId: wgBerlinID, category: .rent,
                title: "Monthly WG Rent (Nov)", notes: "Warmmiete November",
                amountCents: 90400, currency: .eur, splitType: .equal,
                isRecurring: true, recurringFrequency: .monthly, date: daysAgo(50),
                payers: [ExpensePayer(userId: jonas.id, paidCents: 90400)],
                splits: [
                    ExpenseSplit(userId: kunj.id, owedCents: 22600),
                    ExpenseSplit(userId: lukas.id, owedCents: 22600),
                    ExpenseSplit(userId: anna.id, owedCents: 22600),
                    ExpenseSplit(userId: jonas.id, owedCents: 22600)
                ],
                createdBy: jonas.id
            ),
            Expense(
                id: UUID(), groupId: wgBerlinID, category: .groceries,
                title: "Edeka & Aldi Run", notes: "October groceries",
                amountCents: 31200, currency: .eur, splitType: .equal, date: daysAgo(68),
                payers: [ExpensePayer(userId: kunj.id, paidCents: 31200)],
                splits: [
                    ExpenseSplit(userId: kunj.id, owedCents: 7800),
                    ExpenseSplit(userId: lukas.id, owedCents: 7800),
                    ExpenseSplit(userId: anna.id, owedCents: 7800),
                    ExpenseSplit(userId: jonas.id, owedCents: 7800)
                ],
                createdBy: kunj.id
            ),
            Expense(
                id: UUID(), groupId: wgBerlinID, category: .dining,
                title: "Thai Curry Night", notes: "Friday takeaway",
                amountCents: 8800, currency: .eur, splitType: .equal, date: daysAgo(72),
                payers: [ExpensePayer(userId: anna.id, paidCents: 8800)],
                splits: [
                    ExpenseSplit(userId: kunj.id, owedCents: 2200),
                    ExpenseSplit(userId: lukas.id, owedCents: 2200),
                    ExpenseSplit(userId: anna.id, owedCents: 2200),
                    ExpenseSplit(userId: jonas.id, owedCents: 2200)
                ],
                createdBy: anna.id
            ),
            Expense(
                id: UUID(), groupId: wgBerlinID, category: .utilities,
                title: "Gas & Heating (Oct)", notes: "Winter top-up",
                amountCents: 16400, currency: .eur, splitType: .equal, date: daysAgo(79),
                payers: [ExpensePayer(userId: kunj.id, paidCents: 16400)],
                splits: [
                    ExpenseSplit(userId: kunj.id, owedCents: 4100),
                    ExpenseSplit(userId: lukas.id, owedCents: 4100),
                    ExpenseSplit(userId: anna.id, owedCents: 4100),
                    ExpenseSplit(userId: jonas.id, owedCents: 4100)
                ],
                createdBy: kunj.id
            ),
            Expense(
                id: UUID(), groupId: wgBerlinID, category: .transport,
                title: "Deutschlandticket", notes: "Shared trip passes",
                amountCents: 19600, currency: .eur, splitType: .equal, date: daysAgo(135),
                payers: [ExpensePayer(userId: kunj.id, paidCents: 19600)],
                splits: [
                    ExpenseSplit(userId: kunj.id, owedCents: 4900),
                    ExpenseSplit(userId: lukas.id, owedCents: 4900),
                    ExpenseSplit(userId: anna.id, owedCents: 4900),
                    ExpenseSplit(userId: jonas.id, owedCents: 4900)
                ],
                createdBy: kunj.id
            ),
            Expense(
                id: UUID(), groupId: munichID, category: .entertainment,
                title: "Oktoberfest Tent", notes: "Tables & pretzels",
                amountCents: 15000, currency: .eur, splitType: .equal, date: daysAgo(210),
                payers: [ExpensePayer(userId: lukas.id, paidCents: 15000)],
                splits: [
                    ExpenseSplit(userId: kunj.id, owedCents: 5000),
                    ExpenseSplit(userId: lukas.id, owedCents: 5000),
                    ExpenseSplit(userId: mira.id, owedCents: 5000)
                ],
                createdBy: lukas.id
            )
        ]

        // Settlements balancing demo history cleanly
        self.settlements = [
            Settlement(
                id: UUID(), groupId: wgBerlinID,
                fromUserId: anna.id, toUserId: kunj.id,
                amountCents: 3000, currency: .eur, method: .sepa,
                note: "SEPA Bank Transfer", settledAt: daysAgo(1)
            )
        ]

        self.activities = [
            ActivityItem(
                id: UUID(), kind: .expenseAdded, actorId: kunj.id, groupId: wgBerlinID, entityId: reweID,
                headline: "You added REWE Groceries in WG Berlin",
                subtitle: "You get back €51.30 • 2m ago",
                amountDeltaCents: 5130, isPositive: true, createdAt: Date().addingTimeInterval(-120)
            ),
            ActivityItem(
                id: UUID(), kind: .comment, actorId: lukas.id, groupId: wgBerlinID, entityId: wifiID,
                headline: "Lukas commented on Vodafone Internet",
                subtitle: "\"Next month speed upgrades!\" • 1h ago",
                amountDeltaCents: nil, isPositive: nil, createdAt: Date().addingTimeInterval(-3600)
            ),
            ActivityItem(
                id: UUID(), kind: .settlement, actorId: anna.id, groupId: wgBerlinID, entityId: nil,
                headline: "Anna recorded a payment to You (€30.00)",
                subtitle: "SEPA Bank Transfer • WG Berlin • Yesterday",
                amountDeltaCents: 3000, isPositive: true, createdAt: daysAgo(1)
            ),
            ActivityItem(
                id: UUID(), kind: .expenseEdited, actorId: jonas.id, groupId: wgBerlinID, entityId: rentID,
                headline: "Jonas edited Monthly WG Rent (€904.00 → €920.00)",
                subtitle: "Nebenkosten updated • You owe €4.00 more",
                amountDeltaCents: 400, isPositive: false, createdAt: daysAgo(1)
            ),
            ActivityItem(
                id: UUID(), kind: .recurring, actorId: kunj.id, groupId: wgBerlinID, entityId: elecID,
                headline: "Auto-added recurring Vattenfall Electricity (€124.00)",
                subtitle: "WG Berlin • Monthly Abschlag",
                amountDeltaCents: nil, isPositive: nil, createdAt: daysAgo(12)
            )
        ]

        if SupabaseConfig.isConfigured {
            syncStatusText = "Ready to Sync (EU Frankfurt)"
        }
    }

    // MARK: - Lookup Helpers
    func user(for id: UUID) -> UserProfile {
        users.first(where: { $0.id == id }) ?? currentUser
    }

    func group(for id: UUID?) -> ExpenseGroup? {
        guard let id else { return nil }
        return groups.first(where: { $0.id == id })
    }

    func expenses(for groupId: UUID, includeDeleted: Bool = false) -> [Expense] {
        expenses
            .filter { $0.groupId == groupId && (includeDeleted || !$0.isDeleted) }
            .sorted { $0.date > $1.date }
    }

    func settlements(for groupId: UUID) -> [Settlement] {
        settlements
            .filter { $0.groupId == groupId }
            .sorted { $0.settledAt > $1.settledAt }
    }

    // MARK: - Balance Computations (Integer Cents!)
    func myBalance(in groupId: UUID) -> Int64 {
        let net = DebtSimplifier.netBalances(
            expenses: expenses(for: groupId),
            settlements: settlements(for: groupId),
            memberIds: group(for: groupId)?.memberIds
        )
        return net[currentUser.id] ?? 0
    }

    func totalOverallBalance() -> Int64 {
        let net = DebtSimplifier.netBalances(expenses: expenses, settlements: settlements)
        return net[currentUser.id] ?? 0
    }

    func totalOwedToMe() -> Int64 {
        groups.reduce(Int64(0)) { sum, g in
            let bal = myBalance(in: g.id)
            return sum + (bal > 0 ? bal : 0)
        }
    }

    func totalIOwe() -> Int64 {
        groups.reduce(Int64(0)) { sum, g in
            let bal = myBalance(in: g.id)
            return sum + (bal < 0 ? -bal : 0)
        }
    }

    func suggestedTransfers(for groupId: UUID, simplified: Bool) -> [TransferSuggestion] {
        let gExpenses = expenses(for: groupId)
        let gSettlements = settlements(for: groupId)
        if simplified {
            let net = DebtSimplifier.netBalances(
                expenses: gExpenses,
                settlements: gSettlements,
                memberIds: group(for: groupId)?.memberIds
            )
            return DebtSimplifier.simplify(netBalances: net)
        } else {
            return DebtSimplifier.pairwiseDebts(expenses: gExpenses, settlements: gSettlements)
        }
    }

    func myShare(in expense: Expense) -> Int64 {
        let sign: Int64 = expense.isRefund ? -1 : 1
        let paid = expense.payers.filter { $0.userId == currentUser.id }.reduce(Int64(0)) { $0 + $1.paidCents }
        let owed = expense.splits.filter { $0.userId == currentUser.id }.reduce(Int64(0)) { $0 + $1.owedCents }
        return sign * (paid - owed)
    }

    func balanceWithFriend(_ friendId: UUID) -> Int64 {
        let transfers = DebtSimplifier.simplify(
            netBalances: DebtSimplifier.netBalances(expenses: expenses, settlements: settlements)
        )
        let toMe = transfers.filter { $0.fromUserId == friendId && $0.toUserId == currentUser.id }.reduce(Int64(0)) { $0 + $1.amountCents }
        let fromMe = transfers.filter { $0.fromUserId == currentUser.id && $0.toUserId == friendId }.reduce(Int64(0)) { $0 + $1.amountCents }
        return toMe - fromMe
    }

    // MARK: - Mutations
    func addExpense(_ expense: Expense) {
        withAnimation(MotionTokens.smooth) {
            expenses.insert(expense, at: 0)
            let delta = myShare(in: expense)
            let groupName = group(for: expense.groupId)?.name ?? "1:1"
            activities.insert(
                ActivityItem(
                    id: UUID(),
                    kind: expense.isRecurring ? .recurring : .expenseAdded,
                    actorId: currentUser.id,
                    groupId: expense.groupId,
                    entityId: expense.id,
                    headline: "You added \(expense.title) in \(groupName)",
                    subtitle: delta >= 0
                        ? "You get back \(CurrencyFormatter.format(cents: delta, currency: expense.currency)) • Just now"
                        : "You owe \(CurrencyFormatter.format(cents: abs(delta), currency: expense.currency)) • Just now",
                    amountDeltaCents: abs(delta),
                    isPositive: delta >= 0,
                    createdAt: Date()
                ),
                at: 0
            )
        }
        showToast("Saved \(expense.title)!")
    }

    func toggleDeleteExpense(_ id: UUID) {
        guard let idx = expenses.firstIndex(where: { $0.id == id }) else { return }
        withAnimation(MotionTokens.smooth) {
            expenses[idx].isDeleted.toggle()
            let e = expenses[idx]
            activities.insert(
                ActivityItem(
                    id: UUID(),
                    kind: e.isDeleted ? .expenseDeleted : .expenseRestored,
                    actorId: currentUser.id,
                    groupId: e.groupId,
                    entityId: e.id,
                    headline: e.isDeleted ? "You deleted \(e.title)" : "You restored \(e.title)",
                    subtitle: e.isDeleted ? "Recoverable anytime in Activity" : "Added back to balances",
                    amountDeltaCents: nil, isPositive: nil, createdAt: Date()
                ),
                at: 0
            )
        }
        showToast(expenses[idx].isDeleted ? "Deleted (Undo in Activity)" : "Expense restored!")
    }

    func addComment(to expenseId: UUID, body: String) {
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = expenses.firstIndex(where: { $0.id == expenseId }) else { return }
        let comment = ExpenseComment(id: UUID(), userId: currentUser.id, body: trimmed, createdAt: Date())
        withAnimation(MotionTokens.smooth) {
            expenses[idx].comments.append(comment)
            activities.insert(
                ActivityItem(
                    id: UUID(),
                    kind: .comment,
                    actorId: currentUser.id,
                    groupId: expenses[idx].groupId,
                    entityId: expenseId,
                    headline: "You commented on \(expenses[idx].title)",
                    subtitle: "\"\(trimmed)\" • Just now",
                    amountDeltaCents: nil, isPositive: nil, createdAt: Date()
                ),
                at: 0
            )
        }
    }

    func recordSettlement(
        groupId: UUID?,
        fromUserId: UUID,
        toUserId: UUID,
        amountCents: Int64,
        method: PaymentMethod,
        note: String
    ) {
        let settlement = Settlement(
            id: UUID(),
            groupId: groupId,
            fromUserId: fromUserId,
            toUserId: toUserId,
            amountCents: amountCents,
            currency: .eur,
            method: method,
            note: note,
            settledAt: Date()
        )
        withAnimation(MotionTokens.bouncy) {
            settlements.insert(settlement, at: 0)
            let fromName = fromUserId == currentUser.id ? "You" : user(for: fromUserId).shortName
            let toName = toUserId == currentUser.id ? "You" : user(for: toUserId).shortName
            activities.insert(
                ActivityItem(
                    id: UUID(),
                    kind: .settlement,
                    actorId: currentUser.id,
                    groupId: groupId,
                    entityId: settlement.id,
                    headline: "\(fromName) settled \(CurrencyFormatter.format(cents: amountCents)) with \(toName)",
                    subtitle: "\(method.title) • Just now",
                    amountDeltaCents: amountCents,
                    isPositive: toUserId == currentUser.id,
                    createdAt: Date()
                ),
                at: 0
            )
            showConfetti = true
        }
        showToast("Marked as settled! 🎉")
    }

    func createGroup(name: String, type: GroupType, currency: CurrencyCode, memberIds: [UUID]) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let code = String(UUID().uuidString.prefix(8)).uppercased()
        let newGroup = ExpenseGroup(
            id: UUID(),
            name: clean,
            type: type,
            iconName: type.defaultIcon,
            colorHex: type.defaultColorHex,
            defaultCurrency: currency,
            simplifyDebts: true,
            inviteCode: code,
            memberIds: Array(Set(memberIds + [currentUser.id]))
        )
        withAnimation(MotionTokens.bouncy) {
            groups.insert(newGroup, at: 0)
        }
        showToast("Created group \"\(clean)\"")
    }

    func addFriend(name: String, email: String) {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }
        let colors = ["#14B892", "#3B82F6", "#F97316", "#8B5CF6", "#EC4899", "#0EA5E9"]
        let newUser = UserProfile(
            id: UUID(),
            displayName: cleanName,
            shortName: String(cleanName.split(separator: " ").first ?? Substring(cleanName)),
            email: email.isEmpty ? "\(cleanName.lowercased())@example.de" : email,
            avatarColorHex: colors[users.count % colors.count],
            isGhost: true
        )
        withAnimation(MotionTokens.smooth) {
            users.append(newUser)
        }
        showToast("Added \(newUser.shortName) (invite link ready)")
    }

    func showToast(_ message: String) {
        withAnimation(MotionTokens.bouncy) {
            toastMessage = message
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.3))
            if toastMessage == message {
                withAnimation(MotionTokens.smooth) {
                    toastMessage = nil
                }
            }
        }
    }

    func refreshFXRates() async {
        let live = await FXRateService.fetchRatesToEUR()
        fxRatesToEUR = live
        syncStatusText = "Synced just now"
    }

    // MARK: - Auth Flows
    func login(email: String) {
        if !email.trimmingCharacters(in: .whitespaces).isEmpty {
            currentUser.email = email
        }
        withAnimation(MotionTokens.smooth) {
            isAuthenticated = true
            isLocked = false
        }
        showToast("Welcome back, \(currentUser.shortName)!")
    }

    func signUp(name: String, email: String, currency: CurrencyCode, language: AppLanguage, iban: String, paypal: String) {
        currentUser.displayName = name.isEmpty ? currentUser.displayName : name
        currentUser.shortName = String(currentUser.displayName.split(separator: " ").first ?? "Kunj")
        currentUser.email = email.isEmpty ? currentUser.email : email
        currentUser.defaultCurrency = currency
        self.language = language
        if !iban.isEmpty { currentUser.iban = iban }
        if !paypal.isEmpty { currentUser.paypalMeHandle = paypal }
        if let idx = users.firstIndex(where: { $0.id == currentUser.id }) {
            users[idx] = currentUser
        }
        withAnimation(MotionTokens.smooth) {
            isAuthenticated = true
            isLocked = false
        }
        showToast("Account created — 100% Free!")
    }

    func signOut() {
        withAnimation(MotionTokens.smooth) {
            isAuthenticated = false
            isLocked = false
            selectedTab = .groups
        }
    }
}
