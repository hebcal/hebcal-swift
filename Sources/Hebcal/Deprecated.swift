//
//  Deprecated.swift
//
//  Names from earlier versions of this library, kept for one release so that
//  existing code compiles with a deprecation warning and an Xcode fix-it.
//

import Foundation

// MARK: Enum cases and flags

extension HebrewMonth {
    @available(*, deprecated, renamed: "nisan") public static var NISAN: HebrewMonth { .nisan }
    @available(*, deprecated, renamed: "iyyar") public static var IYYAR: HebrewMonth { .iyyar }
    @available(*, deprecated, renamed: "sivan") public static var SIVAN: HebrewMonth { .sivan }
    @available(*, deprecated, renamed: "tamuz") public static var TAMUZ: HebrewMonth { .tamuz }
    @available(*, deprecated, renamed: "av") public static var AV: HebrewMonth { .av }
    @available(*, deprecated, renamed: "elul") public static var ELUL: HebrewMonth { .elul }
    @available(*, deprecated, renamed: "tishrei") public static var TISHREI: HebrewMonth { .tishrei }
    @available(*, deprecated, renamed: "cheshvan") public static var CHESHVAN: HebrewMonth { .cheshvan }
    @available(*, deprecated, renamed: "kislev") public static var KISLEV: HebrewMonth { .kislev }
    @available(*, deprecated, renamed: "tevet") public static var TEVET: HebrewMonth { .tevet }
    @available(*, deprecated, renamed: "shvat") public static var SHVAT: HebrewMonth { .shvat }
    @available(*, deprecated, renamed: "adarI") public static var ADAR_I: HebrewMonth { .adarI }
    @available(*, deprecated, renamed: "adarII") public static var ADAR_II: HebrewMonth { .adarII }
}

extension DayOfWeek {
    @available(*, deprecated, renamed: "sunday") public static var SUN: DayOfWeek { .sunday }
    @available(*, deprecated, renamed: "monday") public static var MON: DayOfWeek { .monday }
    @available(*, deprecated, renamed: "tuesday") public static var TUE: DayOfWeek { .tuesday }
    @available(*, deprecated, renamed: "wednesday") public static var WED: DayOfWeek { .wednesday }
    @available(*, deprecated, renamed: "thursday") public static var THU: DayOfWeek { .thursday }
    @available(*, deprecated, renamed: "friday") public static var FRI: DayOfWeek { .friday }
    @available(*, deprecated, renamed: "saturday") public static var SAT: DayOfWeek { .saturday }
}

extension HolidayFlags {
    @available(*, deprecated, message: "Use [] for no flags")
    public static var NONE: HolidayFlags { [] }
    @available(*, deprecated, renamed: "chag") public static var CHAG: HolidayFlags { .chag }
    @available(*, deprecated, renamed: "lightCandles") public static var LIGHT_CANDLES: HolidayFlags { .lightCandles }
    @available(*, deprecated, renamed: "yomTovEnds") public static var YOM_TOV_ENDS: HolidayFlags { .yomTovEnds }
    @available(*, deprecated, renamed: "chulOnly") public static var CHUL_ONLY: HolidayFlags { .chulOnly }
    @available(*, deprecated, renamed: "ilOnly") public static var IL_ONLY: HolidayFlags { .ilOnly }
    @available(*, deprecated, renamed: "lightCandlesTzeis")
    public static var LIGHT_CANDLES_TZEIS: HolidayFlags { .lightCandlesTzeis }
    @available(*, deprecated, renamed: "chanukahCandles")
    public static var CHANUKAH_CANDLES: HolidayFlags { .chanukahCandles }
    @available(*, deprecated, renamed: "roshChodesh") public static var ROSH_CHODESH: HolidayFlags { .roshChodesh }
    @available(*, deprecated, renamed: "minorFast") public static var MINOR_FAST: HolidayFlags { .minorFast }
    @available(*, deprecated, renamed: "specialShabbat")
    public static var SPECIAL_SHABBAT: HolidayFlags { .specialShabbat }
    @available(*, deprecated, renamed: "parshaHashavua")
    public static var PARSHA_HASHAVUA: HolidayFlags { .parshaHashavua }
    @available(*, deprecated, renamed: "dafYomi") public static var DAF_YOMI: HolidayFlags { .dafYomi }
    @available(*, deprecated, renamed: "omerCount") public static var OMER_COUNT: HolidayFlags { .omerCount }
    @available(*, deprecated, renamed: "modernHoliday") public static var MODERN_HOLIDAY: HolidayFlags { .modernHoliday }
    @available(*, deprecated, renamed: "majorFast") public static var MAJOR_FAST: HolidayFlags { .majorFast }
    @available(*, deprecated, renamed: "shabbatMevarchim")
    public static var SHABBAT_MEVARCHIM: HolidayFlags { .shabbatMevarchim }
    @available(*, deprecated, renamed: "molad") public static var MOLAD: HolidayFlags { .molad }
    @available(*, deprecated, renamed: "userEvent") public static var USER_EVENT: HolidayFlags { .userEvent }
    @available(*, deprecated, renamed: "hebrewDate") public static var HEBREW_DATE: HolidayFlags { .hebrewDate }
    @available(*, deprecated, renamed: "minorHoliday") public static var MINOR_HOLIDAY: HolidayFlags { .minorHoliday }
    @available(*, deprecated, renamed: "erev") public static var EREV: HolidayFlags { .erev }
    @available(*, deprecated, renamed: "cholHamoed") public static var CHOL_HAMOED: HolidayFlags { .cholHamoed }
    @available(*, deprecated, renamed: "yomKippurKatan")
    public static var YOM_KIPPUR_KATAN: HolidayFlags { .yomKippurKatan }
    @available(*, deprecated, renamed: "behab") public static var BEHAB: HolidayFlags { .behab }
}

