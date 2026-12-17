//
//  holidays.swift
//  Created by Michael Radwin on 8/29/21.
//

import Foundation

public struct HolidayFlags: OptionSet, Sendable {
    public let rawValue: Int32
    public init(rawValue: Int32) {
        self.rawValue = rawValue
    }
    public static let chag = HolidayFlags(rawValue: 0x000001)
    public static let lightCandles = HolidayFlags(rawValue: 0x000002)
    public static let yomTovEnds = HolidayFlags(rawValue: 0x000004)
    public static let chulOnly = HolidayFlags(rawValue: 0x000008) // chutz l'aretz (Diaspora)
    public static let ilOnly = HolidayFlags(rawValue: 0x000010) // b'aretz (Israel)
    public static let lightCandlesTzeis = HolidayFlags(rawValue: 0x000020)
    public static let chanukahCandles = HolidayFlags(rawValue: 0x000040)
    public static let roshChodesh = HolidayFlags(rawValue: 0x000080)
    public static let minorFast = HolidayFlags(rawValue: 0x000100)
    public static let specialShabbat = HolidayFlags(rawValue: 0x000200)
    public static let parshaHashavua = HolidayFlags(rawValue: 0x000400)
    public static let dafYomi = HolidayFlags(rawValue: 0x000800)
    public static let omerCount = HolidayFlags(rawValue: 0x001000)
    public static let modernHoliday = HolidayFlags(rawValue: 0x002000)
    public static let majorFast = HolidayFlags(rawValue: 0x004000)
    public static let shabbatMevarchim = HolidayFlags(rawValue: 0x008000)
    public static let molad = HolidayFlags(rawValue: 0x010000)
    public static let userEvent = HolidayFlags(rawValue: 0x020000)
    public static let hebrewDate = HolidayFlags(rawValue: 0x040000)
    public static let minorHoliday = HolidayFlags(rawValue: 0x080000)
    public static let erev = HolidayFlags(rawValue: 0x100000)
    public static let cholHamoed = HolidayFlags(rawValue: 0x200000)
    public static let yomKippurKatan = HolidayFlags(rawValue: 0x800000)
    public static let behab = HolidayFlags(rawValue: 0x10000000)
}

public struct HEvent: Comparable, Sendable {
    public static func < (lhs: HEvent, rhs: HEvent) -> Bool {
        return lhs.hdate < rhs.hdate
    }

    public static func == (lhs: HEvent, rhs: HEvent) -> Bool {
        return lhs.desc == rhs.desc && lhs.hdate == rhs.hdate && lhs.flags == rhs.flags
    }

    public let hdate: HDate
    public let desc: String
    public let flags: HolidayFlags
    public let emoji: String?
    public init(hdate: HDate, desc: String, flags: HolidayFlags = [], emoji: String? = nil) {
        self.hdate = hdate
        self.desc = desc
        self.flags = flags
        self.emoji = emoji
    }

    private static let yomKippurKatan = "Yom Kippur Katan"
    private static let roshChodesh = "Rosh Chodesh"

    /// The description translated into `language`, e.g. "יום כיפור קטן שבט".
    ///
    /// Yom Kippur Katan and Rosh Chodesh descriptions are composed of the
    /// holiday name and a month name, which are translated separately.
    public func render(language: TranslationLanguage = .en) -> String {
        let name = flags.contains(.yomKippurKatan) ? Self.yomKippurKatan
            : flags.contains(.roshChodesh) ? Self.roshChodesh : nil
        if let name, desc.hasPrefix(name + " ") {
            let monthName = String(desc.dropFirst(name.count + 1))
            return lookupTranslation(name, language: language) + " " +
                lookupTranslation(monthName, language: language)
        }
        return lookupTranslation(desc, language: language)
    }

    /// Like ``render(language:)``, but omits the month for Yom Kippur Katan.
    public func renderBrief(language: TranslationLanguage = .en) -> String {
        if flags.contains(.yomKippurKatan) {
            return lookupTranslation(Self.yomKippurKatan, language: language)
        }
        return render(language: language)
    }
}

