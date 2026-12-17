import Foundation
import Testing
@testable import Hebcal

struct CalendarMathTests {
    @Test(arguments: [
        (5780, 2110760), (5708, 2084447), (3762, 1373677), (3671, 1340455),
        (1234, 450344), (123, 44563), (2, 356), (1, 1),
    ] as [(Int, Int32)])
    func elapsedDays(year: Int, expected: Int32) throws {
        #expect(Hebcal.elapsedDays(year: year) == expected)
    }

    @Test(arguments: [5779, 5782, 5784, 5749, 5252, 4528])
    func leapYear(year: Int) {
        #expect(isLeapYear(year: year))
        #expect(monthsInYear(year: year) == 13)
    }

    @Test(arguments: [5780, 5781, 5783, 5778, 5511, 4527])
    func nonLeapYear(year: Int) {
        #expect(!isLeapYear(year: year))
        #expect(monthsInYear(year: year) == 12)
    }

    @Test(arguments: [
        (5779, 385), (5780, 355), (5781, 353), (5782, 384), (5783, 355), (5784, 383),
        (5785, 355), (5786, 354), (5787, 385), (5788, 355), (5789, 354),
        (3762, 383), (3671, 354), (1234, 353), (123, 355), (2, 355), (1, 355),
    ])
    func daysInYear(year: Int, expected: Int) throws {
        #expect(Hebcal.daysInYear(year: year) == expected)
    }

    @Test(arguments: [
        (HebrewMonth.IYYAR, 5780, 29), (.SIVAN, 5780, 30),
        (.CHESHVAN, 5782, 29), (.CHESHVAN, 5783, 30),
        (.KISLEV, 5783, 30), (.KISLEV, 5784, 29),
    ])
    func daysInMonth(month: HebrewMonth, year: Int, expected: Int) throws {
        #expect(Hebcal.daysInMonth(month: month, year: year) == expected)
    }
}

struct HDateTests {
    /// Hebrew dates and their absolute (R.D.) day numbers.
    static let absDates: [(Int, HebrewMonth, Int, Int32)] = [
        (5769, .CHESHVAN, 15, 733359),
        (5708, .IYYAR, 6, 711262),
        (3762, .TISHREI, 1, 249),
        (3761, .NISAN, 1, 72),
        (3761, .TEVET, 18, 1),
        (3761, .TEVET, 17, 0),
        (3761, .TEVET, 16, -1),
        (3761, .TEVET, 1, -16),
        (9999, .ELUL, 29, 2278650),
    ]

    @Test(arguments: absDates)
    func hebrewToAbs(year: Int, month: HebrewMonth, day: Int, abs: Int32) throws {
        #expect(hebrew2abs(year: year, month: month, day: day) == abs)
        #expect(HDate(yy: year, mm: month, dd: day).abs() == abs)
    }

    @Test(arguments: absDates)
    func absToHebrew(year: Int, month: HebrewMonth, day: Int, abs: Int32) throws {
        #expect(HDate(absdate: abs) == HDate(yy: year, mm: month, dd: day))
    }

    @Test(arguments: [
        Calendar.current,
        Calendar(identifier: .gregorian),
        Calendar(identifier: .iso8601),
    ])
    func fromDate(calendar: Calendar) throws {
        let date = Date(timeIntervalSince1970: 1307032496)
        #expect(HDate(date: date, calendar: calendar) == HDate(yy: 5771, mm: .IYYAR, dd: 29))
    }

    @Test func adar2InNonLeapYearIsAdar() throws {
        let hd = HDate(yy: 5785, mm: .ADAR_II, dd: 14)
        #expect(hd.mm == .ADAR_I)
        #expect(hd.description == "14 Adar 5785")
    }

    @Test func codableRoundTrip() throws {
        let hd = HDate(yy: 5785, mm: .TISHREI, dd: 1)
        let data = try JSONEncoder().encode(hd)
        let decoded = try JSONDecoder().decode(HDate.self, from: data)
        #expect(decoded == hd)
        #expect(decoded.abs() == hd.abs())

        // Older versions of the library read `absdate` if present, so keep writing it
        let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect((json["absdate"] as? Int64).flatMap { Int32(exactly: $0) } == hd.abs())
    }

