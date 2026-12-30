import Foundation

/// Fetches daily ECB exchange rates via Frankfurter API (100% free, no API key required).
/// Falls back cleanly to reliable static reference rates when offline.
enum FXRateService {
    static let fallbackToEUR: [CurrencyCode: Double] = [
        .eur: 1.0,
        .usd: 0.92,
        .gbp: 1.18,
        .chf: 1.06,
        .inr: 0.011
    ]

    static func fetchRatesToEUR() async -> [CurrencyCode: Double] {
        guard let url = URL(string: "https://api.frankfurter.app/latest?from=EUR&to=USD,GBP,CHF,INR") else {
            return fallbackToEUR
        }
        struct Response: Decodable {
            let rates: [String: Double]
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode(Response.self, from: data)
            var result: [CurrencyCode: Double] = [.eur: 1.0]
            for currency in CurrencyCode.allCases where currency != .eur {
                if let eurToTarget = decoded.rates[currency.rawValue], eurToTarget > 0 {
                    result[currency] = 1.0 / eurToTarget
                } else {
                    result[currency] = fallbackToEUR[currency] ?? 1.0
                }
            }
            return result
        } catch {
            return fallbackToEUR
        }
    }
}
