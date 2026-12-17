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
        #expect(HDate.isLeapYear(year))
        #expect(HDate.monthsInYear(year) == 13)
    }

    @Test(arguments: [5780, 5781, 5783, 5778, 5511, 4527])
    func nonLeapYear(year: Int) {
        #expect(!HDate.isLeapYear(year))
        #expect(HDate.monthsInYear(year) == 12)
    }

    @Test(arguments: [
        (5779, 385), (5780, 355), (5781, 353), (5782, 384), (5783, 355), (5784, 383),
        (5785, 355), (5786, 354), (5787, 385), (5788, 355), (5789, 354),
        (3762, 383), (3671, 354), (1234, 353), (123, 355), (2, 355), (1, 355),
    ])
    func daysInYear(year: Int, expected: Int) {
        #expect(HDate.daysInYear(year) == expected)
    }

    @Test(arguments: [
        (HebrewMonth.iyyar, 5780, 29), (.sivan, 5780, 30),
        (.cheshvan, 5782, 29), (.cheshvan, 5783, 30),
        (.kislev, 5783, 30), (.kislev, 5784, 29),
    ])
    func daysInMonth(month: HebrewMonth, year: Int, expected: Int) {
        #expect(HDate.daysInMonth(month, year: year) == expected)
    }
}

struct HDateTests {
    /// Hebrew dates and their absolute (R.D.) day numbers.
    static let absDates: [(Int, HebrewMonth, Int, Int32)] = [
        (5769, .cheshvan, 15, 733359),
        (5708, .iyyar, 6, 711262),
        (3762, .tishrei, 1, 249),
        (3761, .nisan, 1, 72),
        (3761, .tevet, 18, 1),
        (3761, .tevet, 17, 0),
        (3761, .tevet, 16, -1),
        (3761, .tevet, 1, -16),
        (9999, .elul, 29, 2278650),
    ]

    @Test(arguments: absDates)
    func hebrewToAbs(year: Int, month: HebrewMonth, day: Int, abs: Int32) throws {
        #expect(hebrewToRataDie(year: year, month: month, day: day) == abs)
        #expect(HDate(year: year, month: month, day: day).rataDieDay == abs)
    }

    @Test(arguments: absDates)
    func absToHebrew(year: Int, month: HebrewMonth, day: Int, abs: Int32) throws {
        #expect(HDate(rataDieDay: abs) == HDate(year: year, month: month, day: day))
    }

    @Test(arguments: [
        Calendar.current,
        Calendar(identifier: .gregorian),
        Calendar(identifier: .iso8601),
    ])
    func fromDate(calendar: Calendar) throws {
        let date = Date(timeIntervalSince1970: 1307032496)
        #expect(HDate(date: date, calendar: calendar) == HDate(year: 5771, month: .iyyar, day: 29))
    }

    @Test func adar2InNonLeapYearIsAdar() throws {
        let hd = HDate(year: 5785, month: .adarII, day: 14)
        #expect(hd.month == .adarI)
        #expect(hd.description == "14 Adar 5785")
    }

    @Test func codableRoundTrip() throws {
        let hd = HDate(year: 5785, month: .tishrei, day: 1)
        let data = try JSONEncoder().encode(hd)
        let decoded = try JSONDecoder().decode(HDate.self, from: data)
        #expect(decoded == hd)
        #expect(decoded.rataDieDay == hd.rataDieDay)

        // Older versions of the library read `absdate` if present, so keep writing it
        let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect((json["absdate"] as? Int64).flatMap { Int32(exactly: $0) } == hd.rataDieDay)
    }

    @Test(arguments: [
        #"{"yy":5785,"mm":7,"dd":1}"#,
        #"{"yy":5785,"mm":7,"dd":1,"absdate":739162}"#,
    ])
    func decodesLegacyPayloads(json: String) throws {
        let hd = try JSONDecoder().decode(HDate.self, from: Data(json.utf8))
        #expect(hd == HDate(year: 5785, month: .tishrei, day: 1))
        #expect(hd.rataDieDay == 739162)
    }

    @Test func firstHebrewDate() throws {
        #expect(HDate.minRataDieDay == -1373427)
        let first = HDate(rataDieDay: HDate.minRataDieDay)
        #expect(first == HDate(year: 1, month: .tishrei, day: 1))
        #expect(first.rataDieDay == HDate.minRataDieDay)
        #expect(first.dayOfWeek == .monday)  // Molad BaHaRaD
    }

