import Foundation
import PDFKit

struct SentenceExtractor {
    static func extractSentences(
        around word: String,
        in pageText: String,
        count: Int
    ) -> String {
        let sentenceTerminators: CharacterSet = CharacterSet(charactersIn: ".!?\n")

        guard let wordRange = pageText.range(of: word, options: .caseInsensitive) else {
            return word
        }

        let wordLocation = pageText.distance(from: pageText.startIndex, to: wordRange.lowerBound)

        // Find sentence boundaries
        var sentences: [(range: Range<String.Index>, text: String)] = []
        var currentStart = pageText.startIndex

        let scanner = Scanner(string: pageText)
        scanner.charactersToBeSkipped = nil
        var lastEnd = pageText.startIndex

        // Split text into sentences
        var searchStart = pageText.startIndex
        while searchStart < pageText.endIndex {
            // Find next sentence terminator
            var terminatorIndex: String.Index? = nil
            var idx = searchStart
            while idx < pageText.endIndex {
                let char = pageText[idx]
                if char == "." || char == "!" || char == "?" {
                    // Check it's not an abbreviation (simple heuristic: followed by space + uppercase or end)
                    let nextIdx = pageText.index(after: idx)
                    if nextIdx >= pageText.endIndex {
                        terminatorIndex = idx
                        break
                    }
                    let nextChar = pageText[nextIdx]
                    if nextChar == " " || nextChar == "\n" || nextChar == "\r" {
                        terminatorIndex = idx
                        break
                    }
                }
                if char == "\n" {
                    // Treat newline as sentence boundary only for double newlines
                    let nextIdx = pageText.index(after: idx)
                    if nextIdx < pageText.endIndex && pageText[nextIdx] == "\n" {
                        terminatorIndex = idx
                        break
                    }
                }
                idx = pageText.index(after: idx)
            }

            if let termIdx = terminatorIndex {
                let sentenceEnd = pageText.index(after: termIdx)
                let range = currentStart..<sentenceEnd
                let text = String(pageText[range]).trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty {
                    sentences.append((range: range, text: text))
                }
                currentStart = sentenceEnd
                // Skip whitespace after sentence
                while currentStart < pageText.endIndex &&
                      (pageText[currentStart] == " " || pageText[currentStart] == "\n" || pageText[currentStart] == "\r") {
                    currentStart = pageText.index(after: currentStart)
                }
                searchStart = currentStart
            } else {
                // No more terminators - rest is last sentence
                let range = currentStart..<pageText.endIndex
                let text = String(pageText[range]).trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty {
                    sentences.append((range: range, text: text))
                }
                break
            }
        }

        // If no sentences found, return the whole text
        if sentences.isEmpty {
            return pageText
        }

        // Find which sentence contains the word
        var targetIndex = 0
        for (index, sentence) in sentences.enumerated() {
            if sentence.range.contains(wordRange.lowerBound) ||
               sentence.range.overlaps(wordRange) {
                targetIndex = index
                break
            }
        }

        // Expand to requested number of sentences
        let halfContext = (count - 1) / 2
        let startIndex = max(0, targetIndex - halfContext)
        let endIndex = min(sentences.count - 1, targetIndex + halfContext + (count - 1) % 2)

        let result = sentences[startIndex...endIndex]
            .map { $0.text }
            .joined(separator: " ")

        return result
    }

    static func extractPageText(from page: PDFPage) -> String? {
        return page.string
    }
}
