//
//  Sedra.swift
//  
//
//  Created by Michael Radwin on 8/17/21.
//

import Foundation

/// Whether Cheshvan and Kislev are both short (29 days), regular (29 and 30), or both long (30).
private enum YearType {
    case incomplete, regular, complete
}

private let parshaNames = [
    "Bereshit",
    "Noach",
    "Lech-Lecha",
    "Vayera",
    "Chayei Sara",
    "Toldot",
    "Vayetzei",
    "Vayishlach",
    "Vayeshev",
    "Miketz",
    "Vayigash",
    "Vayechi",
    "Shemot",
    "Vaera",
    "Bo",
    "Beshalach",
    "Yitro",
    "Mishpatim",
    "Terumah",
    "Tetzaveh",
    "Ki Tisa",
    "Vayakhel",
    "Pekudei",
    "Vayikra",
    "Tzav",
    "Shmini",
    "Tazria",
    "Metzora",
    "Achrei Mot",
    "Kedoshim",
    "Emor",
    "Behar",
    "Bechukotai",
    "Bamidbar",
    "Nasso",
    "Beha'alotcha",
    "Sh'lach",
    "Korach",
    "Chukat",
    "Balak",
    "Pinchas",
    "Matot",
    "Masei",
    "Devarim",
    "Vaetchanan",
    "Eikev",
    "Re'eh",
    "Shoftim",
    "Ki Teitzei",
    "Ki Tavo",
    "Nitzavim",
    "Vayeilech",
    "Ha'azinu",

]

/*
 let RH = "Rosh Hashana" // 0
 let YK = "Yom Kippur" // 1
 
 let SUKKOT = "Sukkot" // 0
 let CHMSUKOT = "Sukkot Shabbat Chol ha-Moed" // 0
 let SHMINI = "Shmini Atzeret" // 0
 let EOY = CHMSUKOT // always Sukkot day 3, 5 or 6
 
 let PESACH = "Pesach" // 25
 let PESACH1 = "Pesach I"
 let CHMPESACH = "Pesach Shabbat Chol ha-Moed" // 25
 let PESACH7 = "Pesach VII" // 25
 let PESACH8 = "Pesach VIII"
 let SHAVUOT = "Shavuot" // 33
 */

/// Marks a week in which parsha `n` is read together with parsha `n + 1`.
private func D(_ n: Int) -> Int {
    return -n
}

private func isValidDouble(_ n: Int) -> Bool {
    switch n {
    case -21, -26, -28, -31, -38, -41, -50: return true
    default: return false
    }
}

/*
 * These indices were originally included in the emacs 19 distribution.
 * These arrays determine the correct indices into the parsha names
 * -1 means no parsha that week.
 */
private let Sat_short = [
    -1, 52, -1, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16,
    17, 18, 19, 20, D(21), 23, 24, -1, 25, D(26), D(28), 30, D(31), 33, 34, 35, 36, 37, 38, 39, 40, D(41), 43, 44, 45, 46, 47,
    48, 49, 50 ]

private let Sat_long = [
    -1, 52, -1, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16,
    17, 18, 19, 20, D(21), 23, 24, -1, 25, D(26), D(28), 30, D(31), 33, 34, 35, 36, 37, 38, 39, 40, D(41), 43, 44, 45, 46, 47,
    48, 49, D(50) ]

private let Mon_short = [
    51, 52, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17,
    18, 19, 20, D(21), 23, 24, -1, 25, D(26), D(28), 30, D(31), 33, 34, 35, 36, 37, 38, 39, 40, D(41), 43, 44, 45, 46, 47, 48,
    49, D(50) ]

private let Mon_long = [
    51, 52, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, D(21), 23, 24, -1, 25, D(26), D(28),
    30, D(31), 33, -1, 34, 35, 36, 37, D(38), 40, D(41), 43, 44, 45, 46, 47, 48, 49, D(50) ]