    @Test func strideable() {
        let roshHashana = HDate(year: 5785, month: .tishrei, day: 1)
        let yomKippur = HDate(year: 5785, month: .tishrei, day: 10)
        #expect(roshHashana.distance(to: yomKippur) == 9)
        #expect(roshHashana.advanced(by: 9) == yomKippur)
        #expect(yomKippur.advanced(by: -9) == roshHashana)
        #expect(Array(roshHashana...yomKippur).count == 10)
        #expect((roshHashana..<yomKippur).map(\.day) == Array(1...9))
        let shabbatot = stride(from: roshHashana.onOrAfter(dayOfWeek: .saturday),
                               to: HDate(year: 5786, month: .tishrei, day: 1), by: 7)
        #expect(shabbatot.allSatisfy { $0.dayOfWeek == .saturday })
        let yearDays = roshHashana..<HDate(year: 5786, month: .tishrei, day: 1)
        #expect(Array(shabbatot) == yearDays.filter { $0.dayOfWeek == .saturday })
        #expect(Array(shabbatot).count == 51)  // 355 days from a Thursday
        let first = HDate(rataDieDay: HDate.minRataDieDay)
        let last = HDate(rataDieDay: HDate.maxRataDieDay)
        #expect(first.distance(to: last) == Int(HDate.maxRataDieDay - HDate.minRataDieDay))
        #expect(first.advanced(by: first.distance(to: last)) == last)
    }

