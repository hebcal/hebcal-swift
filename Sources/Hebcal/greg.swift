//
//  greg.swift
//
//
//  Created by Michael Radwin on 8/17/21.
//

import Foundation

/// Days in each Gregorian month of a non-leap year, indexed 1 (January) through 12.
private let monthLengths = [0, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]

public func isGregLeapYear(year: Int) -> Bool {
    return (year % 4 == 0) && (year % 100 != 0 || year % 400 == 0)
}

/// The day number within the year, e.g. 1 for January 1, 1987 and 366 for
/// December 31, 1980. `dateComponents` must have `year`, `month` and `day`.
public func dayOfYear(dateComponents: DateComponents) -> Int {
    return dayOfYear(year: dateComponents.year!, month: dateComponents.month!, day: dateComponents.day!)
}

func dayOfYear(year: Int, month: Int, day: Int) -> Int {
    var days = day + 31 * (month - 1)
    if month > 2 {
        days -= (4 * month + 23) / 10
        if isGregLeapYear(year: year) {
            days += 1
        }
    }
    return days
}

/// The absolute (R.D.) day number of the day `date` falls on in the current calendar.
///
/// - Precondition: The date is not before 1 Tishrei 1 (``HDate/minAbsDate``), its
///   day number fits in an `Int32`, and the calendar can represent it.
public func greg2abs(date: Date) -> Int32 {
    return greg2abs(date: date, calendar: .current)
}

/// R.D. day number of 1 January 1970.
private let unixEpochAbs: Double = 719_163

/// How far the calendar's answer may be from the day count of the raw time
/// interval: enough for any time zone, and for Foundation's Gregorian calendar
/// using Julian dates before 1582 (about 50 days apart by 4713 BCE).
private let maxCalendarDrift: Double = 1000

/// The absolute (R.D.) day number of the day `date` falls on in `calendar`: the
/// number of days elapsed since the (imaginary) Gregorian date Sunday,
/// December 31, 1 BC.
///
/// - Precondition: The date is not before 1 Tishrei 1 (``HDate/minAbsDate``), its
///   day number fits in an `Int32`, and `calendar` can represent it.
public func greg2abs(date: Date, calendar: Calendar) -> Int32 {
    // Outside its range, Foundation returns wrong components rather than
    // failing (e.g. year 506,713 for a date 7 million years out), so the
    // calendar's answer is checked against the day count of the time interval.
    let estimate = (date.timeIntervalSince1970 / 86400).rounded(.down) + unixEpochAbs
    precondition(estimate >= Double(HDate.minAbsDate) - maxCalendarDrift,
                 "greg2abs: \(date) is before 1 Tishrei 1")
    precondition(estimate <= Double(Int32.max), "greg2abs: \(date) is past Int32 day numbers")
    let ymd = calendar.dateComponents([.era, .year, .month, .day], from: date)
    guard let yearOfEra = ymd.year, let month = ymd.month, let day = ymd.day,
          case let year = ymd.era == 0 ? 1 - yearOfEra : yearOfEra,  // N BCE is year 1 - N
          case let absdate = greg2abs(year: year, month: month, day: day),
          Swift.abs(Double(absdate) - estimate) <= maxCalendarDrift else {
        preconditionFailure("greg2abs: \(calendar.identifier) calendar cannot represent \(date)")
    }
    precondition(absdate >= Int64(HDate.minAbsDate), "greg2abs: \(date) is before 1 Tishrei 1")
    precondition(absdate <= Int64(Int32.max), "greg2abs: \(date) is past Int32 day numbers")
    return Int32(truncatingIfNeeded: absdate)
}

/// The absolute (R.D.) day number of a proleptic Gregorian date, in 64 bits so
/// that any year Foundation produces fits.
func greg2abs(year: Int, month: Int, day: Int) -> Int64 {
    let priorYears = Int64(year - 1)
    return Int64(dayOfYear(year: year, month: month, day: day)) +
        365 * priorYears +              // days in prior years
        floorDiv(priorYears, 4) -       // + Julian leap years
        floorDiv(priorYears, 100) +     // - century years
        floorDiv(priorYears, 400)       // + Gregorian leap years
}

/// `a / b` rounded down, so that years and days before 1 CE come out right
/// (Swift's `/` rounds toward zero). `b` must be positive.
@inline(__always)
private func floorDiv(_ a: Int64, _ b: Int64) -> Int64 {
    return a >= 0 ? a / b : (a + 1) / b - 1
}

func daysInMonth(month: Int, year: Int) -> Int {
    if month == 2 && isGregLeapYear(year: year) {
        return 29
    }
    return monthLengths[month]
}

/// Converts an absolute (R.D.) day number to a `Date` at midnight in `calendar`.
///
/// See the footnote on page 384 of "Calendrical Calculations, Part II: Three
/// Historical Calendars" by E. M. Reingold, N. Dershowitz, and S. M. Clamen,
/// Software--Practice and Experience, Volume 23, Number 4 (April, 1993),
/// pages 383-404 for an explanation.
///
/// - Precondition: `absdate` is not before 1 Tishrei 1 (``HDate/minAbsDate``)
///   and `calendar` can represent the date (Foundation's Gregorian calendar
///   covers every ``HDate``; on Linux its range ends somewhere between the
///   years 100,000 and 1,000,000).
public func abs2greg(absdate: Int32, calendar: Calendar) -> Date {
    precondition(absdate >= HDate.minAbsDate, "abs2greg: absdate \(absdate) is before 1 Tishrei 1")
    let d0 = Int64(absdate) - 1
    let n400 = floorDiv(d0, 146097)
    let d1 = d0 - n400 * 146097
    let n100 = d1 / 36524
    let d2 = d1 % 36524
    let n4 = d2 / 1461
    let d3 = d2 % 1461
    let n1 = d3 / 365

    let year = Int(400 * n400 + 100 * n100 + 4 * n4 + n1)
    if n100 == 4 || n1 == 4 {
        // Last day of a leap year
        return date(calendar: calendar, year: year, month: 12, day: 31)
    }

    var day = Int(d3 % 365) + 1
    var month = 1
    while day > daysInMonth(month: month, year: year + 1) {
        day -= daysInMonth(month: month, year: year + 1)
        month += 1
    }
    return date(calendar: calendar, year: year + 1, month: month, day: day)
}

/// Midnight on the given day in `calendar`.
private func date(calendar: Calendar, year: Int, month: Int, day: Int) -> Date {
    guard let date = DateComponents(calendar: calendar, year: year, month: month, day: day).date else {
        preconditionFailure("abs2greg: \(calendar.identifier) calendar cannot represent \(year)-\(month)-\(day)")
    }
    return date
}