private let Thu_normal = [
    52, -1, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17,
    18, 19, 20, D(21), 23, 24, -1, -1, 25, D(26), D(28), 30, D(31), 33, 34, 35, 36, 37, 38, 39, 40, D(41), 43, 44, 45, 46, 47,
    48, 49, 50 ]
private let Thu_normal_Israel = [
    52, -1, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15,
    16, 17, 18, 19, 20, D(21), 23, 24, -1, 25, D(26), D(28), 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, D(41), 43, 44, 45,
    46, 47, 48, 49, 50 ]

private let Thu_long = [
    52, -1, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17,
    18, 19, 20, 21, 22, 23, 24, -1, 25, D(26), D(28), 30, D(31), 33, 34, 35, 36, 37, 38, 39, 40, D(41), 43, 44, 45, 46, 47,
    48, 49, 50 ]

private let Sat_short_leap = [
    -1, 52, -1, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15,
    16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, -1, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, D(41),
    43, 44, 45, 46, 47, 48, 49, D(50) ]

private let Sat_long_leap = [
    -1, 52, -1, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15,
    16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, -1, 28, 29, 30, 31, 32, 33, -1, 34, 35, 36, 37, D(38), 40, D(41),
    43, 44, 45, 46, 47, 48, 49, D(50) ]

private let Mon_short_leap = [
    51, 52, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16,
    17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, -1, 28, 29, 30, 31, 32, 33, -1, 34, 35, 36, 37, D(38), 40, D(41), 43,
    44, 45, 46, 47, 48, 49, D(50) ]

private let Mon_short_leap_Israel = [
    51, 52, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, -1, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40,
    D(41), 43, 44, 45, 46, 47, 48, 49, D(50) ]

private let Mon_long_leap = [
    51, 52, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16,
    17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, -1, -1, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, D(41),
    43, 44, 45, 46, 47, 48, 49, 50 ]
private let Mon_long_leap_Israel = [
    51, 52, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, -1, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40,
    41, 42, 43, 44, 45, 46, 47, 48, 49, 50 ]

private let Thu_short_leap = [
    52, -1, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16,
    17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, -1, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42,
    43, 44, 45, 46, 47, 48, 49, 50 ]

private let Thu_long_leap = [
    52, -1, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16,
    17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, -1, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42,
    43, 44, 45, 46, 47, 48, 49, D(50) ]

private func getSedraArray(leap: Bool, rhDay: DayOfWeek, yearType: YearType, il: Bool) -> [Int] {
    switch (leap, rhDay, yearType) {
    case (false, .saturday, .incomplete): return Sat_short
    case (false, .saturday, .complete): return Sat_long
    case (false, .monday, .incomplete): return Mon_short
    case (false, .monday, .complete): return il ? Mon_short : Mon_long
    case (false, .tuesday, .regular): return il ? Mon_short : Mon_long
    case (false, .thursday, .regular): return il ? Thu_normal_Israel : Thu_normal
    case (false, .thursday, .complete): return Thu_long

    case (true, .saturday, .incomplete): return Sat_short_leap
    case (true, .saturday, .complete): return il ? Sat_short_leap : Sat_long_leap
    case (true, .monday, .incomplete): return il ? Mon_short_leap_Israel : Mon_short_leap
    case (true, .monday, .complete): return il ? Mon_long_leap_Israel : Mon_long_leap
    case (true, .tuesday, .regular): return il ? Mon_long_leap_Israel : Mon_long_leap
    case (true, .thursday, .incomplete): return Thu_short_leap
    case (true, .thursday, .complete): return Thu_long_leap

    default:
        // The 14 cases above are the only year types the calendar rules allow
        fatalError("improper sedra year type calculated \(leap) \(rhDay) \(yearType) \(il)")
    }
}

/// The weekly Torah portions (parshiot) read on Saturdays of one Hebrew year.
public struct Sedra: Sendable {
    /// The untranslated parsha names, in order from Bereshit (0) to
    /// Vezot Haberakhah (53).
    public static let parshiot: [String] = parshaNames

