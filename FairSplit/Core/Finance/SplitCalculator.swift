import Foundation

enum SplitCalculator {
    /// Equal split with deterministic remainder cent distribution.
    /// Invariant: sum(result.values) == totalCents
    static func equalSplit(totalCents: Int64, memberIds: [UUID]) -> [UUID: Int64] {
        guard !memberIds.isEmpty, totalCents >= 0 else { return [:] }
        let count = Int64(memberIds.count)
        let base = totalCents / count
        let remainder = Int(totalCents % count)

        var result: [UUID: Int64] = [:]
        for (index, id) in memberIds.enumerated() {
            result[id] = base + (index < remainder ? 1 : 0)
        }
        return result
    }

    /// Share-based split (e.g., 2:1:1) with deterministic largest-remainder distribution.
    static func sharesSplit(totalCents: Int64, shares: [UUID: Double]) -> [UUID: Int64] {
        let valid = shares.filter { $0.value > 0 }
        let totalWeight = valid.values.reduce(0, +)
        guard totalWeight > 0, totalCents >= 0 else { return [:] }

        let ordered = valid.sorted { $0.key.uuidString < $1.key.uuidString }
        var result: [UUID: Int64] = [:]
        var remainders: [(UUID, Double)] = []
        var allocated: Int64 = 0

        for (id, weight) in ordered {
            let exact = Double(totalCents) * (weight / totalWeight)
            let floored = Int64(floor(exact))
            result[id] = floored
            allocated += floored
            remainders.append((id, exact - Double(floored)))
        }

        let left = Int(totalCents - allocated)
        let topRemainders = remainders.sorted {
            if abs($0.1 - $1.1) > 1e-9 { return $0.1 > $1.1 }
            return $0.0.uuidString < $1.0.uuidString
        }
        for i in 0..<left {
            result[topRemainders[i].0, default: 0] += 1
        }
        return result
    }

    /// Percentage split (percentages should sum to 100). Uses largest-remainder cent distribution.
    static func percentSplit(totalCents: Int64, percents: [UUID: Double]) -> [UUID: Int64] {
        sharesSplit(totalCents: totalCents, shares: percents)
    }

    /// Adjustment split: add/subtract fixed cents per person, then split remaining equally.
    static func adjustmentSplit(totalCents: Int64, memberIds: [UUID], adjustmentsCents: [UUID: Int64]) -> [UUID: Int64] {
        guard !memberIds.isEmpty else { return [:] }
        let sumAdj = memberIds.reduce(Int64(0)) { $0 + (adjustmentsCents[$1] ?? 0) }
        let remaining = totalCents - sumAdj
        guard remaining >= 0 else { return [:] }
        var base = equalSplit(totalCents: remaining, memberIds: memberIds)
        for id in memberIds {
            base[id, default: 0] += (adjustmentsCents[id] ?? 0)
        }
        return base
    }

    /// Itemized receipt split supporting items, Pfand deposits, tax, tip, and discounts.
    static func itemizedSplit(items: [ExpenseItem]) -> [UUID: Int64] {
        var totals: [UUID: Int64] = [:]
        for item in items {
            let assignees = Array(item.assignedUserIds).sorted { $0.uuidString < $1.uuidString }
            guard !assignees.isEmpty else { continue }
            let isNegative = item.priceCents < 0
            let absPrice = abs(item.priceCents)
            let split = equalSplit(totalCents: absPrice, memberIds: assignees)
            for (uid, cents) in split {
                totals[uid, default: 0] += isNegative ? -cents : cents
            }
        }
        return totals
    }

    /// Verify exact cent balance for splits or payers.
    static func isBalanced(totalCents: Int64, entries: [Int64]) -> Bool {
        entries.reduce(0, +) == totalCents
    }
}
