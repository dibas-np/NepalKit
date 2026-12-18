// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation

/// An event's notes as Calendar shows them: an invitation's divider lines
/// dropped, links and phone numbers clickable, and the video call found.
enum EventNotes {
    /// Services whose links open a video call.
    static let conferenceHosts = [
        "meet.google.com", "zoom.us", "teams.microsoft.com", "teams.live.com", "webex.com", "facetime.apple.com",
        "whereby.com", "meet.jit.si",
    ]

    /// The line Google Calendar puts inside its divider.
    private static let doNotEdit = "Please do not edit this section."

    /// `notes` without divider lines such as Google Meet's "-::~:~::~:~…", and
    /// without runs of blank lines; nil when nothing is left.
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

    /// `text` with its links and phone numbers made clickable.
    static func linked(_ text: String) -> AttributedString {
        var result = AttributedString(text)
        for match in matches(in: text) {
            guard let range = Range(match.range, in: text), let attributed = Range(range, in: result) else { continue }
            if let url = match.url {
                result[attributed].link = url
            } else if let number = match.phoneNumber {
                result[attributed].link = URL(string: "tel:\(number.filter { $0.isNumber || $0 == "+" })")
            }
        }
        return result
    }

    /// The first video call link in `texts` (the event's URL, location and notes).
    static func conferenceLink(in texts: [String?]) -> URL? {
        for text in texts.compactMap(\.self) {
            for match in matches(in: text) {
                guard let url = match.url, let host = url.host()?.lowercased() else { continue }
                if conferenceHosts.contains(where: { host == $0 || host.hasSuffix(".\($0)") }) { return url }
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
