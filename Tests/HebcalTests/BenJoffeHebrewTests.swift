import Foundation
import Testing
@testable import Hebcal

/// The calendar arithmetic as it was before the port of Ben Joffe's algorithm,
/// kept verbatim (apart from names) as an independent oracle.
private enum Reference {
    static let epoch: Int64 = -1373428

    static func isLeapYear(_ year: Int) -> Bool {
        return (1 + year * 7) % 19 < 7
    }

    static func elapsedDays(_ year: Int) -> Int64 {
        let prevYear = year - 1
        let mElapsed = Int64(
            235 * (prevYear / 19) +
            12 * (prevYear % 19) +
            ((prevYear % 19) * 7 + 1) / 19)
        let pElapsed = 204 + 793 * (mElapsed % 1080)
        let hElapsed = 5 + 12 * mElapsed + 793 * (mElapsed / 1080) + pElapsed / 1080
        let parts = (pElapsed % 1080) + 1080 * (hElapsed % 24)
        let day = 1 + 29 * mElapsed + hElapsed / 24
        var altDay = day
        if parts >= 19440 ||
            (day % 7 == 2 && parts >= 9924 && !isLeapYear(year)) ||
            (day % 7 == 1 && parts >= 16789 && isLeapYear(prevYear)) {
            altDay += 1
        }
        switch altDay % 7 {
        case 0, 3, 5: return altDay + 1
        default: return altDay
        }
    }

    static func daysInYear(_ year: Int) -> Int {
        return Int(elapsedDays(year + 1) - elapsedDays(year))
    }

    static func daysInMonth(_ month: HebrewMonth, _ year: Int) -> Int {
        switch month {
        case .IYYAR, .TAMUZ, .ELUL, .TEVET, .ADAR_II: return 29
        case .ADAR_I: return isLeapYear(year) ? 30 : 29
        case .CHESHVAN: return daysInYear(year) % 10 == 5 ? 30 : 29
        case .KISLEV: return daysInYear(year) % 10 == 3 ? 29 : 30
        default: return 30
        }
    }

    static func hebrew2abs(_ year: Int, _ month: HebrewMonth, _ day: Int) -> Int64 {
        func days<R: Sequence<Int>>(inMonths months: R) -> Int {
            return months.reduce(0) { $0 + daysInMonth(HebrewMonth(rawValue: $1)!, year) }
        }
        let tishrei = HebrewMonth.TISHREI.rawValue
        let daysBefore = month.rawValue < tishrei
            ? days(inMonths: tishrei...(isLeapYear(year) ? 13 : 12)) + days(inMonths: 1..<month.rawValue)
            : days(inMonths: tishrei..<month.rawValue)
        return epoch + elapsedDays(year) + Int64(daysBefore + day - 1)
    }

    static func abs2hebrew(_ absdate: Int64) -> (Int, HebrewMonth, Int) {
        var year = Int(Double(absdate - epoch) / 365.24682220597794)
        while epoch + elapsedDays(year) <= absdate {
            year += 1
        }
        year -= 1
        var month: HebrewMonth = absdate < hebrew2abs(year, .NISAN, 1) ? .TISHREI : .NISAN
        while absdate > hebrew2abs(year, month, daysInMonth(month, year)) {
            month = HebrewMonth(rawValue: month.rawValue + 1)!
        }
        return (year, month, Int(1 + absdate - hebrew2abs(year, month, 1)))
    }
}

/// Checks the port of Ben Joffe's algorithm (``BenJoffeHebrew``) and the
/// functions built on it against the original algorithm.
struct BenJoffeHebrewTests {
    /// Sample years: every year through 12,000, then a stride up past the end of
    /// the fast range, and the years around its end.
    static let sampleYears: [Int] = Array(1...12_000)
        + Array(stride(from: 12_001, through: 5_100_000, by: 997))
        + Array((fastYearRange.upperBound - 50)...(fastYearRange.upperBound + 50))

    @Test func yearFunctionsMatchReference() {
        for year in BenJoffeHebrewTests.sampleYears {
            let len = Reference.daysInYear(year)
            if elapsedDays(year: year) != Reference.elapsedDays(year)
                || daysInYear(year: year) != len
                || isLeapYear(year: year) != Reference.isLeapYear(year)
                || longCheshvan(year: year) != (len % 10 == 5)
                || shortKislev(year: year) != (len % 10 == 3) {
                Issue.record("year \(year)")
            }
        }
    }

