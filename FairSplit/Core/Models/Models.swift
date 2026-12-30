import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable, Codable, Sendable {
    case en = "en"
    case de = "de"

    var id: String { rawValue }
    var displayName: String { self == .en ? "English" : "Deutsch" }
    var shortLabel: String { rawValue.uppercased() }
}

enum CurrencyCode: String, CaseIterable, Identifiable, Codable, Sendable {
    case eur = "EUR"
    case usd = "USD"
    case gbp = "GBP"
    case chf = "CHF"
    case inr = "INR"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .eur: return "€"
        case .usd: return "$"
        case .gbp: return "£"
        case .chf: return "CHF"
        case .inr: return "₹"
        }
    }

    var label: String { "\(rawValue) (\(symbol))" }
}

enum GroupType: String, CaseIterable, Identifiable, Codable, Sendable {
    case home
    case trip
    case couple
    case event
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "WG"
        case .trip: return "Trips"
        case .couple: return "Couple"
        case .event: return "Event"
        case .other: return "Other"
        }
    }

    var defaultIcon: String {
        switch self {
        case .home: return "house.fill"
        case .trip: return "mountain.2.fill"
        case .couple: return "heart.fill"
        case .event: return "party.popper.fill"
        case .other: return "folder.fill"
        }
    }

    var defaultColorHex: String {
        switch self {
        case .home: return "#14B892"
        case .trip: return "#3B82F6"
        case .couple: return "#EC4899"
        case .event: return "#8B5CF6"
        case .other: return "#64748B"
        }
    }
}

enum ExpenseCategory: String, CaseIterable, Identifiable, Codable, Sendable {
    case groceries
    case rent
    case utilities
    case dining
    case transport
    case pfand
    case internet
    case travel
    case entertainment
    case other

    var id: String { rawValue }

    var labelEN: String {
        switch self {
        case .groceries: return "Groceries"
        case .rent: return "Rent & Bills"
        case .utilities: return "Utilities"
        case .dining: return "Dining Out"
        case .transport: return "Transport"
        case .pfand: return "Pfand Return"
        case .internet: return "Internet"
        case .travel: return "Travel"
        case .entertainment: return "Fun & Events"
        case .other: return "Other"
        }
    }

    var labelDE: String {
        switch self {
        case .groceries: return "Einkauf"
        case .rent: return "Miete"
        case .utilities: return "Nebenkosten"
        case .dining: return "Essen gehen"
        case .transport: return "Transport"
        case .pfand: return "Pfand"
        case .internet: return "Internet"
        case .travel: return "Reise"
        case .entertainment: return "Freizeit"
        case .other: return "Sonstiges"
        }
    }

    func label(in lang: AppLanguage) -> String {
        lang == .de ? labelDE : labelEN
    }

    var sfSymbol: String {
        switch self {
        case .groceries: return "cart.fill"
        case .rent: return "house.fill"
        case .utilities: return "bolt.fill"
        case .dining: return "fork.knife"
        case .transport: return "tram.fill"
        case .pfand: return "arrow.3.trianglepath"
        case .internet: return "wifi"
        case .travel: return "airplane"
        case .entertainment: return "ticket.fill"
        case .other: return "tag.fill"
        }
    }

    var colorHex: String {
        switch self {
        case .groceries: return "#14B892"
        case .rent: return "#6366F1"
        case .utilities: return "#F59E0B"
        case .dining: return "#F97316"
        case .transport: return "#8B5CF6"
        case .pfand: return "#10B981"
        case .internet: return "#3B82F6"
        case .travel: return "#0EA5E9"
        case .entertainment: return "#EC4899"
        case .other: return "#64748B"
        }
    }
}

enum SplitType: String, CaseIterable, Identifiable, Codable, Sendable {
    case equal
    case exact
    case percent
    case shares
    case adjustment
    case itemized

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .equal: return "="
        case .exact: return "1.23"
        case .percent: return "%"
        case .shares: return "person.2.fill"
        case .adjustment: return "+/-"
        case .itemized: return "list.bullet"
        }
    }

    var title: String {
        switch self {
        case .equal: return "Equal"
        case .exact: return "Exact"
        case .percent: return "Percent"
        case .shares: return "Shares"
        case .adjustment: return "Adjust"
        case .itemized: return "Itemize"
        }
    }

    static var sheetTabs: [SplitType] {
        [.equal, .exact, .percent, .shares, .itemized]
    }
}

