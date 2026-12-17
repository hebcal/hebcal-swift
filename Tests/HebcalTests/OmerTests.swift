import Foundation
import Testing
@testable import Hebcal

struct OmerTests {
    static let days = Array(1...49)

    /// The Omer event for `omerDay` in 5785, starting 16 Nisan.
    static func event(_ omerDay: Int) -> OmerEvent {
        let first = HDate(year: 5785, month: .nisan, day: 16)
        return OmerEvent(hdate: HDate(rataDieDay: first.rataDieDay + Int32(omerDay - 1)), omerDay: omerDay)
    }

    @Test(arguments: days)
    func render(day: Int) {
        let ev = Self.event(day)
        let i = day - 1
        #expect(ev.render(language: .en) == OmerFixtures.en[i])
        #expect(ev.render(language: .ashkenazi) == OmerFixtures.en[i])
        #expect(ev.render() == OmerFixtures.en[i])
        #expect(ev.render(language: .heNikud) == OmerFixtures.he[i])
        #expect(ev.render(language: .he) == OmerFixtures.heNoNikud[i])
        #expect(ev.renderBrief(language: .en) == OmerFixtures.brief[i])
        #expect(ev.renderBrief(language: .heNikud) == OmerFixtures.briefHe[i])
        #expect(ev.renderBrief(language: .he) == OmerFixtures.briefHeNN[i])
    }

    @Test(arguments: days)
    func sefira(day: Int) {
        let ev = Self.event(day)
        let i = day - 1
        #expect(ev.sefira() == OmerFixtures.sefEn[i])
        #expect(ev.sefira(language: .en) == OmerFixtures.sefEn[i])
        #expect(ev.sefira(language: .he) == OmerFixtures.sefHe[i])
        #expect(ev.sefira(language: .translit) == OmerFixtures.sefTr[i])
    }

    @Test(arguments: days)
    func todayIs(day: Int) {
        let ev = Self.event(day)
        let i = day - 1
        #expect(ev.todayIs(language: .en) == OmerFixtures.todayEn[i])
        #expect(ev.todayIs(language: .ashkenazi) == OmerFixtures.todayEn[i])
        #expect(ev.todayIs(language: .heNikud) == OmerFixtures.todayHe[i])
        #expect(ev.todayIs(language: .he) == OmerFixtures.todayHeNN[i])
    }

    /// Compares Unicode scalars, not just canonical equivalence, so the output
    /// matches @hebcal/core byte for byte.
    @Test(arguments: days)
    func hebrewScalarsMatch(day: Int) {
        let ev = Self.event(day)
        let i = day - 1
        #expect(Array(ev.todayIs(language: .heNikud).unicodeScalars) == Array(OmerFixtures.todayHe[i].unicodeScalars))
        #expect(Array(ev.sefira(language: .he).unicodeScalars) == Array(OmerFixtures.sefHe[i].unicodeScalars))
        #expect(Array(ev.anaBekoachWord.unicodeScalars) == Array(OmerFixtures.ana[i].unicodeScalars))
    }

    @Test(arguments: days)
    func weeksEmojiAndWords(day: Int) {
        let ev = Self.event(day)
        let i = day - 1
        #expect(ev.weeks == OmerFixtures.weeks[i])
        #expect(ev.daysWithinWeeks == OmerFixtures.daysWithinWeeks[i])
        #expect(ev.emoji == OmerFixtures.emoji[i])
        #expect(ev.lamnatzeachWord == OmerFixtures.word[i])
        #expect(ev.lamnatzeachLetter == OmerFixtures.letter[i])
        #expect(ev.anaBekoachWord == OmerFixtures.ana[i])
        #expect(ev.url == URL(string: "https://www.hebcal.com/omer/5785/\(day)"))
    }

    @Test func examples() {
        let ev = OmerEvent(hdate: HDate(year: 5784, month: .nisan, day: 16), omerDay: 1)
        #expect(ev.render(language: .en) == "1st day of the Omer")
        #expect(ev.render(language: .heNikud) == "א׳ בָּעוֹמֶר")
        #expect(ev.sefira(language: .translit) == "Chesed sheb'Chesed")
        #expect(ev.todayIs(language: .en) == "Today is 1 day of the Omer")
        #expect(ev.desc == "Omer 1")
        #expect(ev.flags == .omerCount)

        let day8 = OmerEvent(hdate: HDate(year: 5784, month: .nisan, day: 23), omerDay: 8)
        #expect(day8.sefira(language: .en) == "Lovingkindness within Might")
        #expect(day8.sefira(language: .he) == "חֶֽסֶד שֶׁבִּגְבוּרָה")
        #expect(day8.sefira(language: .translit) == "Chesed shebiGevurah")

        let day10 = OmerEvent(hdate: HDate(year: 5784, month: .nisan, day: 25), omerDay: 10)
        #expect(day10.todayIs(language: .en) == "Today is 10 days, which are 1 week and 3 days of the Omer")
        #expect(day10.todayIs(language: .heNikud) == "הַיּוֹם עֲשָׂרָה יָמִים, שֶׁהֵם שָׁבֽוּעַ אֶחָד וּשְׁלוֹשָׁה יָמִים לָעֽוֹמֶר")
    }

    @Test func toHEvent() {
        let hev = HEvent(Self.event(37))
        #expect(hev.desc == "Omer 37")
        #expect(hev.flags == .omerCount)
        #expect(hev.emoji == "㊲")
        #expect(hev.hdate == HDate(year: 5785, month: .iyyar, day: 22))
    }

    @Test func initFromHDate() {
        #expect(OmerEvent(hdate: HDate(year: 5784, month: .nisan, day: 15)) == nil)
        #expect(OmerEvent(hdate: HDate(year: 5784, month: .nisan, day: 16))?.omer == 1)
        #expect(OmerEvent(hdate: HDate(year: 5784, month: .iyyar, day: 18))?.omer == 33)
        #expect(OmerEvent(hdate: HDate(year: 5784, month: .sivan, day: 5))?.omer == 49)
        #expect(OmerEvent(hdate: HDate(year: 5784, month: .sivan, day: 6)) == nil)
        #expect(OmerEvent(hdate: HDate(year: 5784, month: .tishrei, day: 1)) == nil)
    }

    @Test(arguments: [0, 50, -1])
    func validatingOmerDay(day: Int) {
        let hdate = HDate(year: 5785, month: .nisan, day: 16)
        #expect(throws: OmerError.dayOutOfRange) {
            try OmerEvent(hdate: hdate, validatingOmerDay: day)
        }
    }

    @Test func urlOutOfRange() {
        #expect(OmerEvent(hdate: HDate(year: 4999, month: .nisan, day: 16), omerDay: 1).url == nil)
        #expect(OmerEvent(hdate: HDate(year: 6760, month: .nisan, day: 16), omerDay: 1).url == nil)
        #expect(OmerEvent(hdate: HDate(year: 6759, month: .nisan, day: 16), omerDay: 1).url != nil)
    }
}