    @Test(arguments: [
        #"{"yy":5785,"mm":7,"dd":1}"#,
        #"{"yy":5785,"mm":7,"dd":1,"absdate":739162}"#,
    ])
    func decodesLegacyPayloads(json: String) throws {
        let hd = try JSONDecoder().decode(HDate.self, from: Data(json.utf8))
        #expect(hd == HDate(yy: 5785, mm: .TISHREI, dd: 1))
        #expect(hd.abs() == 739162)
    }

    @Test func firstHebrewDate() throws {
        #expect(HDate.minAbsDate == -1373427)
        let first = HDate(absdate: HDate.minAbsDate)
        #expect(first == HDate(yy: 1, mm: .TISHREI, dd: 1))
        #expect(first.abs() == HDate.minAbsDate)
        #expect(first.dow() == .MON)  // Molad BaHaRaD
    }

    @Test func valueSemantics() {
        #expect(MemoryLayout<HDate>.size == 8)
        let a = HDate(yy: 5785, mm: .TISHREI, dd: 1)
        let b = HDate(absdate: 739162)
        #expect(a == b)
        #expect(a.id == b.id)
        #expect(a.id == a.abs())
        #expect(Set([a, b, a.next()]).count == 2)
        #expect(a.hashValue == b.hashValue)
        #expect(a != a.next() && a.id != a.next().id)
    }

    @Test func lastHebrewDate() {
        #expect(HDate.maxYear == 65535)
        #expect(HDate.maxAbsDate == 22_563_009)
        let last = HDate(absdate: HDate.maxAbsDate)
        #expect(last == HDate(yy: HDate.maxYear, mm: .ELUL, dd: 29))
        #expect(last.abs() == HDate.maxAbsDate)
        #expect(newYear(year: HDate.maxYear + 1) == HDate.maxAbsDate + 1)
        #expect(HDate(absdate: HDate.maxAbsDate).prev().next() == last)
        #expect(HDate(absdate: HDate.minAbsDate).next().prev() == HDate(yy: 1, mm: .TISHREI, dd: 1))
    }