    let year: Int
    let inIsrael: Bool
    let firstSaturday: Int32
    let theSedraArray: [Int]

    /// The Torah reading schedule of the Hebrew `year`, for Israel or the Diaspora.
    ///
    /// - Precondition: `year` is in `1...HDate.maxYear`.
    public init(year: Int, inIsrael: Bool) {
        self.year = year
        self.inIsrael = inIsrael
        let yearLength = HDate.daysInYear(year)
        let longC = yearLength % 10 == 5   // HDate.longCheshvan(_:)
        let shortK = yearLength % 10 == 3  // HDate.shortKislev(_:)
        let yearType: YearType = (longC && !shortK) ? .complete
            : (!longC && shortK) ? .incomplete
            : .regular
        let rh = hebrewToRataDie(year: year, month: .tishrei, day: 1)
        let rhDay = DayOfWeek(rawValue: dayOfWeekIndex(rh))!
        firstSaturday = rataDieOnOrBefore(.saturday, rh + 6)
        theSedraArray = getSedraArray(leap: HDate.isLeapYear(year), rhDay: rhDay, yearType: yearType,
                                      il: inIsrael)
    }

    /// The parsha read on the Saturday on or after `hdate`, translated to `language`,
    /// e.g. "Vayakhel-Pekudei". Returns `nil` when a holiday's reading replaces it.
    ///
    /// `hdate` may be in another year; that year's schedule is then used.
    ///
    /// - Precondition: The following Saturday is not after 29 Elul ``HDate/maxYear``.
    public func parsha(on hdate: HDate, language: TranslationLanguage = .en) -> String? {
        return parsha(onRataDie: hdate.rataDieDay, language: language)
    }

    /// ``parsha(on:language:)`` for a Rata Die day number.
    func parsha(onRataDie rataDie: Int32, language: TranslationLanguage) -> String? {
        precondition(rataDie >= HDate.minRataDieDay, "Sedra: Rata Die day \(rataDie) is before 1 Tishrei 1")
        precondition(rataDie <= HDate.maxRataDieDay,
                     "Sedra: Rata Die day \(rataDie) is after 29 Elul \(HDate.maxYear)")
        let saturday = rataDieOnOrBefore(.saturday, rataDie + 6)
        let weekNum = Int((saturday - firstSaturday) / 7)
        guard (0..<theSedraArray.count).contains(weekNum) else {
            // Another year's reading: go straight to the year of that Saturday.
            let otherYear = HDate(rataDieDay: saturday).year
            guard otherYear != year else {
                return nil  // unreachable: every Saturday of `year` is in theSedraArray
            }
            return Sedra(year: otherYear, inIsrael: inIsrael).parsha(onRataDie: rataDie, language: language)
        }
        let index = theSedraArray[weekNum]
        switch index {
        case -1:
            return nil
        case 0...:
            return lookupTranslation(parshaNames[index], language: language)
        default:
            // A doubled parsha: -n means parshiot n and n + 1
            let p1 = -index
            return lookupTranslation(parshaNames[p1], language: language) +
                lookupTranslation("-", language: language) +
                lookupTranslation(parshaNames[p1 + 1], language: language)
        }
    }

    /// The Saturday on which parsha number `parsha` (0 = Bereshit, an index into
    /// ``parshiot``) is read this year, or a doubled parsha given as `-n` (e.g. -21
    /// for Vayakhel-Pekudei). Returns `nil` if it isn't read on its own that year.
    public func date(ofParsha parsha: Int) -> HDate? {
        if parsha > 53 || (parsha < 0 && !isValidDouble(parsha)) {
            return nil
        }
        guard let idx = theSedraArray.firstIndex(of: parsha) else {
            return nil
        }
        return HDate(rataDieDay: firstSaturday + Int32(idx * 7))
    }
}
