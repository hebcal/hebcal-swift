import Foundation
import Testing
@testable import Hebcal

struct LearningScheduleTests {
    static func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        return Calendar.current.date(from: DateComponents(year: year, month: month, day: day))!
    }

    @Test(arguments: [
        (date(1995, 12, 17), Daf(name: "Avodah Zarah", blatt: 68)),
        (date(2020, 6, 18), Daf(name: "Shabbat", blatt: 104)),
        (date(2021, 3, 23), Daf(name: "Shekalim", blatt: 2)),
    ])
    func dafYomiPage(date: Date, expected: Daf) throws {
        #expect(try Daf(date: date) == expected)
    }

    @Test func dafYomiBeforeFirstCycle() {
        #expect(throws: DafYomiError.beforeCycleBegan) {
            try Daf(date: Self.date(1923, 9, 10))
        }
    }

    @Test(arguments: [
        (date(1947, 5, 20), Mishna(tractate: "Berakhot", chapter: 1, mishna: 1),
         Mishna(tractate: "Berakhot", chapter: 1, mishna: 2), "Berakhot 1:1-2"),
        (date(1947, 5, 26), Mishna(tractate: "Berakhot", chapter: 2, mishna: 8),
         Mishna(tractate: "Berakhot", chapter: 3, mishna: 1), "Berakhot 2:8-3:1"),
        (date(1947, 5, 29), Mishna(tractate: "Berakhot", chapter: 3, mishna: 6),
         Mishna(tractate: "Berakhot", chapter: 4, mishna: 1), "Berakhot 3:6-4:1"),
        (date(2022, 8, 1), Mishna(tractate: "Terumot", chapter: 11, mishna: 3),
         Mishna(tractate: "Terumot", chapter: 11, mishna: 4), "Terumot 11:3-4"),
        (date(2024, 4, 5), Mishna(tractate: "Nedarim", chapter: 11, mishna: 12),
         Mishna(tractate: "Nazir", chapter: 1, mishna: 1), "Nedarim 11:12-Nazir 1:1"),
    ])
    func mishnaYomi(date: Date, first: Mishna, last: Mishna, formatted: String) throws {
        let pair = try MishnaYomiIndex().mishnaYomi(on: date)
        #expect(pair.first == first)
        #expect(pair.last == last)
        #expect(pair.description == formatted)
    }

    @Test func mishnaYomiBeforeFirstCycle() {
        // Used to crash with a negative array index.
        #expect(throws: MishnaYomiError.beforeCycleBegan) {
            try MishnaYomiIndex().mishnaYomi(on: Self.date(1947, 5, 19))
        }
    }

    @Test func farFutureDateTraps() async {
        await #expect(processExitsWith: .failure) {
            // Past Int32 day numbers.
            _ = try? Daf(date: Date(timeIntervalSince1970: 7_000_000 * 365.2425 * 86400))
        }
    }

    @Test func dateFoundationCannotRepresentTraps() async {
        await #expect(processExitsWith: .failure) {
            // Within Int32, but past Foundation's calendar, which returns wrong components.
            _ = try? Daf(date: Date(timeIntervalSince1970: 3_000_000 * 365.2425 * 86400))
        }
    }
}