extension HEvent: CustomStringConvertible {
    /// The English description, e.g. "Yom Kippur Katan Sh’vat".
    public var description: String {
        return render()
    }
}

/// A holiday on a fixed Hebrew date.
private struct Holiday {
    let month: HebrewMonth
    let day: Int
    let desc: String
    let flags: HolidayFlags
    let emoji: String?
    init(month: HebrewMonth, day: Int, desc: String, flags: HolidayFlags = [], emoji: String? = nil) {
        self.month = month
        self.day = day
        self.desc = desc
        self.flags = flags
        self.emoji = emoji
    }
}

private let chanukahEmoji = "🕎"
private let sukkotEmoji = "🌿🍋"
private let pesachEmoji = "🫓"

private let staticHolidays: [Holiday] = [
    Holiday(month: .tishrei, day: 1, desc: "Rosh Hashana",
            flags: [.chag,  .lightCandlesTzeis], emoji: "🍏🍯"),
    Holiday(month: .tishrei, day: 2, desc: "Rosh Hashana II",
            flags: [.chag,  .yomTovEnds], emoji: "🍏🍯"),
    Holiday(month: .tishrei, day: 9, desc: "Erev Yom Kippur",
            flags: [.erev, .lightCandles]),
    Holiday(month: .tishrei, day: 10, desc: "Yom Kippur",
            flags: [.chag, .majorFast, .yomTovEnds]),
    Holiday(month: .tishrei, day: 14, desc: "Erev Sukkot",
            flags: [.erev, .lightCandles],
            emoji: sukkotEmoji),

    Holiday(month: .tishrei, day: 15, desc: "Sukkot I",
            flags: [.chulOnly, .chag, .lightCandlesTzeis],
            emoji: sukkotEmoji),
    Holiday(month: .tishrei, day: 16, desc: "Sukkot II",
            flags: [.chulOnly, .chag, .yomTovEnds],
            emoji: sukkotEmoji),
    Holiday(month: .tishrei, day: 17, desc: "Sukkot III (CH''M)",
            flags: [.chulOnly, .cholHamoed],
            emoji: sukkotEmoji),
    Holiday(month: .tishrei, day: 18, desc: "Sukkot IV (CH''M)",
            flags: [.chulOnly, .cholHamoed],
            emoji: sukkotEmoji),
    Holiday(month: .tishrei, day: 19, desc: "Sukkot V (CH''M)",
            flags: [.chulOnly, .cholHamoed],
            emoji: sukkotEmoji),
    Holiday(month: .tishrei, day: 20, desc: "Sukkot VI (CH''M)",
            flags: [.chulOnly, .cholHamoed],
            emoji: sukkotEmoji),
    Holiday(month: .tishrei, day: 22, desc: "Shmini Atzeret",
            flags: [.chulOnly, .chag, .lightCandlesTzeis]),
    Holiday(month: .tishrei, day: 23, desc: "Simchat Torah",
            flags: [.chulOnly, .chag, .yomTovEnds]),

    Holiday(month: .tishrei, day: 15, desc: "Sukkot I",
            flags: [.ilOnly, .chag, .yomTovEnds],
            emoji: sukkotEmoji),
    Holiday(month: .tishrei, day: 16, desc: "Sukkot II (CH''M)",
            flags: [.ilOnly, .cholHamoed],
            emoji: sukkotEmoji),
    Holiday(month: .tishrei, day: 17, desc: "Sukkot III (CH''M)",
            flags: [.ilOnly, .cholHamoed],
            emoji: sukkotEmoji),
    Holiday(month: .tishrei, day: 18, desc: "Sukkot IV (CH''M)",
            flags: [.ilOnly, .cholHamoed],
            emoji: sukkotEmoji),
    Holiday(month: .tishrei, day: 19, desc: "Sukkot V (CH''M)",
            flags: [.ilOnly, .cholHamoed],
            emoji: sukkotEmoji),
    Holiday(month: .tishrei, day: 20, desc: "Sukkot VI (CH''M)",
            flags: [.ilOnly, .cholHamoed],
            emoji: sukkotEmoji),
    Holiday(month: .tishrei, day: 22, desc: "Shmini Atzeret",
            flags: [.ilOnly, .chag, .yomTovEnds]),

    Holiday(month: .tishrei, day: 21, desc: "Sukkot VII (Hoshana Raba)",
            flags: [.lightCandles, .cholHamoed],
            emoji: sukkotEmoji),
    Holiday(month: .kislev, day: 24, desc: "Chanukah: 1 Candle",
            flags: [.erev, .minorHoliday, .chanukahCandles],
            emoji: chanukahEmoji),
    Holiday(month: .tevet, day: 10, desc: "Asara B'Tevet", flags: .minorFast),
    Holiday(month: .shvat, day: 15, desc: "Tu BiShvat", flags: .minorHoliday, emoji: "🌳"),
    Holiday(month: .adarII, day: 13, desc: "Erev Purim", flags: [.erev, .minorHoliday], emoji: "🎭️📜"),
    Holiday(month: .adarII, day: 14, desc: "Purim", flags: .minorHoliday, emoji: "🎭️📜"),
    Holiday(month: .adarII, day: 15, desc: "Shushan Purim", flags: .minorHoliday, emoji: "🎭️📜"),
    Holiday(month: .nisan, day: 14, desc: "Erev Pesach", flags: [.erev, .lightCandles],
            emoji: "🫓🍷"),
    // Pesach Israel
    Holiday(month: .nisan, day: 15, desc: "Pesach I",
            flags: [.ilOnly, .chag, .yomTovEnds],
            emoji: pesachEmoji),
    Holiday(month: .nisan, day: 16, desc: "Pesach II (CH''M)",
            flags: [.ilOnly, .cholHamoed],
            emoji: pesachEmoji),
    Holiday(month: .nisan, day: 17, desc: "Pesach III (CH''M)",
            flags: [.ilOnly, .cholHamoed],
            emoji: pesachEmoji),
    Holiday(month: .nisan, day: 18, desc: "Pesach IV (CH''M)",
            flags: [.ilOnly, .cholHamoed],
            emoji: pesachEmoji),
    Holiday(month: .nisan, day: 19, desc: "Pesach V (CH''M)",
            flags: [.ilOnly, .cholHamoed],
            emoji: pesachEmoji),
    Holiday(month: .nisan, day: 20, desc: "Pesach VI (CH''M)",
            flags: [.ilOnly, .cholHamoed, .lightCandles],
            emoji: pesachEmoji),
    Holiday(month: .nisan, day: 21, desc: "Pesach VII",
            flags: [.ilOnly, .chag, .yomTovEnds],
            emoji: pesachEmoji),
    // Pesach chutz l'aretz
    Holiday(month: .nisan, day: 15, desc: "Pesach I",
            flags: [.chulOnly, .chag, .lightCandlesTzeis],
            emoji: "🫓🍷"),
    Holiday(month: .nisan, day: 16, desc: "Pesach II",
            flags: [.chulOnly, .chag, .yomTovEnds],
            emoji: pesachEmoji),
    Holiday(month: .nisan, day: 17, desc: "Pesach III (CH''M)",
            flags: [.chulOnly, .cholHamoed],
            emoji: pesachEmoji),
    Holiday(month: .nisan, day: 18, desc: "Pesach IV (CH''M)",
            flags: [.chulOnly, .cholHamoed],
            emoji: pesachEmoji),
    Holiday(month: .nisan, day: 19, desc: "Pesach V (CH''M)",
            flags: [.chulOnly, .cholHamoed],
            emoji: pesachEmoji),
    Holiday(month: .nisan, day: 20, desc: "Pesach VI (CH''M)",
            flags: [.chulOnly, .cholHamoed, .lightCandles],
            emoji: pesachEmoji),
    Holiday(month: .nisan, day: 21, desc: "Pesach VII",
            flags: [.chulOnly, .chag, .lightCandlesTzeis],
            emoji: pesachEmoji),
    Holiday(month: .nisan, day: 22, desc: "Pesach VIII",
            flags: [.chulOnly, .chag, .yomTovEnds],
            emoji: pesachEmoji),

    Holiday(month: .iyyar, day: 14, desc: "Pesach Sheni", flags: .minorHoliday),
    Holiday(month: .iyyar, day: 18, desc: "Lag BaOmer", flags: .minorHoliday, emoji: "🔥"),
    Holiday(month: .sivan, day: 5, desc: "Erev Shavuot",
            flags: [.erev, .lightCandles], emoji: "⛰️🌸"),
    Holiday(month: .sivan, day: 6, desc: "Shavuot",
            flags: [.ilOnly, .chag, .yomTovEnds], emoji: "⛰️🌸"),
    Holiday(month: .sivan, day: 6, desc: "Shavuot I",
            flags: [.chulOnly, .chag, .lightCandlesTzeis], emoji: "⛰️🌸"),
    Holiday(month: .sivan, day: 7, desc: "Shavuot II",
            flags: [.chulOnly, .chag, .yomTovEnds], emoji: "⛰️🌸"),
    Holiday(month: .av, day: 15, desc: "Tu B'Av",
            flags: .minorHoliday, emoji: "❤️"),
    Holiday(month: .elul, day: 1, desc: "Rosh Hashana LaBehemot",
            flags: .minorHoliday, emoji: "🐑"),
    Holiday(month: .elul, day: 29, desc: "Erev Rosh Hashana",
            flags: [.erev, .lightCandles], emoji: "🍏🍯"),
]