@available(*, deprecated, renamed: "TranslationLanguage")
public typealias TranslationLang = TranslationLanguage

@available(*, deprecated, renamed: "OmerLanguage")
public typealias OmerLang = OmerLanguage

// MARK: HDate

extension HDate {
    @available(*, deprecated, renamed: "minRataDieDay")
    public static var minAbsDate: Int32 { minRataDieDay }
    @available(*, deprecated, renamed: "maxRataDieDay")
    public static var maxAbsDate: Int32 { maxRataDieDay }

    @available(*, deprecated, renamed: "year") public var yy: Int { year }
    @available(*, deprecated, renamed: "month") public var mm: HebrewMonth { month }
    @available(*, deprecated, renamed: "day") public var dd: Int { day }

    @available(*, deprecated, renamed: "init(year:month:day:)")
    public init(yy: Int, mm: HebrewMonth, dd: Int) {
        self.init(year: yy, month: mm, day: dd)
    }

    @available(*, deprecated, renamed: "init(validatingYear:month:day:)")
    public init(validatingYY yy: Int, mm: HebrewMonth, dd: Int) throws(HDateError) {
        try self.init(validatingYear: yy, month: mm, day: dd)
    }

    @available(*, deprecated, renamed: "init(rataDieDay:)")
    public init(absdate: Int32) {
        self.init(rataDieDay: absdate)
    }

    @available(*, deprecated, renamed: "init(validatingRataDieDay:)")
    public init(validatingAbsdate absdate: Int64) throws(HDateError) {
        try self.init(validatingRataDieDay: absdate)
    }

    @available(*, deprecated, renamed: "rataDieDay")
    public func abs() -> Int32 { rataDieDay }

    @available(*, deprecated, renamed: "date(in:)")
    public func greg() -> Date { date() }

    @available(*, deprecated, renamed: "dayOfWeek")
    public func dow() -> DayOfWeek { dayOfWeek }

    @available(*, deprecated, renamed: "previous()")
    public func prev() -> HDate { previous() }

    @available(*, deprecated, renamed: "render(language:)")
    public func render(lang: TranslationLanguage?) -> String { render(language: lang ?? .en) }
}

// MARK: Calendar functions

@available(*, deprecated, renamed: "HDate.isLeapYear(_:)")
public func isLeapYear(year: Int) -> Bool { HDate.isLeapYear(year) }

@available(*, deprecated, renamed: "HDate.monthsInYear(_:)")
public func monthsInYear(year: Int) -> Int { HDate.monthsInYear(year) }

@available(*, deprecated, renamed: "HDate.daysInYear(_:)")
public func daysInYear(year: Int) -> Int { HDate.daysInYear(year) }

@available(*, deprecated, renamed: "HDate.longCheshvan(_:)")
public func longCheshvan(year: Int) -> Bool { HDate.longCheshvan(year) }

@available(*, deprecated, renamed: "HDate.shortKislev(_:)")
public func shortKislev(year: Int) -> Bool { HDate.shortKislev(year) }

