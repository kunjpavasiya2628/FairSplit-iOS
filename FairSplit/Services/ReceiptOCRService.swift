import Foundation
import UIKit
import Vision

/// On-device receipt OCR using Apple Vision (100% free & offline).
/// Optimized for German supermarket receipts (REWE, Lidl, Aldi, Edeka, dm, Penny, Netto).
enum ReceiptOCRService {
    static func recognizeItems(from image: UIImage, defaultAssignees: Set<UUID>) async -> [ExpenseItem] {
        guard let cgImage = image.cgImage else { return [] }

        let lines: [String] = await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { req, _ in
                let results = (req.results as? [VNRecognizedTextObservation]) ?? []
                let textLines = results.compactMap { $0.topCandidates(1).first?.string }
                continuation.resume(returning: textLines)
            }
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["de-DE", "en-US"]
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: [])
            }
        }

        return parseReceiptLines(lines, defaultAssignees: defaultAssignees)
    }

    static func parseReceiptLines(_ lines: [String], defaultAssignees: Set<UUID>) -> [ExpenseItem] {
        let ignoredKeywords = ["summe", "total", "mwst", "bar", "gegeben", "zurück", "ec-karte", "visa", "mastercard", "rabatt-summe", "datum", "uhr", "kasse", "steuer", "brutto", "netto", "beleg", "tse", "rewe", "lidl", "aldi", "edeka"]
        let priceRegex = try? NSRegularExpression(pattern: #"(-?\d{1,4}[.,]\d{2})\s*[AB]?$"#)
        var parsed: [ExpenseItem] = []

        for rawLine in lines {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            let lower = line.lowercased()
            guard line.count >= 4, !ignoredKeywords.contains(where: { lower.contains($0) }) else { continue }

            let nsRange = NSRange(line.startIndex..., in: line)
            guard let match = priceRegex?.firstMatch(in: line, range: nsRange),
                  let priceRange = Range(match.range(at: 1), in: line) else { continue }

            let priceStr = line[priceRange].replacingOccurrences(of: ",", with: ".")
            guard let value = Double(priceStr), abs(value) >= 0.05 && abs(value) <= 999.99 else { continue }

            let namePart = String(line[..<priceRange.lowerBound])
                .trimmingCharacters(in: CharacterSet.whitespaces.union(.punctuationCharacters))
            guard !namePart.isEmpty else { continue }

            let cents = Int64((value * 100.0).rounded())
            let kind: ItemKind = lower.contains("pfand") ? .pfand : (cents < 0 ? .discount : .item)
            parsed.append(
                ExpenseItem(
                    id: UUID(),
                    name: namePart,
                    priceCents: cents,
                    kind: kind,
                    assignedUserIds: defaultAssignees
                )
            )
        }
        return parsed
    }

    /// Sample REWE Berlin receipt matching Screen 6 exact math (€19.25 total).
    static func sampleREWEItems(kunj: UUID, lukas: UUID, anna: UUID, jonas: UUID) -> [ExpenseItem] {
        [
            ExpenseItem(id: UUID(), name: "Organic Milk 1L (x2)", priceCents: 360, kind: .item, assignedUserIds: [kunj, lukas]),
            ExpenseItem(id: UUID(), name: "Chicken Breast 500g", priceCents: 700, kind: .item, assignedUserIds: [kunj, jonas]),
            ExpenseItem(id: UUID(), name: "Pasta & Pesto Bundle", priceCents: 480, kind: .item, assignedUserIds: [kunj, lukas, anna, jonas]),
            ExpenseItem(id: UUID(), name: "Oat Milk Barista", priceCents: 225, kind: .item, assignedUserIds: [anna]),
            ExpenseItem(id: UUID(), name: "Pfand Deposit (bottles)", priceCents: 160, kind: .pfand, assignedUserIds: [kunj, lukas, anna, jonas])
        ]
    }
}