/// An Israeli national holiday, with rules for moving it off Friday/Saturday.
private struct ModernHoliday {
    let h: Holiday
    let firstYear: Int
    let chul: Bool
    let friSatMovetoThu: Bool
    let satPostponeToSun: Bool
    let friPostponeToSun: Bool
}


private let staticModernHolidays: [ModernHoliday] = [
    ModernHoliday(h: Holiday(month: .iyyar, day: 28, desc: "Yom Yerushalayim"),
                  firstYear: 5727,
                  chul: true,
                  friSatMovetoThu: false,
                  satPostponeToSun: false, friPostponeToSun: false),
    ModernHoliday(h: Holiday(month: .kislev, day: 6, desc: "Ben-Gurion Day"),
                  firstYear: 5737,
                  chul: false,
                  friSatMovetoThu: false,
                  satPostponeToSun: true, friPostponeToSun: true),
    ModernHoliday(h: Holiday(month: .shvat, day: 30, desc: "Family Day"),
                  firstYear: 5750,
                  chul: false,
                  friSatMovetoThu: false,
                  satPostponeToSun: false, friPostponeToSun: false),
    ModernHoliday(h: Holiday(month: .cheshvan, day: 12, desc: "Yitzhak Rabin Memorial Day"),
                  firstYear: 5758,
                  chul: false,
                  friSatMovetoThu: true,
                  satPostponeToSun: false, friPostponeToSun: false),
    ModernHoliday(h: Holiday(month: .iyyar, day: 10, desc: "Herzl Day"),
                  firstYear: 5764,
                  chul: false,
                  friSatMovetoThu: false,
                  satPostponeToSun: true, friPostponeToSun: false),
    ModernHoliday(h: Holiday(month: .tamuz, day: 29, desc: "Jabotinsky Day"),
                  firstYear: 5765,
                  chul: false,
                  friSatMovetoThu: false,
                  satPostponeToSun: true, friPostponeToSun: false),
    ModernHoliday(h: Holiday(month: .cheshvan, day: 29, desc: "Sigd"),
                  firstYear: 5769,
                  chul: true,
                  friSatMovetoThu: true,
                  satPostponeToSun: false, friPostponeToSun: false),
    ModernHoliday(h: Holiday(month: .nisan, day: 10, desc: "Yom HaAliyah"),
                  firstYear: 5777,
                  chul: true,
                  friSatMovetoThu: false,
                  satPostponeToSun: false, friPostponeToSun: false),
    ModernHoliday(h: Holiday(month: .cheshvan, day: 7, desc: "Yom HaAliyah School Observance"),
                  firstYear: 5777,
                  chul: false,
                  friSatMovetoThu: false,
                  satPostponeToSun: false, friPostponeToSun: false),
    // https://www.gov.il/he/departments/policies/2012_des5234
    ModernHoliday(h: Holiday(month: .tevet, day: 21, desc: "Hebrew Language Day"),
                  firstYear: 5773,
                  chul: false,
                  friSatMovetoThu: true,
                  satPostponeToSun: false, friPostponeToSun: false),
    // https://fs.knesset.gov.il/25/law/25_lsr_14184773.pdf
    // (Published in Sefer HaChukim No. 3567 on 8 Av 5786 / July 22, 2026)
    ModernHoliday(h: Holiday(month: .tishrei, day: 24, desc: "Swords of Iron War Memorial Day"),
                  firstYear: 5786,
                  chul: true,
                  friSatMovetoThu: false,
                  satPostponeToSun: true, friPostponeToSun: false),
]


