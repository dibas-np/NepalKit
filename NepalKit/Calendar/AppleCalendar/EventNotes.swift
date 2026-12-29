// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation

enum EventNotes {
    static let conferenceHosts = [
        "meet.google.com", "zoom.us", "teams.microsoft.com", "teams.live.com", "webex.com", "facetime.apple.com",
        "whereby.com", "meet.jit.si",
    ]

    private static let doNotEdit = "Please do not edit this section."

    static func cleaned(_ notes: String?) -> String? {
        guard let notes else { return nil }
        var kept: [Substring] = []
        for line in notes.split(separator: "\n", omittingEmptySubsequences: false) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if isDivider(trimmed) || trimmed == doNotEdit { continue }
            if trimmed.isEmpty, kept.last.map({ $0.trimmingCharacters(in: .whitespaces).isEmpty }) ?? true { continue }
            kept.append(line)
        }
        let text = kept.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    private static func isDivider(_ line: String) -> Bool {
        line.count >= 8 && line.allSatisfy { "-:~_=*".contains($0) }
    }

    static func linked(_ text: String) -> AttributedString {
        var result = AttributedString(text)
        for match in matches(in: text) {
            guard let range = Range(match.range, in: text), let attributed = Range(range, in: result) else { continue }
            if let url = match.url, ["https", "http", "mailto", "tel"].contains(url.scheme?.lowercased()) {
                result[attributed].link = url
            } else if let number = match.phoneNumber?.prefix(while: { $0 != ";" }) {
                // An extension follows the semicolon.
                result[attributed].link = URL(string: "tel:\(number.filter { $0.isNumber || $0 == "+" })")
            }
        }
        return result
    }

    static func conferenceLink(in texts: [String?]) -> URL? {
        for text in texts.compactMap(\.self) {
            for match in matches(in: text) {
                guard let url = match.url, ["https", "http"].contains(url.scheme?.lowercased()), let host = url.host()?.lowercased(),
                      conferenceHosts.contains(where: { host == $0 || host.hasSuffix(".\($0)") }),
                      var secure = URLComponents(url: url, resolvingAgainstBaseURL: false)
                else { continue }
                // A link typed without a scheme is read as http.
                secure.scheme = "https"
                return secure.url
            }
        }
        return nil
    }

    private static func matches(in text: String) -> [NSTextCheckingResult] {
        let types: NSTextCheckingResult.CheckingType = [.link, .phoneNumber]
        guard let detector = try? NSDataDetector(types: types.rawValue) else { return [] }
        return detector.matches(in: text, range: NSRange(text.startIndex..., in: text))
    }
}