    @Test func strideableTrapsOutsideSupportedRange() async {
        await #expect(processExitsWith: .failure) {
            _ = HDate(rataDieDay: HDate.maxRataDieDay).advanced(by: 1)
        }
        await #expect(processExitsWith: .failure) {
            _ = HDate(rataDieDay: HDate.minRataDieDay).advanced(by: -1)
        }
        await #expect(processExitsWith: .failure) {
            _ = HDate(year: 5785, month: .tishrei, day: 1).advanced(by: .max)
        }
    }

    @Test func conversionsAndDescriptions() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let hd = HDate(year: 5785, month: .tishrei, day: 1)
        let date = DateComponents(calendar: calendar, year: 2024, month: 10, day: 3).date!
        #expect(hd.date(in: calendar) == date)
        #expect(HDate(date: date, calendar: calendar) == hd)
        #expect(HDate(date: hd.date()) == hd)  // both default to the current calendar
        #expect(hd.dayOfWeek == .thursday)
        #expect(hd.monthName == "Tishrei")
        #expect(hd.description == "1 Tishrei 5785")
        #expect("\(hd)" == "1 Tishrei 5785")
        #expect(hd.render() == "1 Tishrei 5785")
        let ev = HEvent(hdate: hd, desc: "Rosh Hashana 5785", flags: [.chag, .lightCandlesTzeis])
        #expect(ev.description == "Rosh Hashana 5785")
        #expect(HEvent(hdate: hd, desc: "x").flags.isEmpty)
    }

    @Test func valueSemantics() {
        #expect(MemoryLayout<HDate>.size == 8)
        let a = HDate(year: 5785, month: .tishrei, day: 1)
        let b = HDate(rataDieDay: 739162)
        #expect(a == b)
        #expect(a.id == b.id)
        #expect(a.id == a.rataDieDay)
        #expect(Set([a, b, a.next()]).count == 2)
        #expect(a.hashValue == b.hashValue)
        #expect(a != a.next() && a.id != a.next().id)
    }

    @Test func lastHebrewDate() {
        #expect(HDate.maxYear == 65535)
        #expect(HDate.maxRataDieDay == 22_563_009)
        let last = HDate(rataDieDay: HDate.maxRataDieDay)
        #expect(last == HDate(year: HDate.maxYear, month: .elul, day: 29))
        #expect(last.rataDieDay == HDate.maxRataDieDay)
        #expect(newYear(year: HDate.maxYear + 1) == HDate.maxRataDieDay + 1)
        #expect(HDate(rataDieDay: HDate.maxRataDieDay).previous().next() == last)
        #expect(HDate(rataDieDay: HDate.minRataDieDay).next().previous() == HDate(year: 1, month: .tishrei, day: 1))
    }

    @Test func validatingInitializers() throws {
        #expect(try HDate(validatingRataDieDay: Int64(HDate.minRataDieDay)) == HDate(year: 1, month: .tishrei, day: 1))
        #expect(try HDate(validatingRataDieDay: Int64(HDate.maxRataDieDay)).rataDieDay == HDate.maxRataDieDay)
        #expect(throws: HDateError.beforeFirstHebrewDate) { try HDate(validatingRataDieDay: Int64(HDate.minRataDieDay) - 1) }
        #expect(throws: HDateError.beforeFirstHebrewDate) { try HDate(validatingRataDieDay: .min) }
        #expect(throws: HDateError.afterLastHebrewDate) { try HDate(validatingRataDieDay: Int64(HDate.maxRataDieDay) + 1) }
        #expect(throws: HDateError.afterLastHebrewDate) { try HDate(validatingRataDieDay: .max) }

        #expect(try HDate(validatingYear: 1, month: .tishrei, day: 1).rataDieDay == HDate.minRataDieDay)
        #expect(try HDate(validatingYear: 5785, month: .adarII, day: 14).month == .adarI)
        #expect(try HDate(validatingYear: HDate.maxYear, month: .elul, day: 29).rataDieDay == HDate.maxRataDieDay)
        #expect(throws: HDateError.beforeFirstHebrewDate) { try HDate(validatingYear: 0, month: .elul, day: 29) }
        #expect(throws: HDateError.beforeFirstHebrewDate) { try HDate(validatingYear: .min, month: .elul, day: 29) }
        #expect(throws: HDateError.afterLastHebrewDate) {
            try HDate(validatingYear: HDate.maxYear + 1, month: .tishrei, day: 1)
        }
        #expect(throws: HDateError.afterLastHebrewDate) { try HDate(validatingYear: .max, month: .tishrei, day: 1) }
        #expect(throws: HDateError.dayOutOfRange) { try HDate(validatingYear: 1, month: .tishrei, day: 0) }
        #expect(throws: HDateError.dayOutOfRange) { try HDate(validatingYear: 5785, month: .iyyar, day: 30) }
        #expect(throws: HDateError.dayOutOfRange) { try HDate(validatingYear: 5785, month: .tishrei, day: 256) }
        #expect(throws: HDateError.dayOutOfRange) { try HDate(validatingYear: 5785, month: .tishrei, day: .max) }
        #expect(throws: HDateError.dayOutOfRange) { try HDate(validatingYear: HDate.maxYear, month: .elul, day: 30) }
        // 5781 is deficient (29 Cheshvan, 29 Kislev); 5785 is complete (30, 30).
        #expect(throws: HDateError.dayOutOfRange) { try HDate(validatingYear: 5781, month: .kislev, day: 30) }
        #expect(throws: HDateError.dayOutOfRange) { try HDate(validatingYear: 5781, month: .cheshvan, day: 30) }
        #expect(HDate(year: 5785, month: .kislev, day: 30).day == 30)
        #expect(HDate(year: 5785, month: .cheshvan, day: 30).day == 30)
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
        #expect(rataDieOnOrBefore(.saturday, .max) <= .max)
        _ = rataDieOnOrBefore(.saturday, .min)
        #expect(hebrewToRataDie(year: 5785, month: .tishrei, day: 0) == 739161)
    }

    @Test func gregorianHelpers() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let date = DateComponents(calendar: calendar, year: 2024, month: 10, day: 3).date!
        #expect(gregorianToRataDie(date: date, calendar: calendar) == 739162)
        #expect(rataDieToGregorian(739162, calendar: calendar) == date)
        // greg2abs and abs2greg round-trip from the first HDate through the last.
        for absdate in stride(from: HDate.minRataDieDay, through: HDate.maxRataDieDay, by: 997) {
            let d = rataDieToGregorian(absdate, calendar: calendar)
            let back = gregorianToRataDie(date: d, calendar: calendar)
            if back != absdate {
                Issue.record("\(absdate) -> \(calendar.dateComponents([.era, .year, .month, .day], from: d)) -> \(back)")
            }
        }
        #expect(HDate(rataDieDay: HDate.maxRataDieDay).date() > date)
        // BCE days, including year 0 (1 BCE) and the first HDate.
        for absdate in [HDate.minRataDieDay, -366, -365, -1, 0, 1] as [Int32] {
            let d = rataDieToGregorian(absdate, calendar: calendar)
            #expect(gregorianToRataDie(date: d, calendar: calendar) == absdate)
            #expect(HDate(date: d, calendar: calendar).rataDieDay == absdate)
        }
        #expect(HDate(date: rataDieToGregorian(HDate.minRataDieDay, calendar: calendar), calendar: calendar)
                == HDate(year: 1, month: .tishrei, day: 1))
    }

    @Test func sedraLookupInOtherYears() {
        let sedra = Sedra(year: 5785, inIsrael: false)
        // Earlier and much later years, which used to crash (negative index)
        // or recurse one year at a time.
        let bereshit5700 = HDate(year: 5700, month: .tishrei, day: 25)
        #expect(sedra.parsha(on: bereshit5700, language: .en)
                == Sedra(year: 5700, inIsrael: false).parsha(on: bereshit5700, language: .en))
        let later = HDate(year: 60_000, month: .shvat, day: 1)
        #expect(sedra.parsha(on: later, language: .en)
                == Sedra(year: 60_000, inIsrael: false).parsha(on: later, language: .en))
    }

    @Test func holidaysAtEitherEnd() {
        #expect(!HEvent.allHolidays(forYear: 1).isEmpty)
        #expect(!HEvent.allHolidays(forYear: HDate.maxYear - 1).isEmpty)
    }

    // Dates outside 1 Tishrei 1 ... 29 Elul 65535 are programmer errors and trap.

    @Test func hdateBeforeFirstDateTraps() async {
        await #expect(processExitsWith: .failure) { _ = HDate(rataDieDay: HDate.minRataDieDay - 1) }
        await #expect(processExitsWith: .failure) { _ = HDate(year: 0, month: .elul, day: 29) }
        await #expect(processExitsWith: .failure) { _ = HDate(rataDieDay: HDate.minRataDieDay).previous() }
        await #expect(processExitsWith: .failure) {
            _ = HDate(rataDieDay: HDate.minRataDieDay).before(dayOfWeek: .sunday)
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
        await #expect(processExitsWith: .failure) { _ = HDate(rataDieDay: HDate.maxRataDieDay + 1) }
        await #expect(processExitsWith: .failure) { _ = HDate(rataDieDay: .max) }
        await #expect(processExitsWith: .failure) { _ = HDate(year: HDate.maxYear + 1, month: .tishrei, day: 1) }
        await #expect(processExitsWith: .failure) { _ = HDate(rataDieDay: HDate.maxRataDieDay).next() }
        await #expect(processExitsWith: .failure) {
            let last = HDate(rataDieDay: HDate.maxRataDieDay)
            _ = last.after(dayOfWeek: last.dayOfWeek)
        }
        await #expect(processExitsWith: .failure) {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "UTC")!
            _ = HDate(date: DateComponents(calendar: calendar, year: 100_000, month: 1, day: 1).date!,
                      calendar: calendar)
        }
    }

    @Test func hdateDayNotInMonthTraps() async {
        await #expect(processExitsWith: .failure) { _ = HDate(year: 5785, month: .iyyar, day: 30) }
        await #expect(processExitsWith: .failure) { _ = HDate(year: 5781, month: .kislev, day: 30) }
        await #expect(processExitsWith: .failure) { _ = HDate(year: 5785, month: .tishrei, day: 0) }
    }

    @Test func calendarFunctionsTrapOutsideSupportedYears() async {
        await #expect(processExitsWith: .failure) { _ = HDate.daysInYear(0) }
        await #expect(processExitsWith: .failure) { _ = HDate.daysInYear(HDate.maxYear + 1) }
        await #expect(processExitsWith: .failure) { _ = HDate.daysInMonth(.kislev, year: -5) }
        await #expect(processExitsWith: .failure) { _ = HDate.daysInMonth(.kislev, year: .max) }
        await #expect(processExitsWith: .failure) { _ = HDate.longCheshvan(.min) }
        await #expect(processExitsWith: .failure) { _ = HDate.shortKislev(HDate.maxYear + 1) }
        await #expect(processExitsWith: .failure) { _ = HEvent.allHolidays(forYear: HDate.maxYear) }
        await #expect(processExitsWith: .failure) { _ = Sedra(year: 0, inIsrael: false) }
        await #expect(processExitsWith: .failure) { _ = Sedra(year: HDate.maxYear + 1, inIsrael: false) }
    }

    @Test func hebrew2absTrapsOutsideSupportedRange() async {
        await #expect(processExitsWith: .failure) { _ = hebrewToRataDie(year: 0, month: .elul, day: 29) }
        await #expect(processExitsWith: .failure) { _ = hebrewToRataDie(year: HDate.maxYear + 1, month: .tishrei, day: 1) }
        await #expect(processExitsWith: .failure) { _ = hebrewToRataDie(year: 1, month: .tishrei, day: 0) }
        await #expect(processExitsWith: .failure) { _ = hebrewToRataDie(year: 5785, month: .tishrei, day: .min) }
        await #expect(processExitsWith: .failure) { _ = hebrewToRataDie(year: 5785, month: .tishrei, day: .max) }
        await #expect(processExitsWith: .failure) { _ = hebrewToRataDie(year: HDate.maxYear, month: .elul, day: 30) }
    }

    @Test func gregorianHelpersTrapOutsideSupportedRange() async {
        await #expect(processExitsWith: .failure) {
            _ = rataDieToGregorian(HDate.minRataDieDay - 1, calendar: Calendar(identifier: .gregorian))
        }
        await #expect(processExitsWith: .failure) {
            // Within Int32, but past what Foundation's calendar can build.
            _ = rataDieToGregorian(.max, calendar: Calendar(identifier: .gregorian))
        }
        await #expect(processExitsWith: .failure) {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "UTC")!
            _ = gregorianToRataDie(date: DateComponents(calendar: calendar, era: 0, year: 4000, month: 1, day: 1).date!,
                         calendar: calendar)
        }
        await #expect(processExitsWith: .failure) {
            // About 1 million years BCE, where Foundation's components are unusable.
            _ = gregorianToRataDie(date: Date(timeIntervalSince1970: -1_000_000 * 365.2425 * 86400))
        }
        await #expect(processExitsWith: .failure) {
            // Past Int32 day numbers.
            _ = gregorianToRataDie(date: Date(timeIntervalSince1970: 7_000_000 * 365.2425 * 86400))
        }
        await #expect(processExitsWith: .failure) {
            // Within Int32, but past Foundation's calendar, which returns wrong components.
            _ = gregorianToRataDie(date: Date(timeIntervalSince1970: 3_000_000 * 365.2425 * 86400))
        }
    }

    @Test func sedraLookupTrapsOutsideSupportedRange() async {
        await #expect(processExitsWith: .failure) {
            _ = Sedra(year: 5785, inIsrael: false).parsha(onRataDie: .min, language: .en)
        }
        await #expect(processExitsWith: .failure) {
            _ = Sedra(year: 5785, inIsrael: false).parsha(onRataDie: .max, language: .en)
        }
        await #expect(processExitsWith: .failure) {
            // The following Saturday is after 29 Elul 65535.
            _ = Sedra(year: 5785, inIsrael: false).parsha(on: HDate(rataDieDay: HDate.maxRataDieDay))
        }
    }

    @Test(arguments: [HDate.minRataDieDay, -1_000_000, -8, -5, -1, 0, 1, 6, 739162, HDate.maxRataDieDay])
    func dayOfWeekArithmetic(absdate: Int32) throws {
        // Absolute day 1 (1 January 1 CE) was a Monday, so day 0 was a Sunday.
        let expected = DayOfWeek(rawValue: Int(((absdate % 7) + 7) % 7))!
        #expect(HDate(rataDieDay: absdate).dayOfWeek == expected)
        for dow in DayOfWeek.allCases {
            let onOrBefore = rataDieOnOrBefore(dow, absdate)
            #expect(onOrBefore <= absdate && absdate - onOrBefore < 7)
            if onOrBefore >= HDate.minRataDieDay {
                #expect(HDate(rataDieDay: onOrBefore).dayOfWeek == dow)
            }
        }
    }

    @Test(arguments: [1, 2, 3000, 3761])
    func earlyYears(year: Int) throws {
        // Rosh Hashana on or before absolute day 0 used to crash these
        #expect(!HEvent.allHolidays(forYear: year).isEmpty)
        #expect(Sedra(year: year, inIsrael: false).date(ofParsha: 0) != nil)
    }

    @Test func concurrentCreation() async {
        // Used to crash: elapsedDays() cached in a Dictionary mutated
        // without synchronization.
        await withTaskGroup(of: Void.self) { group in
            for i in 0..<64 {
                group.addTask {
                    for year in (5700 + i * 5)...(5700 + i * 5 + 40) {
                        let hd = HDate(year: year, month: .tishrei, day: 1)
                        #expect(HDate(rataDieDay: hd.rataDieDay).year == year)
                    }
                }
            }
        }
    }
}
