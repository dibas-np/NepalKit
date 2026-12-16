// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

/// The words Ask NepalKit knows: NepalKitCore's own names in both scripts,
/// plus the other spellings people type, all lowercased.
enum AskVocabulary {
    static let bikramSambatMonths: [String: Int] = table(
        core: { BikramSambatDate.monthName($0, style: $1) }, count: 12,
        others: [
            1: ["baishakh", "baisak", "vaishakh", "vaisakh", "बैसाख", "वैशाख"],
            2: ["jeth", "jesth", "jyeshtha", "ज्येष्ठ"],
            3: ["asar", "asadh", "ashadh", "आषाढ"],
            4: ["saun", "sawan", "shravan", "srawan", "श्रावण"],
            5: ["bhadau", "bhado", "भाद्र"],
            6: ["asoj", "ashwin", "aswin", "आश्विन"],
            7: ["kattik", "kartika", "कार्तिक"],
            8: ["mansir", "manshir", "मङ्सिर", "मार्ग"],
            9: ["push", "paush", "pus", "पुष", "पौष"],
            10: ["maagh"],
            11: ["fagun", "phagun", "phalgun", "फाल्गुन"],
            12: ["chait", "चैत्र"],
        ]
    )

    static let gregorianMonths: [String: Int] = {
        var names: [String: Int] = [:]
        let nepali = ["जनवरी", "फेब्रुअरी", "मार्च", "अप्रिल", "मे", "जुन", "जुलाई", "अगस्ट", "सेप्टेम्बर", "अक्टोबर", "नोभेम्बर", "डिसेम्बर"]
        for (index, name) in GregorianDate.monthNames.enumerated() {
            names[name.lowercased()] = index + 1
            names[String(name.lowercased().prefix(3))] = index + 1
            names[nepali[index]] = index + 1
        }
        names["sept"] = 9
        return names
    }()

    /// Day of the paksha (1–15); Aunsi is the 15th of Krishna paksha.
    static let tithis: [String: Int] = table(
        core: { Tithi(number: $0)?.name(style: $1) }, count: 15,
        others: [
            1: ["pratipad", "parewa", "pariwa", "परेवा"],
            2: ["dutiya", "दुतिया"],
            4: ["chauthi", "चौथी"],
            5: ["पंचमी"],
            6: ["sasthi", "shasthi", "खष्ठी"],
            8: ["astami"],
            9: ["nawami"],
            10: ["dasami"],
            11: ["ekadasi", "एकादशि"],
            12: ["dwadasi"],
            13: ["triyodashi"],
            15: ["poornima", "punima", "पुर्णिमा"],
        ]
    )

    static let newMoon: Set<String> = ["aunsi", "ausi", "amavasya", "amavashya", "औंसी", "औँसी", "औसी", "अमावस्या"]

    static let pakshas: [String: Paksha] = [
        "shukla": .shukla, "sukla": .shukla, "शुक्ल": .shukla, "waxing": .shukla,
        "krishna": .krishna, "krisna": .krishna, "कृष्ण": .krishna, "waning": .krishna,
    ]

    static let relativeDays: [String: Int] = [
        "today": 0, "aaja": 0, "aaj": 0, "आज": 0,
        "tomorrow": 1, "bholi": 1, "भोलि": 1, "भोली": 1,
        "parsi": 2, "parshi": 2, "पर्सि": 2, "पर्सी": 2,
        "yesterday": -1, "hijo": -1, "हिजो": -1,
        "asti": -2, "अस्ति": -2,
    ]

    static let dayUnits: [String: Int] = ["day": 1, "days": 1, "din": 1, "दिन": 1, "week": 7, "weeks": 7, "hapta": 7, "हप्ता": 7]
    static let forward: Set<String> = ["after", "later", "from", "pachi", "paxi", "पछि", "पछाडि", "in"]
    static let backward: Set<String> = ["ago", "before", "earlier", "agadi", "aghi", "अघि", "अगाडि", "पहिले"]
    static let tithiWords: Set<String> = ["tithi", "तिथि"]
    static let untilWords: Set<String> = ["until", "till", "untill", "samma", "सम्म", "howmany", "कति"]
    static let upcomingWords: Set<String> = [
        "festival", "festivals", "holiday", "holidays", "upcoming", "parva", "चाड", "चाडपर्व", "चाडपर्वहरू", "पर्व", "पर्वहरू", "बिदा", "बिदाहरू",
    ]
    static let bikramSambatMarks: Set<String> = ["bs", "vs", "बिसं", "विसं", "बि", "वि"]
    static let gregorianMarks: Set<String> = ["ad", "ई", "ईसं", "इस्वी", "ईस्वी"]
    /// Question words dropped before a festival's name is looked up.
    static let filler: Set<String> = [
        "when", "is", "the", "next", "this", "year", "date", "of", "what", "which", "day", "falls", "fall", "does", "in",
        "on", "for", "at", "a", "an", "it", "will", "be",
        "howmany", "days", "to", "until", "till", "samma", "कति", "दिन", "सम्म",
        "kahile", "कहिले", "हो", "छ", "पर्छ", "पर्ने", "को", "मिति", "आउने", "अर्को", "arko",
    ]

    /// Other names people use for a festival, to the name NepalKit's data
    /// gives it.
    static let festivalAliases: [String: String] = [
        "festival of lights": "Laxmi Puja", "deepawali": "Laxmi Puja", "dipawali": "Laxmi Puja", "diwali": "Laxmi Puja",
        "deepavali": "Laxmi Puja", "दीपावली": "Laxmi Puja",
        "festival of colours": "Holi", "festival of colors": "Holi", "fagu": "Holi", "phagu": "Holi", "फागु": "Holi",
        "dasain": "Dashain", "dasai": "Dashain", "dussehra": "Dashain", "दसैं": "Dashain", "दसैँ": "Dashain", "दशैँ": "Dashain",
        "tiwar": "Tihar", "tij": "Teej", "तीज": "Teej", "women's festival": "Teej",
        "nepali new year": "Nepali New Year", "new year": "Nepali New Year", "नयाँ वर्ष": "Nepali New Year",
        "brothers and sisters": "Bhai Tika", "bhaitika": "Bhai Tika", "भाइटीका": "Bhai Tika",
        "makar sankranti": "Maghe Sankranti", "maghi": "Maghi",
        "shivratri": "Maha Shivaratri", "shivaratri": "Maha Shivaratri", "buddha purnima": "Buddha Jayanti",
        "rakhi": "Raksha Bandhan", "xmas": "Christmas", "mothers day": "Mother's Day", "fathers day": "Father's Day",
    ]

    /// Nepali endings dropped when the word alone is known, as in "आजको" or "दिनपछि".
    static let suffixes = ["को", "का", "की", "मा", "पछि", "सम्म"]

    private static func table(core: (Int, MonthNameStyle) -> String?, count: Int, others: [Int: [String]]) -> [String: Int] {
        var names: [String: Int] = [:]
        for index in 1 ... count {
            for style in MonthNameStyle.allCases {
                if let name = core(index, style) { names[name.lowercased()] = index }
            }
            for name in others[index] ?? [] { names[name] = index }
        }
        return names
    }
}
