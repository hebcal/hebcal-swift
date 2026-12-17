//
//  hdate.swift
//
//
//  Created by Michael Radwin on 8/17/21.
//

import Foundation

public enum HebrewMonth: Int, CaseIterable, Codable, Sendable {
    case nisan = 1, iyyar, sivan, tamuz, av, elul,
         tishrei, cheshvan, kislev, tevet, shvat, adarI, adarII
}

public enum DayOfWeek: Int, CaseIterable, Codable, Sendable {
    case sunday = 0, monday, tuesday, wednesday, thursday, friday, saturday
}

/// Rata Die (R.D.) day number of the day before 1 Tishrei 1.
private let epoch: Int32 = BenJoffeHebrew.epoch

/// `rataDie` modulo 7 in the range 0...6 (Swift's `%` is negative for negative
/// `rataDie`), which is the day of the week with 0 = Sunday.
func dayOfWeekIndex(_ rataDie: Int32) -> Int {
    let r = Int(rataDie % 7)
    return r < 0 ? r + 7 : r
}

public enum HDateError: Error, Equatable, Sendable {
    /// The date is before 1 Tishrei 1, the first day of the Hebrew calendar.
    case beforeFirstHebrewDate
    /// The date is after 29 Elul ``HDate/maxYear`` (65535, the largest year
    /// stored in 16 bits).
    case afterLastHebrewDate
    /// The day is not between 1 and the number of days in the month.
    case dayOutOfRange
}

/// Traps unless `year` is in `1...maxYear`: dates outside the supported range
/// are programmer errors. Use the `validating` initializers of ``HDate`` to get
/// an ``HDateError`` for untrusted input instead.
@inline(__always)
private func checkYear(_ year: Int, maxYear: Int = HDate.maxYear, function: StaticString = #function) {
    precondition(year >= 1, "\(function): Hebrew year \(year) is before 1 Tishrei 1")
    precondition(year <= maxYear, "\(function): Hebrew year \(year) is after 29 Elul \(HDate.maxYear)")
}

/// Days from the Sunday before the start of the Hebrew calendar to the mean
/// conjunction of Tishrei in the Hebrew `year`, after applying the postponements
/// (dechiyot). Equivalently, the number of days from the day before 1 Tishrei 1
/// to 1 Tishrei of `year`.
///
/// Not cached: the calculation is a handful of 32-bit integer operations, cheaper
/// than any thread-safe cache would be. (A former `[Int: Int64]` dictionary cache
/// was mutated without synchronization and crashed when HDates were created on
/// several threads at once.)
///
/// - Precondition: `year` is in `1...HDate.maxYear + 1`.
func elapsedDays(year: Int) -> Int32 {
    checkYear(year, maxYear: HDate.maxYear + 1)
    return BenJoffeHebrew.yearToRd(Int32(truncatingIfNeeded: year))
}

/// Converts a Hebrew date to a Rata Die day number. `day` may be outside the
/// month; it then counts forward or back from day 1. Adar II in a non-leap year
/// is the month after Adar (Nisan).
///
/// - Precondition: `year` is in `1...HDate.maxYear` and the result is in
///   ``HDate/minRataDieDay``...``HDate/maxRataDieDay``.
func hebrewToRataDie(year: Int, month: HebrewMonth, day: Int) -> Int32 {
    checkYear(year)
    // HebrewMonth numbers Nisan = 1; BenJoffeHebrew numbers Tishrei = 1.
    let raw = month.rawValue
    let civil = raw >= HebrewMonth.tishrei.rawValue
        ? raw - 6
        : raw + (HDate.isLeapYear(year) ? 7 : 6)
    let firstOfMonth = BenJoffeHebrew.toRd(Int32(truncatingIfNeeded: year),
                                          UInt32(truncatingIfNeeded: civil), 1)
    // `day` is added in 64 bits with overflow checking so that no `day` overflows.
    let (sum, overflow) = (Int64(firstOfMonth) - 1).addingReportingOverflow(Int64(day))
    precondition(overflow ? day > 0 : sum >= Int64(HDate.minRataDieDay),
                 "hebrewToRataDie: \(day) \(month) \(year) is before 1 Tishrei 1")
    precondition(!overflow && sum <= Int64(HDate.maxRataDieDay),
                 "hebrewToRataDie: \(day) \(month) \(year) is after 29 Elul \(HDate.maxYear)")
    return Int32(truncatingIfNeeded: sum)
}

/// Rata Die day number of 1 Tishrei of the Hebrew `year`.
func newYear(year: Int) -> Int32 {
    return epoch + elapsedDays(year: year)
}

