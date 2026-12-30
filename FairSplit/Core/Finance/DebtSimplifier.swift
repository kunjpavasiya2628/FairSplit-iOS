import Foundation

enum DebtSimplifier {
    /// Computes net balance per user in integer cents (EUR base).
    /// Positive = user is owed money. Negative = user owes money.
    /// Invariant: sum(netBalances.values) == 0
    static func netBalances(
        expenses: [Expense],
        settlements: [Settlement],
        memberIds: [UUID]? = nil
    ) -> [UUID: Int64] {
        var net: [UUID: Int64] = [:]
        if let memberIds {
            for id in memberIds { net[id] = 0 }
        }

        for expense in expenses where !expense.isDeleted {
            let sign: Int64 = expense.isRefund ? -1 : 1
            for payer in expense.payers {
                let basePaid = Int64((Double(payer.paidCents) * expense.fxRateToEUR).rounded())
                net[payer.userId, default: 0] += sign * basePaid
            }
            for split in expense.splits {
                let baseOwed = Int64((Double(split.owedCents) * expense.fxRateToEUR).rounded())
                net[split.userId, default: 0] -= sign * baseOwed
            }
        }

        for settlement in settlements {
            net[settlement.fromUserId, default: 0] += settlement.amountCents
            net[settlement.toUserId, default: 0] -= settlement.amountCents
        }

        return net
    }

    /// Greedy min-cash-flow simplification returning at most (n - 1) transfers.
    static func simplify(netBalances: [UUID: Int64]) -> [TransferSuggestion] {
        var debtors: [(UUID, Int64)] = []
        var creditors: [(UUID, Int64)] = []

        for (id, balance) in netBalances {
            if balance < 0 {
                debtors.append((id, -balance))
            } else if balance > 0 {
                creditors.append((id, balance))
            }
        }

        debtors.sort { $0.1 > $1.1 }
        creditors.sort { $0.1 > $1.1 }

        var transfers: [TransferSuggestion] = []
        var i = 0
        var j = 0

        while i < debtors.count && j < creditors.count {
            let payAmount = min(debtors[i].1, creditors[j].1)
            if payAmount > 0 {
                transfers.append(
                    TransferSuggestion(
                        fromUserId: debtors[i].0,
                        toUserId: creditors[j].0,
                        amountCents: payAmount
                    )
                )
            }
            debtors[i].1 -= payAmount
            creditors[j].1 -= payAmount
            if debtors[i].1 == 0 { i += 1 }
            if creditors[j].1 == 0 { j += 1 }
        }

        return transfers
    }

    /// Unsimplified direct pairwise debts (used to show how many transfers Simplify Debts saves).
    static func pairwiseDebts(expenses: [Expense], settlements: [Settlement]) -> [TransferSuggestion] {
        struct Pair: Hashable {
            let a: UUID
            let b: UUID
        }
        var pairNet: [Pair: Int64] = [:]

        func addDebt(debtor: UUID, creditor: UUID, amount: Int64) {
            guard debtor != creditor, amount != 0 else { return }
            if debtor.uuidString < creditor.uuidString {
                pairNet[Pair(a: debtor, b: creditor), default: 0] += amount
            } else {
                pairNet[Pair(a: creditor, b: debtor), default: 0] -= amount
            }
        }

        for expense in expenses where !expense.isDeleted {
            let totalPaid = expense.payers.reduce(Int64(0)) { $0 + $1.paidCents }
            guard totalPaid > 0 else { continue }
            let sign: Int64 = expense.isRefund ? -1 : 1
            for split in expense.splits {
                for payer in expense.payers {
                    guard split.userId != payer.userId else { continue }
                    let portion = Int64((Double(split.owedCents) * Double(payer.paidCents) / Double(totalPaid) * expense.fxRateToEUR).rounded())
                    addDebt(debtor: split.userId, creditor: payer.userId, amount: sign * portion)
                }
            }
        }

        for s in settlements {
            addDebt(debtor: s.toUserId, creditor: s.fromUserId, amount: s.amountCents)
        }

        return pairNet.compactMap { pair, net in
            if net > 0 {
                return TransferSuggestion(fromUserId: pair.a, toUserId: pair.b, amountCents: net)
            } else if net < 0 {
                return TransferSuggestion(fromUserId: pair.b, toUserId: pair.a, amountCents: -net)
            }
            return nil
        }.sorted { $0.amountCents > $1.amountCents }
    }
}
