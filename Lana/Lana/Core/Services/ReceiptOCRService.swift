//
//  ReceiptOCRService.swift
//  Lana
//
//  Extracts text from a receipt photo using the Vision framework,
//  then parses the recognized text to find amount, date, and
//  merchant name. Pure on-device processing — no network call.
//
//  The AI categorization step (mapping merchant → category) is
//  handled separately by `AICategorizationService` using the Claude
//  API, and is therefore Premium-only. The OCR itself is also
//  Premium but runs locally.
//

import Foundation
import OSLog
import UIKit
import Vision

enum ReceiptOCRService {
    /// Structured data extracted from a receipt image.
    struct ReceiptData: Sendable {
        var amount: Decimal?
        var date: Date?
        var merchant: String?
        var rawText: String
    }

    private static let logger = Logger(subsystem: "sergio.Lana", category: "ocr")

    /// Runs OCR on an image and extracts structured receipt data.
    /// All processing is on-device via Vision.
    static func scan(image: UIImage) async throws -> ReceiptData {
        let recognizedText = try await recognizeText(in: image)
        let parsed = parse(recognizedText)
        logger.info("OCR found \(recognizedText.count) chars, amount=\(parsed.amount.map(String.init(describing:)) ?? "nil", privacy: .public)")
        return parsed
    }

    // MARK: - Vision text recognition

    private static func recognizeText(in image: UIImage) async throws -> String {
        guard let cgImage = image.cgImage else {
            throw OCRError.invalidImage
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let observations = request.results as? [VNRecognizedTextObservation] ?? []
                let text = observations.compactMap { observation in
                    observation.topCandidates(1).first?.string
                }.joined(separator: "\n")
                continuation.resume(returning: text)
            }
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["en", "es"]
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    // MARK: - Parsing

    private static func parse(_ text: String) -> ReceiptData {
        var data = ReceiptData(rawText: text)
        data.amount = extractAmount(from: text)
        data.date = extractDate(from: text)
        data.merchant = extractMerchant(from: text)
        return data
    }

    /// Finds the largest currency-formatted number in the text,
    /// which is typically the total. Handles $, MXN, USD prefixes
    /// and comma/dot separators.
    private static func extractAmount(from text: String) -> Decimal? {
        // Match patterns like "$123.45", "123,456.78", "$ 1,234.56"
        let pattern = #"(?:\$\s*|MXN\s*|USD\s*)?(\d{1,3}(?:[,]\d{3})*(?:\.\d{1,2}))"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
            return nil
        }

        let nsText = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: nsText.length))

        var largest: Decimal = 0
        for match in matches {
            let fullRange = match.range(at: 1)
            guard fullRange.location != NSNotFound else { continue }
            var numberString = nsText.substring(with: fullRange)
            numberString = numberString.replacingOccurrences(of: ",", with: "")
            if let value = Decimal(string: numberString), value > largest {
                largest = value
            }
        }

        return largest > 0 ? largest : nil
    }

    /// Attempts to find a date in common receipt formats.
    private static func extractDate(from text: String) -> Date? {
        let datePatterns = [
            "MM/dd/yyyy", "dd/MM/yyyy", "yyyy-MM-dd",
            "MM-dd-yyyy", "dd-MM-yyyy",
            "MMM dd, yyyy", "dd MMM yyyy",
        ]

        // Extract date-like substrings
        let dateRegex = try? NSRegularExpression(
            pattern: #"\d{1,4}[/-]\d{1,2}[/-]\d{2,4}|\w{3}\s+\d{1,2},?\s+\d{4}"#,
            options: .caseInsensitive
        )
        let nsText = text as NSString
        let matches = dateRegex?.matches(in: text, range: NSRange(location: 0, length: nsText.length)) ?? []

        for match in matches {
            let candidate = nsText.substring(with: match.range)
            for pattern in datePatterns {
                let formatter = DateFormatter()
                formatter.dateFormat = pattern
                formatter.locale = Locale(identifier: "en_US_POSIX")
                if let date = formatter.date(from: candidate) {
                    // Sanity: reject dates more than a year in the future
                    // or more than 5 years in the past.
                    let now = Date()
                    let oneYearAhead = Calendar.current.date(byAdding: .year, value: 1, to: now)!
                    let fiveYearsAgo = Calendar.current.date(byAdding: .year, value: -5, to: now)!
                    if date >= fiveYearsAgo && date <= oneYearAhead {
                        return date
                    }
                }
            }
        }
        return nil
    }

    /// Uses the first non-numeric, non-trivial line as the merchant.
    private static func extractMerchant(from text: String) -> String? {
        let lines = text.components(separatedBy: .newlines)
        for line in lines.prefix(5) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.count >= 3,
                  trimmed.count <= 60,
                  !trimmed.allSatisfy({ $0.isNumber || $0.isPunctuation || $0.isWhitespace })
            else { continue }
            return trimmed
        }
        return nil
    }

    // MARK: - Errors

    enum OCRError: LocalizedError {
        case invalidImage

        var errorDescription: String? {
            switch self {
            case .invalidImage: String(localized: "Could not process this image.")
            }
        }
    }
}
