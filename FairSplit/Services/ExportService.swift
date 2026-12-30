import Foundation
import UIKit

enum ExportService {
    static func exportCSV(
        expenses: [Expense],
        groups: [ExpenseGroup],
        users: [UserProfile]
    ) throws -> URL {
        let userMap = Dictionary(uniqueKeysWithValues: users.map { ($0.id, $0.displayName) })
        let groupMap = Dictionary(uniqueKeysWithValues: groups.map { ($0.id, $0.name) })
        let df = ISO8601DateFormatter()
        df.formatOptions = [.withFullDate]

        var csv = "Date,Group,Title,Category,Currency,Amount,Split Type,Payers,Notes\n"
        for e in expenses.filter({ !$0.isDeleted }).sorted(by: { $0.date > $1.date }) {
            let dateStr = df.string(from: e.date)
            let groupName = escapeCSV(e.groupId.flatMap { groupMap[$0] } ?? "Non-group 1:1")
            let title = escapeCSV(e.title)
            let category = escapeCSV(e.category.labelEN)
            let amount = String(format: "%.2f", Double(e.amountCents) / 100.0)
            let payers = escapeCSV(e.payers.map { "\(userMap[$0.userId] ?? "Member"): \(CurrencyFormatter.format(cents: $0.paidCents, currency: e.currency))" }.joined(separator: " | "))
            let notes = escapeCSV(e.notes)
            csv += "\(dateStr),\(groupName),\(title),\(category),\(e.currency.rawValue),\(amount),\(e.splitType.title),\(payers),\(notes)\n"
        }

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("FairSplit_Export.csv")
        try csv.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    static func exportJSON(
        expenses: [Expense],
        groups: [ExpenseGroup],
        settlements: [Settlement],
        users: [UserProfile]
    ) throws -> URL {
        struct BackupPayload: Codable {
            let exportedAt: Date
            let app: String
            let groups: [ExpenseGroup]
            let users: [UserProfile]
            let expenses: [Expense]
            let settlements: [Settlement]
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(BackupPayload(
            exportedAt: Date(),
            app: "FairSplit iOS (100% Free Backup)",
            groups: groups,
            users: users,
            expenses: expenses,
            settlements: settlements
        ))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("FairSplit_Full_Backup.json")
        try data.write(to: url)
        return url
    }

    static func exportPDF(
        title: String,
        expenses: [Expense],
        groups: [ExpenseGroup],
        users: [UserProfile],
        totalShareCents: Int64
    ) throws -> URL {
        let userMap = Dictionary(uniqueKeysWithValues: users.map { ($0.id, $0.shortName) })
        let groupMap = Dictionary(uniqueKeysWithValues: groups.map { ($0.id, $0.name) })
        let pageRect = CGRect(x: 0, y: 0, width: 595, height: 842) // A4
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)

        let data = renderer.pdfData { ctx in
            ctx.beginPage()
            var y: CGFloat = 48

            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 24, weight: .bold),
                .foregroundColor: UIColor(FSTheme.brandPrimary)
            ]
            title.draw(at: CGPoint(x: 40, y: y), withAttributes: titleAttrs)
            y += 34

            let subAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 12, weight: .regular),
                .foregroundColor: UIColor.darkGray
            ]
            let df = DateFormatter()
            df.dateStyle = .medium
            "Generated \(df.string(from: Date())) • Your Total Share: \(CurrencyFormatter.format(cents: totalShareCents)) • 100% Free Report"
                .draw(at: CGPoint(x: 40, y: y), withAttributes: subAttrs)
            y += 30

            let rowAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 11, weight: .regular),
                .foregroundColor: UIColor.black
            ]
            let boldAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 11, weight: .semibold),
                .foregroundColor: UIColor.black
            ]

            for e in expenses.filter({ !$0.isDeleted }).sorted(by: { $0.date > $1.date }) {
                if y > 780 {
                    ctx.beginPage()
                    y = 48
                }
                let gName = e.groupId.flatMap { groupMap[$0] } ?? "1:1"
                let payerName = e.payers.first.flatMap { userMap[$0.userId] } ?? "Member"
                "\(df.string(from: e.date))  |  \(e.title) (\(gName))".draw(at: CGPoint(x: 40, y: y), withAttributes: boldAttrs)
                CurrencyFormatter.format(cents: e.amountCents, currency: e.currency)
                    .draw(at: CGPoint(x: 490, y: y), withAttributes: boldAttrs)
                y += 16
                "Paid by \(payerName) • \(e.category.labelEN) • \(e.splitType.title)"
                    .draw(at: CGPoint(x: 40, y: y), withAttributes: subAttrs)
                y += 22
            }

            let footer = "FairSplit — Every Splitwise Feature Free Forever"
            footer.draw(at: CGPoint(x: 40, y: 805), withAttributes: rowAttrs)
        }

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("FairSplit_Statement.pdf")
        try data.write(to: url)
        return url
    }

    private static func escapeCSV(_ value: String) -> String {
        if value.contains(",") || value.contains("\"") || value.contains("\n") {
            return "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
        }
        return value
    }
}