extension HEvent {
    /// Whether this event is observed in Israel or the Diaspora.
    func isObserved(inIsrael: Bool) -> Bool {
        return !flags.contains(inIsrael ? .chulOnly : .ilOnly)
    }

    /// The holidays of the Hebrew `year` observed in Israel or the Diaspora, in date order.
    ///
    /// - Precondition: `year` is in `1...HDate.maxYear - 1` (the holidays at the
    ///   end of a year depend on the next one).
    public static func holidays(forYear year: Int, inIsrael: Bool) -> [HEvent] {
        return allHolidays(forYear: year).filter { $0.isObserved(inIsrael: inIsrael) }
    }

    /// All holidays of the Hebrew `year`, both Israel-only (``HolidayFlags/ilOnly``)
    /// and Diaspora-only (``HolidayFlags/chulOnly``), in date order.
    ///
    /// - Precondition: `year` is in `1...HDate.maxYear - 1` (the holidays at the
    ///   end of a year depend on the next one).
    public static func allHolidays(forYear year: Int) -> [HEvent] {
        return holidayEvents(year: year)
    }

    /// The holidays on `hdate` observed in Israel or the Diaspora.
    ///
    /// - Precondition: `hdate` is not in ``HDate/maxYear``.
    public static func holidays(on hdate: HDate, inIsrael: Bool) -> [HEvent] {
        return holidays(on: hdate, inIsrael: inIsrael, from: allHolidays(forYear: hdate.year))
    }