    @Test func validatingInitializers() throws {
        #expect(try HDate(validatingAbsdate: Int64(HDate.minAbsDate)) == HDate(yy: 1, mm: .TISHREI, dd: 1))
        #expect(try HDate(validatingAbsdate: Int64(HDate.maxAbsDate)).abs() == HDate.maxAbsDate)
        #expect(throws: HDateError.beforeFirstHebrewDate) { try HDate(validatingAbsdate: Int64(HDate.minAbsDate) - 1) }
        #expect(throws: HDateError.beforeFirstHebrewDate) { try HDate(validatingAbsdate: .min) }
        #expect(throws: HDateError.afterLastHebrewDate) { try HDate(validatingAbsdate: Int64(HDate.maxAbsDate) + 1) }
        #expect(throws: HDateError.afterLastHebrewDate) { try HDate(validatingAbsdate: .max) }

        #expect(try HDate(validatingYY: 1, mm: .TISHREI, dd: 1).abs() == HDate.minAbsDate)
        #expect(try HDate(validatingYY: 5785, mm: .ADAR_II, dd: 14).mm == .ADAR_I)
        #expect(try HDate(validatingYY: HDate.maxYear, mm: .ELUL, dd: 29).abs() == HDate.maxAbsDate)
        #expect(throws: HDateError.beforeFirstHebrewDate) { try HDate(validatingYY: 0, mm: .ELUL, dd: 29) }
        #expect(throws: HDateError.beforeFirstHebrewDate) { try HDate(validatingYY: .min, mm: .ELUL, dd: 29) }
        #expect(throws: HDateError.afterLastHebrewDate) {
            try HDate(validatingYY: HDate.maxYear + 1, mm: .TISHREI, dd: 1)
        }
        #expect(throws: HDateError.afterLastHebrewDate) { try HDate(validatingYY: .max, mm: .TISHREI, dd: 1) }
        #expect(throws: HDateError.dayOutOfRange) { try HDate(validatingYY: 1, mm: .TISHREI, dd: 0) }
        #expect(throws: HDateError.dayOutOfRange) { try HDate(validatingYY: 5785, mm: .IYYAR, dd: 30) }
        #expect(throws: HDateError.dayOutOfRange) { try HDate(validatingYY: 5785, mm: .TISHREI, dd: 256) }
        #expect(throws: HDateError.dayOutOfRange) { try HDate(validatingYY: 5785, mm: .TISHREI, dd: .max) }
        #expect(throws: HDateError.dayOutOfRange) { try HDate(validatingYY: HDate.maxYear, mm: .ELUL, dd: 30) }
        // 5781 is deficient (29 Cheshvan, 29 Kislev); 5785 is complete (30, 30).
        #expect(throws: HDateError.dayOutOfRange) { try HDate(validatingYY: 5781, mm: .KISLEV, dd: 30) }
        #expect(throws: HDateError.dayOutOfRange) { try HDate(validatingYY: 5781, mm: .CHESHVAN, dd: 30) }
        #expect(HDate(yy: 5785, mm: .KISLEV, dd: 30).dd == 30)
        #expect(HDate(yy: 5785, mm: .CHESHVAN, dd: 30).dd == 30)
    }

    @Test func decodingInvalidDatesThrows() {
        for json in [
            #"{"yy":0,"mm":6,"dd":29}"#,       // before 1 Tishrei 1
            #"{"yy":-5,"mm":7,"dd":1}"#,
            #"{"yy":65536,"mm":7,"dd":1}"#,    // after 29 Elul 65535
            #"{"yy":65535,"mm":6,"dd":30}"#,   // 30 Elul
            #"{"yy":5785,"mm":2,"dd":30}"#,    // 30 Iyyar
        ] {
            #expect(throws: DecodingError.self, "\(json)") {
                try JSONDecoder().decode(HDate.self, from: Data(json.utf8))
            }
        }
    }

    @Test func int32Extremes() {
        // No overflow traps at the ends of the Int32 range.
        #expect(dayOnOrBefore(dayOfWeek: .SAT, absdate: .max) <= .max)
        _ = dayOnOrBefore(dayOfWeek: .SAT, absdate: .min)
        #expect(hebrew2abs(year: 5785, month: .TISHREI, day: 0) == 739161)
    }

    @Test func gregorianHelpers() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let date = DateComponents(calendar: calendar, year: 2024, month: 10, day: 3).date!
        #expect(greg2abs(date: date, calendar: calendar) == 739162)
        #expect(abs2greg(absdate: 739162, calendar: calendar) == date)
        // greg2abs and abs2greg round-trip from the first HDate through the last.
        for absdate in stride(from: HDate.minAbsDate, through: HDate.maxAbsDate, by: 997) {
            let d = abs2greg(absdate: absdate, calendar: calendar)
            let back = greg2abs(date: d, calendar: calendar)
            if back != absdate {
                Issue.record("\(absdate) -> \(calendar.dateComponents([.era, .year, .month, .day], from: d)) -> \(back)")
            }
        }
        #expect(HDate(absdate: HDate.maxAbsDate).greg() > date)
        // BCE days, including year 0 (1 BCE) and the first HDate.
        for absdate in [HDate.minAbsDate, -366, -365, -1, 0, 1] as [Int32] {
            let d = abs2greg(absdate: absdate, calendar: calendar)
            #expect(greg2abs(date: d, calendar: calendar) == absdate)
            #expect(HDate(date: d, calendar: calendar).abs() == absdate)
        }
        #expect(HDate(date: abs2greg(absdate: HDate.minAbsDate, calendar: calendar), calendar: calendar)
                == HDate(yy: 1, mm: .TISHREI, dd: 1))
    }

    @Test func sedraLookupInOtherYears() {
        let sedra = Sedra(year: 5785, il: false)
        // Earlier and much later years, which used to crash (negative index)
        // or recurse one year at a time.
        let bereshit5700 = HDate(yy: 5700, mm: .TISHREI, dd: 25)
        #expect(sedra.lookup(hdate: bereshit5700, lang: .en)
                == Sedra(year: 5700, il: false).lookup(hdate: bereshit5700, lang: .en))
        let later = HDate(yy: 60_000, mm: .SHVAT, dd: 1)
        #expect(sedra.lookup(hdate: later, lang: .en)
                == Sedra(year: 60_000, il: false).lookup(hdate: later, lang: .en))
    }

    @Test func holidaysAtEitherEnd() {
        #expect(!getAllHolidaysForYear(year: 1).isEmpty)
        #expect(!getAllHolidaysForYear(year: HDate.maxYear - 1).isEmpty)
    }

    // Dates outside 1 Tishrei 1 ... 29 Elul 65535 are programmer errors and trap.

    @Test func hdateBeforeFirstDateTraps() async {
        await #expect(processExitsWith: .failure) { _ = HDate(absdate: HDate.minAbsDate - 1) }
        await #expect(processExitsWith: .failure) { _ = HDate(yy: 0, mm: .ELUL, dd: 29) }
        await #expect(processExitsWith: .failure) { _ = HDate(absdate: HDate.minAbsDate).prev() }
        await #expect(processExitsWith: .failure) {
            _ = HDate(absdate: HDate.minAbsDate).before(dayOfWeek: .SUN)
        }
        await #expect(processExitsWith: .failure) {
            // 1 January 4000 BCE, before 1 Tishrei 1 (7 October 3761 BCE).
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "UTC")!
            _ = HDate(date: DateComponents(calendar: calendar, era: 0, year: 4000, month: 1, day: 1).date!,
                      calendar: calendar)
        }
    }

    @Test func hdateAfterLastDateTraps() async {
        await #expect(processExitsWith: .failure) { _ = HDate(absdate: HDate.maxAbsDate + 1) }
        await #expect(processExitsWith: .failure) { _ = HDate(absdate: .max) }
        await #expect(processExitsWith: .failure) { _ = HDate(yy: HDate.maxYear + 1, mm: .TISHREI, dd: 1) }
        await #expect(processExitsWith: .failure) { _ = HDate(absdate: HDate.maxAbsDate).next() }
        await #expect(processExitsWith: .failure) {
            let last = HDate(absdate: HDate.maxAbsDate)
            _ = last.after(dayOfWeek: last.dow())
        }
        await #expect(processExitsWith: .failure) {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "UTC")!
            _ = HDate(date: DateComponents(calendar: calendar, year: 100_000, month: 1, day: 1).date!,
                      calendar: calendar)
        }
    }

    @Test func hdateDayNotInMonthTraps() async {
        await #expect(processExitsWith: .failure) { _ = HDate(yy: 5785, mm: .IYYAR, dd: 30) }
        await #expect(processExitsWith: .failure) { _ = HDate(yy: 5781, mm: .KISLEV, dd: 30) }
        await #expect(processExitsWith: .failure) { _ = HDate(yy: 5785, mm: .TISHREI, dd: 0) }
    }

    @Test func calendarFunctionsTrapOutsideSupportedYears() async {
        await #expect(processExitsWith: .failure) { _ = daysInYear(year: 0) }
        await #expect(processExitsWith: .failure) { _ = daysInYear(year: HDate.maxYear + 1) }
        await #expect(processExitsWith: .failure) { _ = daysInMonth(month: .KISLEV, year: -5) }
        await #expect(processExitsWith: .failure) { _ = daysInMonth(month: .KISLEV, year: .max) }
        await #expect(processExitsWith: .failure) { _ = longCheshvan(year: .min) }
        await #expect(processExitsWith: .failure) { _ = shortKislev(year: HDate.maxYear + 1) }
        await #expect(processExitsWith: .failure) { _ = getAllHolidaysForYear(year: HDate.maxYear) }
        await #expect(processExitsWith: .failure) { _ = Sedra(year: 0, il: false) }
        await #expect(processExitsWith: .failure) { _ = Sedra(year: HDate.maxYear + 1, il: false) }
    }

    @Test func hebrew2absTrapsOutsideSupportedRange() async {
        await #expect(processExitsWith: .failure) { _ = hebrew2abs(year: 0, month: .ELUL, day: 29) }
        await #expect(processExitsWith: .failure) { _ = hebrew2abs(year: HDate.maxYear + 1, month: .TISHREI, day: 1) }
        await #expect(processExitsWith: .failure) { _ = hebrew2abs(year: 1, month: .TISHREI, day: 0) }
        await #expect(processExitsWith: .failure) { _ = hebrew2abs(year: 5785, month: .TISHREI, day: .min) }
        await #expect(processExitsWith: .failure) { _ = hebrew2abs(year: 5785, month: .TISHREI, day: .max) }
        await #expect(processExitsWith: .failure) { _ = hebrew2abs(year: HDate.maxYear, month: .ELUL, day: 30) }
    }

    @Test func gregorianHelpersTrapOutsideSupportedRange() async {
        await #expect(processExitsWith: .failure) {
            _ = abs2greg(absdate: HDate.minAbsDate - 1, calendar: Calendar(identifier: .gregorian))
        }
        await #expect(processExitsWith: .failure) {
            // Within Int32, but past what Foundation's calendar can build.
            _ = abs2greg(absdate: .max, calendar: Calendar(identifier: .gregorian))
        }
        await #expect(processExitsWith: .failure) {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "UTC")!
            _ = greg2abs(date: DateComponents(calendar: calendar, era: 0, year: 4000, month: 1, day: 1).date!,
                         calendar: calendar)
        }
        await #expect(processExitsWith: .failure) {
            // About 1 million years BCE, where Foundation's components are unusable.
            _ = greg2abs(date: Date(timeIntervalSince1970: -1_000_000 * 365.2425 * 86400))
        }
        await #expect(processExitsWith: .failure) {
            // Past Int32 day numbers.
            _ = greg2abs(date: Date(timeIntervalSince1970: 7_000_000 * 365.2425 * 86400))
        }
        await #expect(processExitsWith: .failure) {
            // Within Int32, but past Foundation's calendar, which returns wrong components.
            _ = greg2abs(date: Date(timeIntervalSince1970: 3_000_000 * 365.2425 * 86400))
        }
    }

    @Test func sedraLookupTrapsOutsideSupportedRange() async {
        await #expect(processExitsWith: .failure) { _ = Sedra(year: 5785, il: false).lookup(absdate: .min, lang: .en) }
        await #expect(processExitsWith: .failure) { _ = Sedra(year: 5785, il: false).lookup(absdate: .max, lang: .en) }
        await #expect(processExitsWith: .failure) {
            // The following Saturday is after 29 Elul 65535.
            _ = Sedra(year: 5785, il: false).lookup(absdate: HDate.maxAbsDate, lang: .en)
        }
    }

    @Test(arguments: [HDate.minAbsDate, -1_000_000, -8, -5, -1, 0, 1, 6, 739162, HDate.maxAbsDate])
    func dayOfWeekArithmetic(absdate: Int32) throws {
        // Absolute day 1 (1 January 1 CE) was a Monday, so day 0 was a Sunday.
        let expected = DayOfWeek(rawValue: Int(((absdate % 7) + 7) % 7))!
        #expect(HDate(absdate: absdate).dow() == expected)
        for dow in DayOfWeek.allCases {
            let onOrBefore = dayOnOrBefore(dayOfWeek: dow, absdate: absdate)
            #expect(onOrBefore <= absdate && absdate - onOrBefore < 7)
            if onOrBefore >= HDate.minAbsDate {
                #expect(HDate(absdate: onOrBefore).dow() == dow)
            }
        }
    }

    @Test(arguments: [1, 2, 3000, 3761])
    func earlyYears(year: Int) throws {
        // Rosh Hashana on or before absolute day 0 used to crash these
        #expect(!getAllHolidaysForYear(year: year).isEmpty)
        #expect(Sedra(year: year, il: false).find(0) != nil)
    }

    @Test func concurrentCreation() async {
        // Used to crash: elapsedDays() cached in a Dictionary mutated
        // without synchronization.
        await withTaskGroup(of: Void.self) { group in
            for i in 0..<64 {
                group.addTask {
                    for year in (5700 + i * 5)...(5700 + i * 5 + 40) {
                        let hd = HDate(yy: year, mm: .TISHREI, dd: 1)
                        #expect(HDate(absdate: hd.abs()).yy == year)
                    }
                }
            }
        }
    }
}