@available(*, deprecated, renamed: "HDate.daysInMonth(_:year:)")
public func daysInMonth(month: HebrewMonth, year: Int) -> Int { HDate.daysInMonth(month, year: year) }

@available(*, deprecated, message: "Use HDate(year:month:day:).rataDieDay")
public func hebrew2abs(year: Int, month: HebrewMonth, day: Int) -> Int32 {
    hebrewToRataDie(year: year, month: month, day: day)
}

@available(*, deprecated, message: "Use HDate.onOrBefore(dayOfWeek:) and friends")
public func dayOnOrBefore(dayOfWeek: DayOfWeek, absdate: Int32) -> Int32 {
    rataDieOnOrBefore(dayOfWeek, absdate)
}

@available(*, deprecated, message: "Use HDate(date:).rataDieDay")
public func greg2abs(date: Date) -> Int32 { gregorianToRataDie(date: date) }

@available(*, deprecated, message: "Use HDate(date:calendar:).rataDieDay")
public func greg2abs(date: Date, calendar: Calendar) -> Int32 {
    gregorianToRataDie(date: date, calendar: calendar)
}

@available(*, deprecated, message: "Use HDate(rataDieDay:).date(in:)")
public func abs2greg(absdate: Int32, calendar: Calendar) -> Date {
    rataDieToGregorian(absdate, calendar: calendar)
}

@available(*, deprecated, renamed: "hebrewNumeral(_:)")
public func hebnumToString(number: Int) -> String { hebrewNumeral(number) }

@available(*, deprecated, renamed: "lookupTranslation(_:language:)")
public func lookupTranslation(str: String, lang: TranslationLanguage) -> String {
    lookupTranslation(str, language: lang)
}

@available(*, deprecated, message: "Use Bundle.main.localizedString(forKey:value:table:)")
public func lookupTranslation2(str: String) -> String {
    Bundle.main.localizedString(forKey: str, value: nil, table: nil)
}

// MARK: Holidays

@available(*, deprecated, renamed: "HEvent.holidays(forYear:inIsrael:)")
public func getHolidaysForYear(year: Int, il: Bool) -> [HEvent] {
    HEvent.holidays(forYear: year, inIsrael: il)
}

@available(*, deprecated, renamed: "HEvent.allHolidays(forYear:)")
public func getAllHolidaysForYear(year: Int) -> [HEvent] {
    HEvent.allHolidays(forYear: year)
}

@available(*, deprecated, renamed: "HEvent.holidays(on:inIsrael:)")
public func getHolidaysOnDate(hdate: HDate, il: Bool) -> [HEvent] {
    HEvent.holidays(on: hdate, inIsrael: il)
}

@available(*, deprecated, renamed: "HEvent.holidays(on:inIsrael:from:)")
public func getHolidaysOnDate(events: [HEvent], hdate: HDate, il: Bool) -> [HEvent] {
    HEvent.holidays(on: hdate, inIsrael: il, from: events)
}

extension HEvent {
    @available(*, deprecated, message: "Pass [] instead of nil for no flags")
    public init(hdate: HDate, desc: String, flags: HolidayFlags?, emoji: String? = nil) {
        self.init(hdate: hdate, desc: desc, flags: flags ?? [], emoji: emoji)
    }

    @available(*, deprecated, renamed: "render(language:)")
    public func render(lang: TranslationLanguage?) -> String { render(language: lang ?? .en) }

    @available(*, deprecated, renamed: "renderBrief(language:)")
    public func renderBrief(lang: TranslationLanguage?) -> String { renderBrief(language: lang ?? .en) }
}

// MARK: Sedra

@available(*, deprecated, renamed: "Sedra.parshiot")
public var parshiot: [String] { Sedra.parshiot }

extension Sedra {
    @available(*, deprecated, renamed: "init(year:inIsrael:)")
    public init(year: Int, il: Bool) {
        self.init(year: year, inIsrael: il)
    }

    @available(*, deprecated, renamed: "parsha(on:language:)")
    public func lookup(hdate: HDate, lang: TranslationLanguage) -> String? {
        parsha(on: hdate, language: lang)
    }

    @available(*, deprecated, message: "Use parsha(on: HDate(rataDieDay:), language:)")
    public func lookup(absdate: Int32, lang: TranslationLanguage) -> String? {
        parsha(onRataDie: absdate, language: lang)
    }