/// The Rata Die day number of the `dayOfWeek` on or before `rataDie`.
///
/// Applying this to `rataDie + 6` gives the `dayOfWeek` on or after `rataDie`;
/// `rataDie + 3` gives the nearest; `rataDie - 1` the previous; and
/// `rataDie + 7` the following.
///
/// Works in 64 bits, so no `rataDie` can overflow; only within 6 days of
/// `Int32.min`, where the true answer is not representable, does the result wrap.
func rataDieOnOrBefore(_ dayOfWeek: DayOfWeek, _ rataDie: Int32) -> Int32 {
    let days = Int64(rataDie)
    let sinceDayOfWeek = ((days - Int64(dayOfWeek.rawValue)) % 7 + 7) % 7
    return Int32(truncatingIfNeeded: days - sinceDayOfWeek)
}

/// A date in the Hebrew calendar, from 1 Tishrei 1 (``HDate/minRataDieDay``) through
/// 29 Elul ``HDate/maxYear`` (``HDate/maxRataDieDay``).
///
/// The plain initializers treat an invalid date as a programmer error and trap;
/// ``init(validatingYear:month:day:)`` and ``init(validatingRataDieDay:)`` throw an
/// ``HDateError`` instead, for untrusted input.
///
/// A value type: 8 bytes stored inline, with no heap allocation or reference
/// counting. Two `HDate`s for the same day are equal and share an ``id``.
///
/// `HDate` is `Strideable`, so ranges and strides of dates work directly:
///
/// ```swift
/// for hd in start...end { ... }
/// for shabbat in stride(from: first, through: last, by: 7) { ... }
/// ```
public struct HDate: Comparable, Hashable, Codable, Identifiable, Sendable {
    /// Rata Die day number of 1 Tishrei 1, the earliest supported date
    /// (Monday, 7 October 3761 BCE in the proleptic Julian calendar).
    public static let minRataDieDay: Int32 = epoch + 1

    /// The last supported Hebrew year, the largest that fits in the 16 bits
    /// used to store it (about 61,775 CE).
    public static let maxYear: Int = Int(UInt16.max)

    /// Rata Die day number of 29 Elul ``maxYear``, the latest supported date.
    public static let maxRataDieDay: Int32 = 22_563_009

    // Stored compactly, and declared in this order so they pack into 8 bytes.
    private let rd: Int32
    private let storedYear: UInt16
    /// The Hebrew month. Adar in a non-leap year is ``HebrewMonth/adarI``.
    public let month: HebrewMonth
    private let storedDay: UInt8

    /// The Hebrew year, e.g. 5785.
    public var year: Int { Int(storedYear) }
    /// The day of the month, 1...30.
    public var day: Int { Int(storedDay) }

    /// The Rata Die (R.D.) day number: days since 31 December 1 BCE in the
    /// proleptic Gregorian calendar, so 1 January 1 CE is day 1.
    public var rataDieDay: Int32 { rd }

    /// The Rata Die day number, so equal dates have the same identity.
    public var id: Int32 { rd }

    /// Creates a Hebrew date. Adar II in a non-leap year is treated as Adar.
    ///
    /// - Precondition: `year` is in `1...HDate.maxYear` and `day` is a day of the
    ///   month. Use ``init(validatingYear:month:day:)`` to get an error instead.
    public init(year: Int, month: HebrewMonth, day: Int) {
        let month = (month == .adarII && !HDate.isLeapYear(year)) ? HebrewMonth.adarI : month
        precondition(day >= 1 && day <= HDate.daysInMonth(month, year: year),
                     "HDate: day \(day) is not in \(month) \(year)")
        self.rd = hebrewToRataDie(year: year, month: month, day: day)
        self.storedYear = UInt16(truncatingIfNeeded: year)
        self.month = month
        self.storedDay = UInt8(truncatingIfNeeded: day)
    }

    /// Creates a Hebrew date, checking that `year` is in `1...HDate.maxYear` and
    /// that `day` is a day of the month. Adar II in a non-leap year is treated as Adar.
    public init(validatingYear year: Int, month: HebrewMonth, day: Int) throws(HDateError) {
        guard year >= 1 else {
            throw .beforeFirstHebrewDate
        }
        guard year <= HDate.maxYear else {
            throw .afterLastHebrewDate
        }
        let month = (month == .adarII && !HDate.isLeapYear(year)) ? HebrewMonth.adarI : month
        guard day >= 1 && day <= HDate.daysInMonth(month, year: year) else {
            throw .dayOutOfRange
        }
        self.init(year: year, month: month, day: day)
    }

