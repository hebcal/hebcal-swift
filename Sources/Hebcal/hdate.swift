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
private let epoch: Int64 = Int64(BenJoffeHebrew.epoch)

/// `absdate` modulo 7 in the range 0...6 (Swift's `%` is negative for negative
/// `absdate`), which is the day of the week with 0 = Sunday.
func dayOfWeekIndex(_ absdate: Int64) -> Int {
    let r = Int(absdate % 7)
    return r < 0 ? r + 7 : r
}

public enum HDateError: Error, Equatable, Sendable {
    /// The date is before 1 Tishrei 1, the first day of the Hebrew calendar.
    case beforeFirstHebrewDate
    /// The date is after 29 Elul ``HDate/maxYear``, the last day whose absolute
    /// day number fits in 32 bits.
    case afterLastHebrewDate
    /// The day is not between 1 and the number of days in the month.
    case dayOutOfRange
}

/// Checks that `year` is one the calendar functions support.
@inline(__always)
private func checkYear(_ year: Int, _ function: StaticString = #function) {
    precondition(year >= 1 && year <= HDate.maxYear,
                 "\(function): Hebrew year \(year) is outside 1...\(HDate.maxYear)")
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
/// - Precondition: `year` is in `1...HDate.maxYear + 1`.
func elapsedDays(year: Int) -> Int64 {
    precondition(year >= 1 && year <= HDate.maxYear + 1, "Hebrew year \(year) is out of range")
    // Unsigned: for the last years the day count exceeds Int32.max.
    return Int64(UInt32(bitPattern: BenJoffeHebrew.yearToRd(Int32(truncatingIfNeeded: year))))
}

/// Number of days in the Hebrew `year`.
///
/// - Precondition: `year` is in `1...HDate.maxYear`.
public func daysInYear(year: Int) -> Int {
    checkYear(year)
    return Int(BenJoffeHebrew.yearSize(Int32(truncatingIfNeeded: year)))
}

/// Whether Cheshvan has 30 days in the Hebrew `year`.
public func longCheshvan(year: Int) -> Bool {
    return daysInYear(year: year) % 10 == 5
}

/// Whether Kislev has 29 days in the Hebrew `year`.
public func shortKislev(year: Int) -> Bool {
    return daysInYear(year: year) % 10 == 3
}

/// Number of days (29 or 30) in the Hebrew `month` of `year`.
public func daysInMonth(month: HebrewMonth, year: Int) -> Int {
    switch month {
    case .IYYAR, .TAMUZ, .ELUL, .TEVET, .ADAR_II:
        return 29
    case .ADAR_I:
        return isLeapYear(year: year) ? 30 : 29
    case .CHESHVAN:
        return longCheshvan(year: year) ? 30 : 29
    case .KISLEV:
        return shortKislev(year: year) ? 29 : 30
    default:
        return 30
    }
}

/// Converts a Hebrew date to an absolute (R.D.) day number. `day` may be outside
/// the month; it then counts forward or back from day 1. Adar II in a non-leap
/// year is the month after Adar (Nisan).
///
/// - Precondition: `year` is in `1...HDate.maxYear`.
public func hebrew2abs(year: Int, month: HebrewMonth, day: Int) -> Int64 {
    checkYear(year)
    // HebrewMonth numbers Nisan = 1; BenJoffeHebrew numbers Tishrei = 1.
    let raw = month.rawValue
    let civil = raw >= HebrewMonth.TISHREI.rawValue
        ? raw - 6
        : raw + (isLeapYear(year: year) ? 7 : 6)
    // Day 1 of a month of a supported year always fits in 32 bits; `day` is
    // added in 64 bits so that any `day` is accepted.
    let firstOfMonth = BenJoffeHebrew.toRd(Int32(truncatingIfNeeded: year),
                                          UInt32(truncatingIfNeeded: civil), 1)
    return Int64(firstOfMonth) + Int64(day - 1)
}

/// Absolute (R.D.) day number of 1 Tishrei of the Hebrew `year`.
func newYear(year: Int) -> Int64 {
    return epoch + elapsedDays(year: year)
}

/// A date in the Hebrew calendar, from 1 Tishrei 1 (``HDate/minAbsDate``) through
/// 29 Elul ``HDate/maxYear`` (``HDate/maxAbsDate``).
///
/// Immutable, so instances can be shared freely across threads.
public final class HDate: Comparable, Hashable, Codable, Identifiable, Sendable {
    /// Absolute (R.D.) day number of 1 Tishrei 1, the earliest supported date
    /// (Monday, 7 October 3761 BCE in the proleptic Julian calendar).
    public static let minAbsDate: Int64 = epoch + 1

    /// The last supported Hebrew year: the last whose days all have absolute
    /// day numbers that fit in an `Int32`.
    public static let maxYear: Int = 5_883_301

    /// Absolute (R.D.) day number of 29 Elul ``maxYear``, the latest supported
    /// date. Only 78 days short of `Int32.max`.
    public static let maxAbsDate: Int64 = 2_147_483_569

    // Stored in 32 bits (and declared in this order so they pack) to keep each
    // instance in the smallest allocation size class.
    private let rd: Int32
    private let year: Int32
    private let day: Int32
    public let mm: HebrewMonth

    public var yy: Int { Int(year) }
    public var dd: Int { Int(day) }
    private var absdate: Int64 { Int64(rd) }

    /// Creates a Hebrew date. Adar II in a non-leap year is treated as Adar.
    ///
    /// - Precondition: The date is in ``minAbsDate``...``maxAbsDate``. Use
    ///   ``init(validatingYY:mm:dd:)`` to get an error instead.
    public init(yy: Int, mm: HebrewMonth, dd: Int) {
        precondition(yy >= 1, "HDate before 1 Tishrei 1: \(dd) \(mm) \(yy)")
        precondition(yy <= HDate.maxYear, "HDate after 29 Elul \(HDate.maxYear): \(dd) \(mm) \(yy)")
        let month = (mm == .ADAR_II && !isLeapYear(year: yy)) ? HebrewMonth.ADAR_I : mm
        let absdate = hebrew2abs(year: yy, month: month, day: dd)
        precondition(absdate >= HDate.minAbsDate, "HDate before 1 Tishrei 1: \(dd) \(month) \(yy)")
        precondition(absdate <= HDate.maxAbsDate, "HDate after 29 Elul \(HDate.maxYear): \(dd) \(month) \(yy)")
        self.rd = Int32(absdate)
        self.year = Int32(yy)
        self.day = Int32(dd)
        self.mm = month
    }

    /// Creates a Hebrew date, checking that it is in ``minAbsDate``...``maxAbsDate``
    /// and that `dd` is a day of the month. Adar II in a non-leap year is treated
    /// as Adar.
    public convenience init(validatingYY yy: Int, mm: HebrewMonth, dd: Int) throws {
        guard yy >= 1 else {
            throw HDateError.beforeFirstHebrewDate
        }
        guard yy <= HDate.maxYear else {
            throw HDateError.afterLastHebrewDate
        }
        let month = (mm == .ADAR_II && !isLeapYear(year: yy)) ? HebrewMonth.ADAR_I : mm
        guard (1...daysInMonth(month: month, year: yy)).contains(dd) else {
            throw HDateError.dayOutOfRange
        }
        self.init(yy: yy, mm: month, dd: dd)
    }

    /// The Hebrew date of the Gregorian day `date` falls on in `calendar`.
    ///
    /// - Precondition: The date is in ``minAbsDate``...``maxAbsDate``.
    public convenience init(date: Date, calendar: Calendar) {
        self.init(absdate: greg2abs(date: date, calendar: calendar))
    }

    /// The Hebrew date of the absolute (R.D.) day number `absdate`, checking that
    /// it is in ``minAbsDate``...``maxAbsDate``.
    public convenience init(validatingAbsdate absdate: Int64) throws {
        guard absdate >= HDate.minAbsDate else {
            throw HDateError.beforeFirstHebrewDate
        }
        guard absdate <= HDate.maxAbsDate else {
            throw HDateError.afterLastHebrewDate
        }
        self.init(absdate: absdate)
    }

    /// The Hebrew date of the absolute (R.D.) day number `absdate`.
    ///
    /// - Precondition: `absdate` is in ``minAbsDate``...``maxAbsDate``. Use
    ///   ``init(validatingAbsdate:)`` to get an error instead.
    public init(absdate: Int64) {
        precondition(absdate >= HDate.minAbsDate, "HDate before 1 Tishrei 1: absdate \(absdate)")
        precondition(absdate <= HDate.maxAbsDate, "HDate after 29 Elul \(HDate.maxYear): absdate \(absdate)")
        let rd = Int32(truncatingIfNeeded: absdate)
        let (year, len, doy) = BenJoffeHebrew.rdToYearLenDoy(rd)
        let (civil, day) = BenJoffeHebrew.monthDay(doy: doy, len: len)
        // Civil Tishrei = 1 ... Adar (I) = 6, then in a leap year Adar II = 7.
        let raw: Int
        if civil < 6 {
            raw = Int(civil) + 6
        } else if civil == 6 {
            raw = HebrewMonth.ADAR_I.rawValue
        } else if len > 355 {
            raw = civil == 7 ? HebrewMonth.ADAR_II.rawValue : Int(civil) - 7
        } else {
            raw = Int(civil) - 6
        }
        self.rd = rd
        self.year = year
        self.day = Int32(day)
        self.mm = HebrewMonth(rawValue: raw)!
    }

    // MARK: Comparable, Hashable

    public static func < (lhs: HDate, rhs: HDate) -> Bool {
        return lhs.absdate < rhs.absdate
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
    /// Throws `DecodingError.dataCorrupted` for a date outside
    /// ``minAbsDate``...``maxAbsDate``.
    public convenience init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let yy = try container.decode(Int.self, forKey: .yy)
        let mm = try container.decode(HebrewMonth.self, forKey: .mm)
        let dd = try container.decode(Int.self, forKey: .dd)
        guard (1...HDate.maxYear).contains(yy),
              Int32(exactly: dd) != nil,
              (HDate.minAbsDate...HDate.maxAbsDate).contains(hebrew2abs(year: yy, month: mm, day: dd)) else {
            throw DecodingError.dataCorruptedError(
                forKey: .yy, in: container,
                debugDescription: "HDate outside 1 Tishrei 1 ... 29 Elul \(HDate.maxYear): \(dd) \(mm) \(yy)")
        }
        self.init(yy: yy, mm: mm, dd: dd)
    }

    /// Encodes `absdate` too, so payloads stay readable by older versions of this library.
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(yy, forKey: .yy)
        try container.encode(mm, forKey: .mm)
        try container.encode(dd, forKey: .dd)
        try container.encode(absdate, forKey: .absdate)
    }

    // MARK: Conversions

    /// The absolute (R.D.) day number of this date.
    public func abs() -> Int64 {
        return absdate
    }

    /// This date as a `Date` at midnight in the current calendar.
    public func greg() -> Date {
        return abs2greg(absdate: absdate, calendar: .current)
    }

    /// The day of the week of this date.
    public func dow() -> DayOfWeek {
        return DayOfWeek(rawValue: dayOfWeekIndex(absdate))!
    }

    // MARK: Navigation

    /// The next Hebrew date.
    public func next() -> HDate {
        return HDate(absdate: absdate + 1)
    }

    /// The previous Hebrew date.
    public func prev() -> HDate {
        return HDate(absdate: absdate - 1)
    }

    /// The `dayOfWeek` strictly before this date.
    public func before(dayOfWeek: DayOfWeek) -> HDate {
        return HDate(absdate: dayOnOrBefore(dayOfWeek: dayOfWeek, absdate: absdate - 1))
    }

    /// The `dayOfWeek` on or before this date.
    public func onOrBefore(dayOfWeek: DayOfWeek) -> HDate {
        return HDate(absdate: dayOnOrBefore(dayOfWeek: dayOfWeek, absdate: absdate))
    }

    /// The `dayOfWeek` nearest to this date.
    public func nearest(dayOfWeek: DayOfWeek) -> HDate {
        return HDate(absdate: dayOnOrBefore(dayOfWeek: dayOfWeek, absdate: absdate + 3))
    }

    /// The `dayOfWeek` on or after this date.
    public func onOrAfter(dayOfWeek: DayOfWeek) -> HDate {
        return HDate(absdate: dayOnOrBefore(dayOfWeek: dayOfWeek, absdate: absdate + 6))
    }

    /// The `dayOfWeek` strictly after this date.
    public func after(dayOfWeek: DayOfWeek) -> HDate {
        return HDate(absdate: dayOnOrBefore(dayOfWeek: dayOfWeek, absdate: absdate + 7))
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
public func dayOnOrBefore(dayOfWeek: DayOfWeek, absdate: Int64) -> Int64 {
    return absdate - Int64(dayOfWeekIndex(absdate - Int64(dayOfWeek.rawValue)))
}

extension HDate: CustomStringConvertible {
    public var description: String {
        return "\(dd) \(monthName()) \(yy)"
    }
}