    @Test func elapsedDaysMatchesLegacy() {
        for year in BenJoffeHebrewTests.sampleYears {
            if elapsedDays(year: year) != legacyElapsedDays(year: year) {
                Issue.record("year \(year)")
            }
        }
    }

    @Test func monthSizeMatchesDaysInMonth() {
        for year in 1...12_000 {
            let len = BenJoffeHebrew.yearSize(Int32(year))
            let leap = isLeapYear(year: year)
            for civil in 1...(leap ? 13 : 12) {
                let month: HebrewMonth
                if civil < 6 {
                    month = HebrewMonth(rawValue: civil + 6)!
                } else if civil == 6 {
                    month = .ADAR_I
                } else if leap {
                    month = civil == 7 ? .ADAR_II : HebrewMonth(rawValue: civil - 7)!
                } else {
                    month = HebrewMonth(rawValue: civil - 6)!
                }
                if Int(BenJoffeHebrew.monthSize(UInt32(civil), len)) != Reference.daysInMonth(month, year) {
                    Issue.record("\(civil) \(year)")
                }
            }
        }
    }

    /// Every date in years 1 to 12,000, in both directions. Walks forward one day
    /// at a time using the reference month lengths, which is much faster than
    /// calling the reference conversions for each day.
    @Test func everyDateMatchesReference() {
        var absdate = HDate.minAbsDate
        for year in 1...12_000 {
            let months: [HebrewMonth] = isLeapYear(year: year)
                ? [.TISHREI, .CHESHVAN, .KISLEV, .TEVET, .SHVAT, .ADAR_I, .ADAR_II,
                   .NISAN, .IYYAR, .SIVAN, .TAMUZ, .AV, .ELUL]
                : [.TISHREI, .CHESHVAN, .KISLEV, .TEVET, .SHVAT, .ADAR_I,
                   .NISAN, .IYYAR, .SIVAN, .TAMUZ, .AV, .ELUL]
            if Reference.elapsedDays(year) + Reference.epoch != absdate {
                Issue.record("1 Tishrei \(year) is not absdate \(absdate)")
                return
            }
            for month in months {
                for day in 1...Reference.daysInMonth(month, year) {
                    let h = HDate(absdate: absdate)
                    if h.yy != year || h.mm != month || h.dd != day
                        || hebrew2abs(year: year, month: month, day: day) != absdate {
                        Issue.record("absdate \(absdate): \(h) vs \(day) \(month) \(year)")
                        return
                    }
                    absdate += 1
                }
            }
        }
    }

    /// Out-of-range inputs that `hebrew2abs` accepts: day 30 of a 29-day month,
    /// day 0, and Adar II in a non-leap year.
    @Test func overflowingDaysMatchReference() {
        for year in 1...12_000 {
            for month in HebrewMonth.allCases {
                for day in [0, 29, 30, 31] {
                    if hebrew2abs(year: year, month: month, day: day) != Reference.hebrew2abs(year, month, day) {
                        Issue.record("\(day) \(month) \(year)")
                    }
                }
            }
        }
    }

    /// Dates at the far end of the fast ranges, where the 32-bit arithmetic is
    /// closest to overflowing, and just past them, where the fallback is used.
    @Test func farFutureDatesMatchReference() {
        var absdates: [Int64] = Array((Int64(Int32.max) - 800)...(Int64(Int32.max) + 800))
        for year in [1_000_000, 2_500_000, 4_999_999, 5_000_000, 5_000_001] {
            let start = Reference.hebrew2abs(year, .TISHREI, 1)
            absdates += Array((start - 400)...(start + 400))
        }
        for absdate in absdates {
            let h = HDate(absdate: absdate)
            let (yy, mm, dd) = Reference.abs2hebrew(absdate)
            #expect(h.yy == yy && h.mm == mm && h.dd == dd, "absdate \(absdate): \(h) != \(dd) \(mm) \(yy)")
            #expect(hebrew2abs(year: yy, month: mm, day: dd) == absdate)
        }
    }
}