    /// The Hebrew date of the Gregorian day `date` falls on in `calendar`.
    ///
    /// - Precondition: The date is in ``minRataDieDay``...``maxRataDieDay``.
    public init(date: Date, calendar: Calendar = .current) {
        self.init(rataDieDay: gregorianToRataDie(date: date, calendar: calendar))
    }

    /// The Hebrew date of the Rata Die day number `rataDieDay`, checking that it
    /// is in ``minRataDieDay``...``maxRataDieDay``. Takes an `Int64` so that any
    /// value can be checked.
    public init(validatingRataDieDay rataDieDay: Int64) throws(HDateError) {
        guard rataDieDay >= Int64(HDate.minRataDieDay) else {
            throw .beforeFirstHebrewDate
        }
        guard rataDieDay <= Int64(HDate.maxRataDieDay) else {
            throw .afterLastHebrewDate
        }
        self.init(rataDieDay: Int32(truncatingIfNeeded: rataDieDay))
    }

    /// The Hebrew date of the Rata Die day number `rataDieDay`.
    ///
    /// - Precondition: `rataDieDay` is in ``minRataDieDay``...``maxRataDieDay``.
    ///   Use ``init(validatingRataDieDay:)`` to get an error instead.
    public init(rataDieDay: Int32) {
        precondition(rataDieDay >= HDate.minRataDieDay,
                     "HDate: Rata Die day \(rataDieDay) is before 1 Tishrei 1")
        precondition(rataDieDay <= HDate.maxRataDieDay,
                     "HDate: Rata Die day \(rataDieDay) is after 29 Elul \(HDate.maxYear)")
        let (year, len, doy) = BenJoffeHebrew.rdToYearLenDoy(rataDieDay)
        let (civil, day) = BenJoffeHebrew.monthDay(doy: doy, len: len)
        // Civil Tishrei = 1 ... Adar (I) = 6, then in a leap year Adar II = 7.
        let month: HebrewMonth
        switch civil {
        case 1...5: month = HebrewMonth(rawValue: Int(civil) + 6) ?? .tishrei
        case 6: month = .adarI
        case 7 where len > 355: month = .adarII
        default: month = HebrewMonth(rawValue: Int(civil) - (len > 355 ? 7 : 6)) ?? .elul
        }
        self.rd = rataDieDay
        self.storedYear = UInt16(truncatingIfNeeded: year)
        self.month = month
        self.storedDay = UInt8(truncatingIfNeeded: day)
    }

    // MARK: Comparable, Hashable

    public static func < (lhs: HDate, rhs: HDate) -> Bool {
        return lhs.rd < rhs.rd
    }

    public static func == (lhs: HDate, rhs: HDate) -> Bool {
        return lhs.rd == rhs.rd
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(rd)
    }

    // MARK: Codable

    // The JSON keys are unchanged from earlier versions of this library.
    private enum CodingKeys: String, CodingKey {
        case year = "yy", month = "mm", day = "dd", rataDieDay = "absdate"
    }

    /// Decodes `yy`, `mm` and `dd`. Any encoded `absdate` is ignored and recomputed.
    /// Throws `DecodingError.dataCorrupted` for a date that
    /// ``init(validatingYear:month:day:)`` rejects.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let year = try container.decode(Int.self, forKey: .year)
        let month = try container.decode(HebrewMonth.self, forKey: .month)
        let day = try container.decode(Int.self, forKey: .day)
        do {
            try self.init(validatingYear: year, month: month, day: day)
        } catch {
            throw DecodingError.dataCorruptedError(
                forKey: .year, in: container,
                debugDescription: "Invalid HDate \(day) \(month) \(year): \(error)")
        }
    }

    /// Encodes `absdate` too, so payloads stay readable by older versions of this library.
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(year, forKey: .year)
        try container.encode(month, forKey: .month)
        try container.encode(day, forKey: .day)
        try container.encode(rd, forKey: .rataDieDay)
    }

    // MARK: Conversions

    /// This date as a `Date` at midnight in `calendar`.
    public func date(in calendar: Calendar = .current) -> Date {
        return rataDieToGregorian(rd, calendar: calendar)
    }

    /// The day of the week of this date.
    public var dayOfWeek: DayOfWeek {
        return DayOfWeek(rawValue: dayOfWeekIndex(rd))!
    }

    // MARK: Navigation
    //
    // Each traps if the result would be outside ``minRataDieDay``...``maxRataDieDay``.

    /// The next Hebrew date.
    public func next() -> HDate {
        return HDate(rataDieDay: rd + 1)
    }

    /// The previous Hebrew date.
    public func previous() -> HDate {
        return HDate(rataDieDay: rd - 1)
    }

    /// The `dayOfWeek` strictly before this date.
    public func before(dayOfWeek: DayOfWeek) -> HDate {
        return HDate(rataDieDay: rataDieOnOrBefore(dayOfWeek, rd - 1))
    }

    /// The `dayOfWeek` on or before this date.
    public func onOrBefore(dayOfWeek: DayOfWeek) -> HDate {
        return HDate(rataDieDay: rataDieOnOrBefore(dayOfWeek, rd))
    }

    /// The `dayOfWeek` nearest to this date.
    public func nearest(dayOfWeek: DayOfWeek) -> HDate {
        return HDate(rataDieDay: rataDieOnOrBefore(dayOfWeek, rd + 3))
    }

    /// The `dayOfWeek` on or after this date.
    public func onOrAfter(dayOfWeek: DayOfWeek) -> HDate {
        return HDate(rataDieDay: rataDieOnOrBefore(dayOfWeek, rd + 6))
    }

    /// The `dayOfWeek` strictly after this date.
    public func after(dayOfWeek: DayOfWeek) -> HDate {
        return HDate(rataDieDay: rataDieOnOrBefore(dayOfWeek, rd + 7))
    }

    /// The untranslated month name, e.g. "Sh'vat" or "Adar I".
    public var monthName: String {
        switch month {
        case .nisan: return "Nisan"
        case .iyyar: return "Iyyar"
        case .sivan: return "Sivan"
        case .tamuz: return "Tamuz"
        case .av: return "Av"
        case .elul: return "Elul"
        case .tishrei: return "Tishrei"
        case .cheshvan: return "Cheshvan"
        case .kislev: return "Kislev"
        case .tevet: return "Tevet"
        case .shvat: return "Sh'vat"
        case .adarI: return HDate.isLeapYear(year) ? "Adar I" : "Adar"
        case .adarII: return "Adar II"
        }
    }
}