    @available(*, deprecated, renamed: "date(ofParsha:)")
    public func find(_ parsha: Int) -> HDate? { date(ofParsha: parsha) }
}

// MARK: Zmanim

extension Zmanim {
    @available(*, deprecated, renamed: "candleLighting(on:latitude:longitude:timeZone:minutesBeforeSunset:)")
    public static func getCandleLightingTime(for date: Date, latitude: Double, longitude: Double,
                                             timeZone: TimeZone, minutesBeforeSunset: Int = 18) -> Date? {
        candleLighting(on: date, latitude: latitude, longitude: longitude, timeZone: timeZone,
                       minutesBeforeSunset: minutesBeforeSunset)
    }

    @available(*, deprecated, renamed: "havdalah(on:latitude:longitude:timeZone:opinion:)")
    public static func getHavdalahTime(for date: Date, latitude: Double, longitude: Double,
                                       timeZone: TimeZone, opinion: HavdalahOpinion) -> Date? {
        havdalah(on: date, latitude: latitude, longitude: longitude, timeZone: timeZone, opinion: opinion)
    }

    @available(*, deprecated, renamed: "sunset(on:latitude:longitude:timeZone:)")
    public static func getSunset(for date: Date, latitude: Double, longitude: Double,
                                 timeZone: TimeZone) -> Date? {
        sunset(on: date, latitude: latitude, longitude: longitude, timeZone: timeZone)
    }

    @available(*, deprecated, renamed: "beinHashmashos(on:latitude:longitude:timeZone:)")
    public static func getBeinHaShmashosTime(for date: Date, latitude: Double, longitude: Double,
                                             timeZone: TimeZone) -> Date? {
        beinHashmashos(on: date, latitude: latitude, longitude: longitude, timeZone: timeZone)
    }
}

// MARK: Learning schedules

@available(*, deprecated, renamed: "Daf(date:)")
public func dafYomi(date: Date) throws -> Daf { try Daf(date: date) }

extension Mishna {
    @available(*, deprecated, renamed: "chapter") public var chap: Int { chapter }
    @available(*, deprecated, renamed: "mishna") public var verse: Int { mishna }

    @available(*, deprecated, renamed: "init(tractate:chapter:mishna:)")
    public init(tractate: String, chap: Int, verse: Int) {
        self.init(tractate: tractate, chapter: chap, mishna: verse)
    }
}

extension MishnaYomiIndex {
    @available(*, deprecated, renamed: "mishnaYomi(on:)")
    public func lookup(date: Date) throws(MishnaYomiError) -> (Mishna, Mishna) {
        let pair = try mishnaYomi(on: date)
        return (pair.first, pair.last)
    }
}

@available(*, deprecated, message: "Use MishnaYomi's description")
public func formatMishnaYomi(pair: (Mishna, Mishna)) -> String {
    MishnaYomi(first: pair.0, last: pair.1).description
}

// MARK: Omer

extension OmerEvent {
    @available(*, deprecated, renamed: "sefira(language:)")
    public func sefira(lang: OmerLanguage) -> String { sefira(language: lang) }

    @available(*, deprecated, renamed: "render(language:)")
    public func render(lang: TranslationLanguage?) -> String { render(language: lang ?? .en) }

    @available(*, deprecated, renamed: "renderBrief(language:)")
    public func renderBrief(lang: TranslationLanguage?) -> String { renderBrief(language: lang ?? .en) }

    @available(*, deprecated, renamed: "todayIs(language:)")
    public func getTodayIs(lang: TranslationLanguage?) -> String { todayIs(language: lang ?? .en) }

    @available(*, deprecated, renamed: "emoji") public func getEmoji() -> String { emoji }
    @available(*, deprecated, renamed: "weeks") public func getWeeks() -> Int { weeks }
    @available(*, deprecated, renamed: "daysWithinWeeks") public func getDaysWithinWeeks() -> Int { daysWithinWeeks }
    @available(*, deprecated, renamed: "lamnatzeachWord") public func getLamnatzeachWord() -> String { lamnatzeachWord }
    @available(*, deprecated, renamed: "lamnatzeachLetter")
    public func getLamnatzeachLetter() -> String { lamnatzeachLetter }
    @available(*, deprecated, renamed: "anaBekoachWord") public func getAnaBekoachWord() -> String { anaBekoachWord }

    @available(*, deprecated, message: "Use HEvent(_:)")
    public func toHEvent() -> HEvent { HEvent(self) }
}
