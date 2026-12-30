import Foundation

enum CurrencyFormatter {
    static func format(
        cents: Int64,
        currency: CurrencyCode = .eur,
        showSign: Bool = false,
        compact: Bool = false
    ) -> String {
        let absValue = Double(abs(cents)) / 100.0
        let signPrefix: String
        if cents < 0 {
            signPrefix = "-"
        } else if showSign && cents > 0 {
            signPrefix = "+"
        } else {
            signPrefix = ""
        }

        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_US")
        if compact && cents % 100 == 0 {
            formatter.minimumFractionDigits = 0
            formatter.maximumFractionDigits = 0
        } else {
            formatter.minimumFractionDigits = 2
            formatter.maximumFractionDigits = 2
        }

        let num = formatter.string(from: NSNumber(value: absValue)) ?? String(format: "%.2f", absValue)
        if currency == .chf {
            return "\(signPrefix)CHF \(num)"
        }
        return "\(signPrefix)\(currency.symbol)\(num)"
    }

    static func parseCents(from raw: String) -> Int64? {
        let cleaned = raw
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: "€", with: "")
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: " ", with: "")
        guard let value = Double(cleaned), value >= 0 else { return nil }
        return Int64((value * 100.0).rounded())
    }
}