// MARK: Strideable

extension HDate: Strideable {
    /// The number of days from this date to `other`.
    public func distance(to other: HDate) -> Int {
        return Int(other.rd) - Int(rd)
    }

    /// The date `days` days later (or earlier, if negative).
    ///
    /// - Precondition: The result is in ``minRataDieDay``...``maxRataDieDay``.
    public func advanced(by days: Int) -> HDate {
        let (target, overflow) = Int(rd).addingReportingOverflow(days)
        precondition(!overflow && target >= Int(HDate.minRataDieDay),
                     "HDate: \(self) + \(days) days is before 1 Tishrei 1")
        precondition(target <= Int(HDate.maxRataDieDay),
                     "HDate: \(self) + \(days) days is after 29 Elul \(HDate.maxYear)")
        return HDate(rataDieDay: Int32(target))
    }
}

extension HDate: CustomStringConvertible {
    /// The date in English, e.g. "29 Tevet 5771".
    public var description: String {
        return "\(day) \(monthName) \(year)"
    }
}

// MARK: Calendar arithmetic

extension HDate {
    /// Whether the Hebrew `year` is a leap year (has 13 months).
    public static func isLeapYear(_ year: Int) -> Bool {
        return (1 + year * 7) % 19 < 7
    }

    /// Number of months in the Hebrew `year`: 12, or 13 in a leap year.
    public static func monthsInYear(_ year: Int) -> Int {
        return isLeapYear(year) ? 13 : 12
    }

    /// Number of days in the Hebrew `year`.
    ///
    /// - Precondition: `year` is in `1...maxYear`.
    public static func daysInYear(_ year: Int) -> Int {
        checkYear(year)
        return Int(BenJoffeHebrew.yearSize(Int32(truncatingIfNeeded: year)))
    }

    /// Whether Cheshvan has 30 days in the Hebrew `year`.
    ///
    /// - Precondition: `year` is in `1...maxYear`.
    public static func longCheshvan(_ year: Int) -> Bool {
        return daysInYear(year) % 10 == 5
    }

    /// Whether Kislev has 29 days in the Hebrew `year`.
    ///
    /// - Precondition: `year` is in `1...maxYear`.
    public static func shortKislev(_ year: Int) -> Bool {
        return daysInYear(year) % 10 == 3
    }

    /// Number of days (29 or 30) in the Hebrew `month` of `year`.
    ///
    /// - Precondition: `year` is in `1...maxYear`.
    public static func daysInMonth(_ month: HebrewMonth, year: Int) -> Int {
        checkYear(year)
        switch month {
        case .iyyar, .tamuz, .elul, .tevet, .adarII:
            return 29
        case .adarI:
            return isLeapYear(year) ? 30 : 29
        case .cheshvan:
            return longCheshvan(year) ? 30 : 29
        case .kislev:
            return shortKislev(year) ? 29 : 30
        default:
            return 30
        }
    }
}
