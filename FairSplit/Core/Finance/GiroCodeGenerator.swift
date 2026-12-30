import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI
import UIKit

/// Generates valid EPC069-12 GiroCode payloads used by German banking apps
/// (Sparkasse, N26, DKB, ING, Volksbank, Commerzbank).
enum GiroCodeGenerator {
    static func payload(
        recipientName: String,
        iban: String,
        bic: String = "",
        amountCents: Int64,
        reference: String
    ) -> String {
        let cleanIBAN = iban.replacingOccurrences(of: " ", with: "").uppercased()
        let cleanName = String(recipientName.prefix(70))
        let cleanRef = String(reference.prefix(140))
        let amountStr = String(format: "EUR%.2f", Double(amountCents) / 100.0)

        return [
            "BCD",
            "002",
            "1",
            "SCT",
            bic.uppercased(),
            cleanName,
            cleanIBAN,
            amountStr,
            "",
            "",
            cleanRef,
            ""
        ].joined(separator: "\n")
    }

    static func qrImage(for string: String) -> UIImage? {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"

        guard let outputImage = filter.outputImage else { return nil }
        let scaled = outputImage.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }

    static func formatIBAN(_ iban: String) -> String {
        let stripped = iban.replacingOccurrences(of: " ", with: "").uppercased()
        return stride(from: 0, to: stripped.count, by: 4).map { idx in
            let start = stripped.index(stripped.startIndex, offsetBy: idx)
            let end = stripped.index(start, offsetBy: min(4, stripped.count - idx))
            return String(stripped[start..<end])
        }.joined(separator: " ")
    }
}