    /// The holidays on `hdate` observed in Israel or the Diaspora, from `events`
    /// sorted in date order (e.g. from ``allHolidays(forYear:)``).
    public static func holidays(on hdate: HDate, inIsrael: Bool, from events: [HEvent]) -> [HEvent] {
        return events
            .prefix { $0.hdate <= hdate }
            .filter { $0.hdate == hdate && $0.isObserved(inIsrael: inIsrael) }
    }
}

private func holidayEvents(year: Int) -> [HEvent] {
    // standard holidays that don't shift based on year
    var events = staticHolidays.map {
        HEvent(hdate: HDate(year: year, month: $0.month, day: $0.day), desc: $0.desc, flags: $0.flags, emoji: $0.emoji)
    }
    // variable holidays
    let RH = HDate(year: year, month: .tishrei, day: 1)
    let pesach = HDate(year: year, month: .nisan, day: 15)
    let pesachAbs = pesach.rataDieDay
    events.append(contentsOf: [
        HEvent(hdate: HDate(rataDieDay: rataDieOnOrBefore(.saturday, 7 + RH.rataDieDay)),
               desc: "Shabbat Shuva", flags: .specialShabbat,
               emoji: "🕍"),
        HEvent(hdate: HDate(year: year, month: .tishrei, day: 3 + (RH.dayOfWeek == .thursday ? 1 : 0)),
               desc: "Tzom Gedaliah", flags: .minorFast),
        HEvent(hdate: HDate(rataDieDay: rataDieOnOrBefore(.saturday, pesachAbs - 43)),
               desc: "Shabbat Shekalim", flags: .specialShabbat,
               emoji: "🕍"),
        HEvent(hdate: HDate(rataDieDay: rataDieOnOrBefore(.saturday, pesachAbs - 30)),
               desc: "Shabbat Zachor", flags: .specialShabbat,
               emoji: "🕍"),
        HEvent(hdate: HDate(rataDieDay: pesachAbs - (pesach.dayOfWeek == .tuesday ? 33 : 31)),
               desc: "Ta'anit Esther", flags: .minorFast),
        HEvent(hdate: HDate(rataDieDay: rataDieOnOrBefore(.saturday, pesachAbs - 14) - 7),
               desc: "Shabbat Parah", flags: .specialShabbat,
               emoji: "🕍"),
        HEvent(hdate: HDate(rataDieDay: rataDieOnOrBefore(.saturday, pesachAbs - 14)),
               desc: "Shabbat HaChodesh", flags: .specialShabbat,
               emoji: "🕍"),
        HEvent(hdate: HDate(rataDieDay: rataDieOnOrBefore(.saturday, pesachAbs - 1)),
               desc: "Shabbat HaGadol", flags: .specialShabbat,
               emoji: "🕍"),
        HEvent(hdate: pesach.previous().dayOfWeek == .saturday ?
                HDate(rataDieDay: rataDieOnOrBefore(.thursday, pesachAbs)) :
                HDate(year: year, month: .nisan, day: 14),
               desc: "Ta'anit Bechorot", flags: .minorFast),
        HEvent(hdate: HDate(rataDieDay: rataDieOnOrBefore(
                .saturday,
                HDate(year: year + 1, month: .tishrei, day: 1).rataDieDay - 4)),
               desc: "Leil Selichot", flags: .minorHoliday, emoji: "🕍"),
    ])
    if pesach.dayOfWeek == .sunday {
        events.append(HEvent(hdate: HDate(year: year, month: .adarII, day: 16),
                             desc: "Purim Meshulash", flags: .minorHoliday, emoji: "🎭️"))
    }
    if HDate.isLeapYear(year) {
        events.append(HEvent(hdate: HDate(year: year, month: .adarI, day: 14),
                             desc: "Purim Katan", flags: .minorHoliday, emoji: "🎭️"))
        events.append(HEvent(hdate: HDate(year: year, month: .adarI, day: 15),
                             desc: "Shushan Purim Katan", flags: .minorHoliday, emoji: "🎭️"))
    }
    // chanukah
    for i in 2...6 {
        events.append(
            HEvent(hdate: HDate(year: year, month: .kislev, day: 23 + i),
                   desc: "Chanukah: \(i) Candles",
                   flags: [.minorHoliday, .chanukahCandles],
                   emoji: chanukahEmoji)
            )
    }
    let chanukah7 = HDate.shortKislev(year) ?
        HDate(year: year, month: .tevet, day: 1) :
        HDate(year: year, month: .kislev, day: 30)
    let chanukah8 = chanukah7.next()
    events.append(contentsOf: [
        HEvent(hdate: chanukah7,
               desc: "Chanukah: 7 Candles",
               flags: [.minorHoliday, .chanukahCandles],
               emoji: chanukahEmoji),
        HEvent(hdate: chanukah8,
               desc: "Chanukah: 8 Candles",
               flags: [.minorHoliday, .chanukahCandles],
               emoji: chanukahEmoji),
        HEvent(hdate: chanukah8.next(),
               desc: "Chanukah: 8th Day",
               flags: .minorHoliday,
               emoji: chanukahEmoji),
    ])

    // Tisha BAv and the 3 weeks
    var tamuz17 = HDate(year: year, month: .tamuz, day: 17)
    if tamuz17.dayOfWeek == .saturday {
        tamuz17 = tamuz17.next()
    }
    events.append(HEvent(hdate: tamuz17, desc: "Tzom Tammuz", flags: .minorFast))

    var av9dt = HDate(year: year, month: .av, day: 9)
    var av9title = "Tish'a B'Av"
    if av9dt.dayOfWeek == .saturday {
        av9dt = av9dt.next()
        av9title += " (observed)"
    }
    let av9abs = av9dt.rataDieDay
    events.append(contentsOf: [
        HEvent(hdate: HDate(rataDieDay: rataDieOnOrBefore(.saturday, av9abs)),
               desc: "Shabbat Chazon", flags: .specialShabbat,
               emoji: "🕍"),
        HEvent(hdate: av9dt.previous(), desc: "Erev Tish'a B'Av", flags: [.erev, .majorFast]),
        HEvent(hdate: av9dt, desc: av9title, flags: .majorFast),
        HEvent(hdate: HDate(rataDieDay: rataDieOnOrBefore(.saturday, av9abs + 7)),
               desc: "Shabbat Nachamu", flags: .specialShabbat,
               emoji: "🕍"),
    ])

    // modern holidays
    if year >= 5708 {
        // Yom HaAtzma'ut only celebrated after 1948
        let day: Int
        switch pesach.dayOfWeek {
        case .sunday: day = 2
        case .saturday: day = 3
        case .tuesday where year >= 5764: day = 5
        default: day = 4
        }
        let tmpDate = HDate(year: year, month: .iyyar, day: day)
        events.append(contentsOf: [
            HEvent(hdate: tmpDate, desc: "Yom HaZikaron", flags: .modernHoliday, emoji: "🇮🇱"),
            HEvent(hdate: tmpDate.next(), desc: "Yom HaAtzma'ut", flags: .modernHoliday, emoji: "🇮🇱"),
        ])
    }

    if year >= 5711 {
        // Yom HaShoah first observed in 1951
        var nisan27dt = HDate(year: year, month: .nisan, day: 27)
        /* When the actual date of Yom Hashoah falls on a Friday, the
         * state of Israel observes Yom Hashoah on the preceding
         * Thursday. When it falls on a Sunday, Yom Hashoah is observed
         * on the following Monday.
         * http://www.ushmm.org/remembrance/dor/calendar/
         */
        if nisan27dt.dayOfWeek == .friday {
            nisan27dt = nisan27dt.previous()
        } else if nisan27dt.dayOfWeek == .sunday {
            nisan27dt = nisan27dt.next()
        }
        events.append(HEvent(hdate: nisan27dt, desc: "Yom HaShoah", flags: .modernHoliday))
    }

    for mh in staticModernHolidays where year >= mh.firstYear {
        let h = mh.h
        let flags: HolidayFlags = mh.chul ? .modernHoliday : [.modernHoliday, .ilOnly]
        var hd = HDate(year: year, month: h.month, day: h.day)
        let dow = hd.dayOfWeek
        if mh.friSatMovetoThu && (dow == .friday || dow == .saturday) {
            hd = hd.onOrBefore(dayOfWeek: .thursday)
        } else if mh.friPostponeToSun && dow == .friday {
            hd = hd.next().next()
        } else if mh.satPostponeToSun && dow == .saturday {
            hd = hd.next()
        }
        events.append(HEvent(hdate: hd, desc: h.desc, flags: flags, emoji: "🇮🇱"))
    }

    // Rosh Chodesh
    for i in 1...HDate.monthsInYear(year) {
        let isNisan = i == 1
        // Nisan follows the last Adar of the same Hebrew year.
        let prevMonthNum = isNisan ? HDate.monthsInYear(year) : i - 1
        let prevMonth = HebrewMonth(rawValue: prevMonthNum)!
        let prevMonthNumDays = HDate.daysInMonth(prevMonth, year: year)
        let month = HebrewMonth(rawValue: i)!
        let monthName = HDate(year: year, month: month, day: 1).monthName
        let desc = "Rosh Chodesh \(monthName)"
        if prevMonthNumDays == 30 {
            events.append(HEvent(hdate: HDate(year: year, month: prevMonth, day: 30),
                                 desc: desc, flags: .roshChodesh, emoji: "🌒"))
            events.append(HEvent(hdate: HDate(year: year, month: month, day: 1),
                                 desc: desc, flags: .roshChodesh, emoji: "🌒"))
        } else if month != .tishrei {
            events.append(HEvent(hdate: HDate(year: year, month: month, day: 1),
                                 desc: desc, flags: .roshChodesh, emoji: "🌒"))
        }
    }

    let sedra = Sedra(year: year, inIsrael: false)
    let beshalachHd = sedra.date(ofParsha: 15)!
    events.append(HEvent(hdate: beshalachHd, desc: "Shabbat Shirah", flags: .specialShabbat,
                         emoji: "🕍"))

    // Chag HaBanot falls on the first day of Rosh Chodesh Tevet (same day as Chanukah: 7 Candles)
    events.append(HEvent(hdate: chanukah7, desc: "Chag HaBanot", flags: .minorHoliday))
    events.append(contentsOf: yomKippurKatanEvents(year: year))
    events.append(contentsOf: behabEvents(year: year))
    if let birkatHaChama = birkatHaChamaAbs(year: year) {
        events.append(HEvent(hdate: HDate(rataDieDay: birkatHaChama), desc: "Birkat Hachamah",
                             flags: .minorHoliday, emoji: "☀️"))
    }

    events.sort()
    return events
}