enum PaymentMethod: String, CaseIterable, Identifiable, Codable, Sendable {
    case sepa
    case girocode
    case paypal
    case cash

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sepa: return "SEPA / IBAN"
        case .girocode: return "GiroCode"
        case .paypal: return "PayPal.Me"
        case .cash: return "Cash"
        }
    }

    var icon: String {
        switch self {
        case .sepa: return "building.columns.fill"
        case .girocode: return "qrcode"
        case .paypal: return "creditcard.fill"
        case .cash: return "banknote.fill"
        }
    }
}

enum RecurringFrequency: String, CaseIterable, Identifiable, Codable, Sendable {
    case weekly, biweekly, monthly, yearly
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

enum AnalyticsTimeframe: String, CaseIterable, Identifiable, Sendable {
    case oneMonth = "1M"
    case threeMonths = "3M"
    case sixMonths = "6M"
    case oneYear = "1Y"
    case all = "All"
    case custom = "Custom"

    var id: String { rawValue }
}

struct UserProfile: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    var displayName: String
    var shortName: String
    var email: String
    var avatarColorHex: String
    var defaultCurrency: CurrencyCode = .eur
    var language: AppLanguage = .en
    var iban: String = ""
    var bic: String = ""
    var accountHolder: String = ""
    var paypalMeHandle: String = ""
    var isGhost: Bool = false

    var initials: String {
        let parts = displayName.split(separator: " ")
        if parts.count >= 2 {
            return "\(parts[0].prefix(1))\(parts[1].prefix(1))".uppercased()
        }
        return String(displayName.prefix(1)).uppercased()
    }
}

struct ExpenseGroup: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    var name: String
    var type: GroupType
    var iconName: String
    var colorHex: String
    var defaultCurrency: CurrencyCode
    var simplifyDebts: Bool
    var inviteCode: String
    var memberIds: [UUID]
    var isArchived: Bool = false
}

struct ExpensePayer: Identifiable, Hashable, Codable, Sendable {
    var id: UUID { userId }
    let userId: UUID
    var paidCents: Int64
}

struct ExpenseSplit: Identifiable, Hashable, Codable, Sendable {
    var id: UUID { userId }
    let userId: UUID
    var owedCents: Int64
    var splitInput: Double = 1.0 // % value, share count, or adjustment
}

enum ItemKind: String, Codable, Hashable, Sendable {
    case item, tax, tip, discount, pfand
}

struct ExpenseItem: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    var name: String
    var priceCents: Int64
    var kind: ItemKind = .item
    var assignedUserIds: Set<UUID>
}

struct ExpenseComment: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    let userId: UUID
    var body: String
    let createdAt: Date
}

struct Expense: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    var groupId: UUID? // nil = non-group 1:1 expense
    var category: ExpenseCategory
    var title: String
    var notes: String
    var amountCents: Int64
    var currency: CurrencyCode
    var fxRateToEUR: Double = 1.0
    var splitType: SplitType
    var isRefund: Bool = false
    var isRecurring: Bool = false
    var recurringFrequency: RecurringFrequency? = nil
    var receiptName: String? = nil
    var date: Date
    var payers: [ExpensePayer]
    var splits: [ExpenseSplit]
    var items: [ExpenseItem] = []
    var comments: [ExpenseComment] = []
    var createdBy: UUID
    var isDeleted: Bool = false

    var baseAmountCentsEUR: Int64 {
        Int64((Double(amountCents) * fxRateToEUR).rounded())
    }
}

struct Settlement: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    var groupId: UUID?
    let fromUserId: UUID
    let toUserId: UUID
    var amountCents: Int64
    var currency: CurrencyCode
    var method: PaymentMethod
    var note: String
    let settledAt: Date
}

enum ActivityKind: String, Codable, Sendable {
    case expenseAdded
    case expenseEdited
    case expenseDeleted
    case expenseRestored
    case settlement
    case comment
    case recurring
}

struct ActivityItem: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    let kind: ActivityKind
    let actorId: UUID
    let groupId: UUID?
    let entityId: UUID?
    var headline: String
    var subtitle: String
    var amountDeltaCents: Int64?
    var isPositive: Bool?
    let createdAt: Date
}

struct TransferSuggestion: Identifiable, Hashable, Sendable {
    let id = UUID()
    let fromUserId: UUID
    let toUserId: UUID
    let amountCents: Int64
}
