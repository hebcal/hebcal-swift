//
//  hdate.swift
//
//
//  Created by Michael Radwin on 8/17/21.
//

import Foundation

public enum HebrewMonth: Int, CaseIterable, Codable, Sendable {
    case NISAN = 1, IYYAR, SIVAN, TAMUZ, AV, ELUL,
         TISHREI, CHESHVAN, KISLEV, TEVET, SHVAT, ADAR_I, ADAR_II
}

public enum DayOfWeek: Int, CaseIterable, Codable, Sendable {
    case SUN = 0, MON, TUE, WED, THU, FRI, SAT
}

/// Absolute (R.D.) day number of the day before 1 Tishrei 1.
private let epoch: Int32 = BenJoffeHebrew.epoch

/// `absdate` modulo 7 in the range 0...6 (Swift's `%` is negative for negative
/// `absdate`), which is the day of the week with 0 = Sunday.
func dayOfWeekIndex(_ absdate: Int32) -> Int {
    let r = Int(absdate % 7)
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

/// Checks that `year` is in `1...maxYear`. A year before 1 is a programmer
/// error and traps; a year after `maxYear` throws.
@inline(__always)
private func validateYear(_ year: Int, maxYear: Int = HDate.maxYear,
                          function: StaticString = #function) throws(HDateError) {
    precondition(year >= 1, "\(function): Hebrew year \(year) is before 1 Tishrei 1")
    guard year <= maxYear else {
        throw .afterLastHebrewDate
    }
}

/// Whether the Hebrew `year` is a leap year (has 13 months).
public func isLeapYear(year: Int) -> Bool {
    return (1 + year * 7) % 19 < 7
}

/// Number of months in the Hebrew `year`: 12, or 13 in a leap year.
public func monthsInYear(year: Int) -> Int {
    return isLeapYear(year: year) ? 13 : 12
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
/// - Precondition: `year` is at least 1.
/// - Throws: ``HDateError/afterLastHebrewDate`` if `year` is after `HDate.maxYear + 1`.
func elapsedDays(year: Int) throws(HDateError) -> Int32 {
    try validateYear(year, maxYear: HDate.maxYear + 1)
    return BenJoffeHebrew.yearToRd(Int32(truncatingIfNeeded: year))
}

/// Number of days in the Hebrew `year`.
///
/// - Precondition: `year` is at least 1.
/// - Throws: ``HDateError/afterLastHebrewDate`` if `year` is after ``HDate/maxYear``.
public func daysInYear(year: Int) throws(HDateError) -> Int {
    try validateYear(year)
    return Int(BenJoffeHebrew.yearSize(Int32(truncatingIfNeeded: year)))
}

/// Whether Cheshvan has 30 days in the Hebrew `year`.
///
/// - Precondition: `year` is at least 1.
/// - Throws: ``HDateError/afterLastHebrewDate`` if `year` is after ``HDate/maxYear``.
public func longCheshvan(year: Int) throws(HDateError) -> Bool {
    return try daysInYear(year: year) % 10 == 5
}

/// Whether Kislev has 29 days in the Hebrew `year`.
///
/// - Precondition: `year` is at least 1.
/// - Throws: ``HDateError/afterLastHebrewDate`` if `year` is after ``HDate/maxYear``.
public func shortKislev(year: Int) throws(HDateError) -> Bool {
    return try daysInYear(year: year) % 10 == 3
}

/// Number of days (29 or 30) in the Hebrew `month` of `year`.
///
/// - Precondition: `year` is at least 1.
/// - Throws: ``HDateError/afterLastHebrewDate`` if `year` is after ``HDate/maxYear``.
public func daysInMonth(month: HebrewMonth, year: Int) throws(HDateError) -> Int {
    try validateYear(year)
    switch month {
    case .IYYAR, .TAMUZ, .ELUL, .TEVET, .ADAR_II:
        return 29
    case .ADAR_I:
        return isLeapYear(year: year) ? 30 : 29
    case .CHESHVAN:
        return try longCheshvan(year: year) ? 30 : 29
    case .KISLEV:
        return try shortKislev(year: year) ? 29 : 30
    default:
        return 30
    }
}

/// Converts a Hebrew date to an absolute (R.D.) day number. `day` may be outside
/// the month; it then counts forward or back from day 1. Adar II in a non-leap
/// year is the month after Adar (Nisan).
///
/// - Precondition: `year` is at least 1 and the result is not before 1 Tishrei 1
///   (``HDate/minAbsDate``).
/// - Throws: ``HDateError/afterLastHebrewDate`` if `year` is after ``HDate/maxYear``,
///   and ``HDateError/dayOutOfRange`` if `day` is so far past the month that the
///   result would not fit in an `Int32`.
public func hebrew2abs(year: Int, month: HebrewMonth, day: Int) throws(HDateError) -> Int32 {
    try validateYear(year)
    // HebrewMonth numbers Nisan = 1; BenJoffeHebrew numbers Tishrei = 1.
    let raw = month.rawValue
    let civil = raw >= HebrewMonth.TISHREI.rawValue
        ? raw - 6
        : raw + (isLeapYear(year: year) ? 7 : 6)
    let firstOfMonth = BenJoffeHebrew.toRd(Int32(truncatingIfNeeded: year),
                                          UInt32(truncatingIfNeeded: civil), 1)
    // `day` is added in 64 bits with overflow checking so that any `day` is accepted.
    let (sum, overflow) = (Int64(firstOfMonth) - 1).addingReportingOverflow(Int64(day))
    precondition(overflow ? day > 0 : sum >= Int64(HDate.minAbsDate),
                 "hebrew2abs: \(day) \(month) \(year) is before 1 Tishrei 1")
    guard !overflow, let rd = Int32(exactly: sum) else {
        throw .dayOutOfRange
    }
    return rd
}

/// Absolute (R.D.) day number of 1 Tishrei of the Hebrew `year`.
func newYear(year: Int) throws(HDateError) -> Int32 {
    return try epoch + elapsedDays(year: year)
}

/// A date in the Hebrew calendar, from 1 Tishrei 1 (``HDate/minAbsDate``) through
/// 29 Elul ``HDate/maxYear`` (``HDate/maxAbsDate``).
///
/// Immutable, so instances can be shared freely across threads.
public final class HDate: Comparable, Hashable, Codable, Identifiable, Sendable {
    /// Absolute (R.D.) day number of 1 Tishrei 1, the earliest supported date
    /// (Monday, 7 October 3761 BCE in the proleptic Julian calendar).
    public static let minAbsDate: Int32 = epoch + 1

    /// The last supported Hebrew year, the largest that fits in the 16 bits
    /// used to store it (about 61,775 CE).
    public static let maxYear: Int = Int(UInt16.max)

    /// Absolute (R.D.) day number of 29 Elul ``maxYear``, the latest supported date.
    public static let maxAbsDate: Int32 = 22_563_009

    // Stored compactly, and declared in this order so they pack into 8 bytes,
    // which keeps each instance in the smallest heap allocation size class.
    private let rd: Int32
    private let year: UInt16
    public let mm: HebrewMonth
    private let day: UInt8

    public var yy: Int { Int(year) }
    public var dd: Int { Int(day) }

    /// Creates a Hebrew date. Adar II in a non-leap year is treated as Adar.
    ///
    /// - Throws: ``HDateError/beforeFirstHebrewDate`` if `yy` is less than 1,
    ///   ``HDateError/afterLastHebrewDate`` if it is more than ``maxYear``, and
    ///   ``HDateError/dayOutOfRange`` if `dd` is not a day of the month.
    public init(yy: Int, mm: HebrewMonth, dd: Int) throws(HDateError) {
        // Checked here, because the calendar functions trap on a year before 1.
        guard yy >= 1 else {
            throw .beforeFirstHebrewDate
        }
        let month = (mm == .ADAR_II && !isLeapYear(year: yy)) ? HebrewMonth.ADAR_I : mm
        let monthLength = try daysInMonth(month: month, year: yy)
        guard dd >= 1 && dd <= monthLength else {
            throw .dayOutOfRange
        }
        self.rd = try hebrew2abs(year: yy, month: month, day: dd)
        self.year = UInt16(truncatingIfNeeded: yy)
        self.mm = month
        self.day = UInt8(truncatingIfNeeded: dd)
    }

    /// Same as ``init(yy:mm:dd:)``, which now validates its arguments too.
    @available(*, deprecated, renamed: "init(yy:mm:dd:)")
    public convenience init(validatingYY yy: Int, mm: HebrewMonth, dd: Int) throws(HDateError) {
        try self.init(yy: yy, mm: mm, dd: dd)
    }

    /// The Hebrew date of the Gregorian day `date` falls on in `calendar`.
    ///
    /// - Throws: ``HDateError`` if the date is outside ``minAbsDate``...``maxAbsDate``,
    ///   including a date too far out for `calendar` to break into components.
    public convenience init(date: Date, calendar: Calendar) throws(HDateError) {
        let absdate: Int64
        do {
            absdate = try greg2absWide(date: date, calendar: calendar)
        } catch {
            throw date.timeIntervalSinceReferenceDate < 0 ? .beforeFirstHebrewDate : .afterLastHebrewDate
        }
        try self.init(absdate: HDate.checkedAbsDate(absdate))
    }

    /// Same as ``init(absdate:)``, which now validates its argument too. Takes an
    /// `Int64` for source compatibility with earlier versions.
    @available(*, deprecated, renamed: "init(absdate:)")
    public convenience init(validatingAbsdate absdate: Int64) throws(HDateError) {
        try self.init(absdate: HDate.checkedAbsDate(absdate))
    }

    /// `absdate` as an `Int32`, or the error for its side of the range.
    private static func checkedAbsDate(_ absdate: Int64) throws(HDateError) -> Int32 {
        guard let rd = Int32(exactly: absdate) else {
            throw absdate < 0 ? .beforeFirstHebrewDate : .afterLastHebrewDate
        }
        return rd
    }

    /// The Hebrew date of the absolute (R.D.) day number `absdate`.
    ///
    /// - Throws: ``HDateError/beforeFirstHebrewDate`` if `absdate` is less than
    ///   ``minAbsDate`` and ``HDateError/afterLastHebrewDate`` if it is more than
    ///   ``maxAbsDate``.
    public init(absdate: Int32) throws(HDateError) {
        guard absdate >= HDate.minAbsDate else {
            throw .beforeFirstHebrewDate
        }
        guard absdate <= HDate.maxAbsDate else {
            throw .afterLastHebrewDate
        }
        let (year, len, doy) = BenJoffeHebrew.rdToYearLenDoy(absdate)
        let (civil, day) = BenJoffeHebrew.monthDay(doy: doy, len: len)
        // Civil Tishrei = 1 ... Adar (I) = 6, then in a leap year Adar II = 7.
        let month: HebrewMonth
        switch civil {
        case 1...5: month = HebrewMonth(rawValue: Int(civil) + 6) ?? .TISHREI
        case 6: month = .ADAR_I
        case 7 where len > 355: month = .ADAR_II
        default: month = HebrewMonth(rawValue: Int(civil) - (len > 355 ? 7 : 6)) ?? .ELUL
        }
        self.rd = absdate
        self.year = UInt16(truncatingIfNeeded: year)
        self.mm = month
        self.day = UInt8(truncatingIfNeeded: day)
    }

    // MARK: Comparable, Hashable

    public static func < (lhs: HDate, rhs: HDate) -> Bool {
        return lhs.rd < rhs.rd
    }

    public static func == (lhs: HDate, rhs: HDate) -> Bool {
        return lhs.yy == rhs.yy && lhs.mm == rhs.mm && lhs.dd == rhs.dd
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(yy)
        hasher.combine(mm)
        hasher.combine(dd)
    }

    // MARK: Codable

    private enum CodingKeys: String, CodingKey {
        case yy, mm, dd, absdate
    }

    /// Decodes `yy`, `mm` and `dd`. Any encoded `absdate` is ignored and recomputed.
    /// Throws `DecodingError.dataCorrupted` for a date that ``init(yy:mm:dd:)`` rejects.
    public convenience init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let yy = try container.decode(Int.self, forKey: .yy)
        let mm = try container.decode(HebrewMonth.self, forKey: .mm)
        let dd = try container.decode(Int.self, forKey: .dd)
        do {
            try self.init(yy: yy, mm: mm, dd: dd)
        } catch {
            throw DecodingError.dataCorruptedError(
                forKey: .yy, in: container,
                debugDescription: "Invalid HDate \(dd) \(mm) \(yy): \(error)")
        }
    }

    /// Encodes `absdate` too, so payloads stay readable by older versions of this library.
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(yy, forKey: .yy)
        try container.encode(mm, forKey: .mm)
        try container.encode(dd, forKey: .dd)
        try container.encode(rd, forKey: .absdate)
    }

    // MARK: Conversions

    /// The absolute (R.D.) day number of this date.
    public func abs() -> Int32 {
        return rd
    }

    /// This date as a `Date` at midnight in the current calendar.
    ///
    /// - Throws: ``GregorianError/unrepresentableDate`` if the current calendar
    ///   cannot represent it (not the case with Foundation's Gregorian calendar,
    ///   whose range covers every `HDate`).
    public func greg() throws(GregorianError) -> Date {
        return try abs2greg(absdate: rd, calendar: .current)
    }

    /// The day of the week of this date.
    public func dow() -> DayOfWeek {
        return DayOfWeek(rawValue: dayOfWeekIndex(rd))!
    }

    // MARK: Navigation
    //
    // Each throws ``HDateError`` if the result would be outside
    // ``minAbsDate``...``maxAbsDate``.

    /// The next Hebrew date.
    public func next() throws(HDateError) -> HDate {
        return try HDate(absdate: rd + 1)
    }

    /// The previous Hebrew date.
    public func prev() throws(HDateError) -> HDate {
        return try HDate(absdate: rd - 1)
    }

    /// The `dayOfWeek` strictly before this date.
    public func before(dayOfWeek: DayOfWeek) throws(HDateError) -> HDate {
        return try HDate(absdate: dayOnOrBefore(dayOfWeek: dayOfWeek, absdate: rd - 1))
    }

    /// The `dayOfWeek` on or before this date.
    public func onOrBefore(dayOfWeek: DayOfWeek) throws(HDateError) -> HDate {
        return try HDate(absdate: dayOnOrBefore(dayOfWeek: dayOfWeek, absdate: rd))
    }

    /// The `dayOfWeek` nearest to this date.
    public func nearest(dayOfWeek: DayOfWeek) throws(HDateError) -> HDate {
        return try HDate(absdate: dayOnOrBefore(dayOfWeek: dayOfWeek, absdate: rd + 3))
    }

    /// The `dayOfWeek` on or after this date.
    public func onOrAfter(dayOfWeek: DayOfWeek) throws(HDateError) -> HDate {
        return try HDate(absdate: dayOnOrBefore(dayOfWeek: dayOfWeek, absdate: rd + 6))
    }

    /// The `dayOfWeek` strictly after this date.
    public func after(dayOfWeek: DayOfWeek) throws(HDateError) -> HDate {
        return try HDate(absdate: dayOnOrBefore(dayOfWeek: dayOfWeek, absdate: rd + 7))
    }

    /// The untranslated month name, e.g. "Sh'vat" or "Adar I".
    public func monthName() -> String {
        switch mm {
        case .NISAN: return "Nisan"
        case .IYYAR: return "Iyyar"
        case .SIVAN: return "Sivan"
        case .TAMUZ: return "Tamuz"
        case .AV: return "Av"
        case .ELUL: return "Elul"
        case .TISHREI: return "Tishrei"
        case .CHESHVAN: return "Cheshvan"
        case .KISLEV: return "Kislev"
        case .TEVET: return "Tevet"
        case .SHVAT: return "Sh'vat"
        case .ADAR_I: return isLeapYear(year: yy) ? "Adar I" : "Adar"
        case .ADAR_II: return "Adar II"
        }
    }
}

/// The absolute day number of the `dayOfWeek` on or before `absdate`.
///
/// Applying this to `absdate + 6` gives the `dayOfWeek` on or after `absdate`;
/// `absdate + 3` gives the nearest; `absdate - 1` the previous; and
/// `absdate + 7` the following.
///
/// Works in 64 bits, so no `absdate` can overflow; only within 6 days of
/// `Int32.min`, where the true answer is not representable, does the result wrap.
public func dayOnOrBefore(dayOfWeek: DayOfWeek, absdate: Int32) -> Int32 {
    let days = Int64(absdate)
    let sinceDayOfWeek = ((days - Int64(dayOfWeek.rawValue)) % 7 + 7) % 7
    return Int32(truncatingIfNeeded: days - sinceDayOfWeek)
}

extension HDate: CustomStringConvertible {
    public var description: String {
        return "\(dd) \(monthName()) \(yy)"
    }
}
