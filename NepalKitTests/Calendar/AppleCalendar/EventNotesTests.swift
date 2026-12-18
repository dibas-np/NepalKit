// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import Testing
@testable import NepalKit

/// Notes read as Calendar shows them.
struct EventNotesTests {
    @Test func invitationDividersAndBlankRunsGo() {
        let notes = """
        Agenda first.
        -::~:~::~:~::~:~::~:~::~:~::~:~::~:~::~:~::-


        Or dial: (US) +1 555-010-0199 PIN: 123#
        Please do not edit this section.
        -::~:~::~:~::~:~::~:~::~:~::~:~::~:~::~:~::-
        """
        #expect(EventNotes.cleaned(notes) == "Agenda first.\n\nOr dial: (US) +1 555-010-0199 PIN: 123#")
        #expect(EventNotes.cleaned("-::~:~::~:~::~:~::-") == nil)
        #expect(EventNotes.cleaned(nil) == nil)
    }

    @Test func linksAndPhoneNumbersBecomeClickable() {
        let text = EventNotes.linked("Notes at https://example.com/doc or call +1 555-010-0199")
        let links = text.runs.compactMap(\.link)
        #expect(links.contains(URL(string: "https://example.com/doc")!))
        #expect(links.contains { $0.scheme == "tel" && $0.absoluteString.contains("15550100199") })
    }

    @Test func theVideoCallIsFoundWhereverItIs() {
        #expect(EventNotes.conferenceLink(in: [nil, "Room 4", "Join https://us02web.zoom.us/j/123"])
            == URL(string: "https://us02web.zoom.us/j/123"))
        #expect(EventNotes.conferenceLink(in: ["https://meet.google.com/abc-defg-hij"]) == URL(string: "https://meet.google.com/abc-defg-hij"))
        #expect(EventNotes.conferenceLink(in: ["See https://example.com"]) == nil)
    }
}
