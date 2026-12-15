// ROMForge — a native ROM collection manager for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import Foundation

/// Edits for a disc's `.cue` sheet. Renaming a track file without touching the sheet leaves a
/// `FILE "old name.bin"` line pointing nowhere, and an emulator can no longer open the disc.
public enum CueSheet {
    /// `data` with the name in every `FILE "…"` line replaced through `renames` (old track name →
    /// new one; compared by file name, ignoring case). Everything else — line endings, indexes,
    /// spacing, text encoding — is kept byte for byte. `nil` when the sheet is not text or no line changes.
    public static func rewriting(_ data: Data, renames: [String: String]) -> Data? {
        let encoding: String.Encoding = String(data: data, encoding: .utf8) != nil ? .utf8 : .isoLatin1
        guard let text = String(data: data, encoding: encoding),
              let pattern = try? NSRegularExpression(pattern: "^([ \\t]*FILE[ \\t]+\")([^\"]*)(\")", options: [.anchorsMatchLines, .caseInsensitive])
        else { return nil }
        let lookup = Dictionary(renames.map { (($0.key as NSString).lastPathComponent.lowercased(), ($0.value as NSString).lastPathComponent) }, uniquingKeysWith: { first, _ in first })
        var result = ""
        var cursor = text.startIndex
        var changed = false
        for match in pattern.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let nameRange = Range(match.range(at: 2), in: text) else { continue }
            let current = (String(text[nameRange]) as NSString).lastPathComponent
            guard let replacement = lookup[current.lowercased()], replacement != current else { continue }
            result += text[cursor ..< nameRange.lowerBound] + replacement
            cursor = nameRange.upperBound
            changed = true
        }
        guard changed else { return nil }
        result += text[cursor...]
        return result.data(using: encoding)
    }
}