/// Yom Kippur Katan, the minor day of atonement on the day preceding each Rosh Chodesh.
private func yomKippurKatanEvents(year: Int) -> [HEvent] {
    var events: [HEvent] = []
    let numMonths = HDate.monthsInYear(year)
    // start at Iyyar because one may not fast during Nisan
    for i in HebrewMonth.iyyar.rawValue...numMonths {
        let month = HebrewMonth(rawValue: i)!
        let nextMonth = i == numMonths ? HebrewMonth.nisan : HebrewMonth(rawValue: i + 1)!
        // Not observed on the day before Rosh Hashana.
        // Not observed prior to Rosh Chodesh Cheshvan because Yom Kippur has just passed.
        // Not observed before Rosh Chodesh Tevet, because that day is Chanukah.
        if nextMonth == .tishrei || nextMonth == .cheshvan || nextMonth == .tevet {
            continue
        }
        var ykk = HDate(year: year, month: month, day: 29)
        let dow = ykk.dayOfWeek
        if dow == .friday || dow == .saturday {
            ykk = ykk.onOrBefore(dayOfWeek: .thursday)
        }
        let nextMonthName = HDate(year: year, month: nextMonth, day: 1).monthName
        events.append(HEvent(hdate: ykk, desc: "Yom Kippur Katan \(nextMonthName)",
                             flags: [.minorFast, .yomKippurKatan]))
    }
    return events
}

/// Ta'anit BeHaB: the Monday, Thursday, Monday fasts after Pesach and Sukkot.
private func behabEvents(year: Int) -> [HEvent] {
    var events: [HEvent] = []
    for month in [HebrewMonth.cheshvan, .iyyar] {
        let roshChodesh = HDate(year: year, month: month, day: 1).rataDieDay
        var shabbos = rataDieOnOrBefore(.saturday, roshChodesh + 6)
        if shabbos == roshChodesh {
            shabbos += 7
        }
        var fastDays = [2, 5, 9].map { HDate(rataDieDay: shabbos + Int32($0)) }
        if month == .iyyar && fastDays[2].day == 14 {
            fastDays[2] = HDate(year: year, month: .iyyar, day: 17)
        }
        for hd in fastDays {
            events.append(HEvent(hdate: hd, desc: "Ta'anit BeHaB", flags: [.minorFast, .behab]))
        }
    }
    return events
}

/// 28 years of 365.25 days
private let birkatHaChamaCycleDays: Int32 = 10227
private let birkatHaChamaEpochOffset: Int32 = 1373429
private let birkatHaChamaRemainder: Int32 = 172

/// Birkat Hachamah appears only once every 28 years. Although almost always in
/// Nisan, it can occur in Adar II (27 Adar II 5461, 29 Adar II 5993).
private func birkatHaChamaAbs(year: Int) -> Int32? {
    let leap = HDate.isLeapYear(year)
    let baseRd = hebrewToRataDie(year: year, month: leap ? .adarII : .nisan, day: leap ? 20 : 1)
    for day in Int32(0)...40 {
        let abs = baseRd + day
        if (abs + birkatHaChamaEpochOffset) % birkatHaChamaCycleDays == birkatHaChamaRemainder {
            return abs
        }
    }
    return nil
}
