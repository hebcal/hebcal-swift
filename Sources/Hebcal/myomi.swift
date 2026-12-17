//
//  Created by Michael J. Radwin on 8/3/22.
//

import Foundation

/// A tractate and the number of mishnayot in each of its chapters.
private struct Tractate {
    let k: String
    let v: [Int8]
}

private let mishnayot: [Tractate] = [
  Tractate(k: "Berakhot", v: [5,8,6,7,5,8,5,8,5]),
  Tractate(k: "Peah", v: [6,8,8,11,8,11,8,9]),
  Tractate(k: "Demai", v: [4,5,6,7,11,12,8]),
  Tractate(k: "Kilayim", v: [9,11,7,9,8,9,8,6,10]),
  Tractate(k: "Sheviit", v: [8,10,10,10,9,6,7,11,9,9]),
  Tractate(k: "Terumot", v: [10,6,9,13,9,6,7,12,7,12,10]),
  Tractate(k: "Maasrot", v: [8,8,10,6,8]),
  Tractate(k: "Maaser Sheni", v: [7,10,13,12,15]),
  Tractate(k: "Challah", v: [9,8,10,11]),
  Tractate(k: "Orlah", v: [9,17,9]),
  Tractate(k: "Bikkurim", v: [11,11,12,5]),
  Tractate(k: "Shabbat", v: [11,7,6,2,4,10,4,7,7,6,6,6,7,4,3,8,8,3,6,5,3,6,5,5]),
  Tractate(k: "Eruvin", v: [10,6,9,11,9,10,11,11,4,15]),
  Tractate(k: "Pesachim", v: [7,8,8,9,10,6,13,8,11,9]),
  Tractate(k: "Shekalim", v: [7,5,4,9,6,6,7,8]),
  Tractate(k: "Yoma", v: [8,7,11,6,7,8,5,9]),
  Tractate(k: "Sukkah", v: [11,9,15,10,8]),
  Tractate(k: "Beitzah", v: [10,10,8,7,7]),
  Tractate(k: "Rosh Hashanah", v: [9,9,8,9]),
  Tractate(k: "Taanit", v: [7,10,9,8]),
  Tractate(k: "Megillah", v: [11,6,6,10]),
  Tractate(k: "Moed Katan", v: [10,5,9]),
  Tractate(k: "Chagigah", v: [8,7,8]),
  Tractate(k: "Yevamot", v: [4,10,10,13,6,6,6,6,6,9,7,6,13,9,10,7]),
  Tractate(k: "Ketubot", v: [10,10,9,12,9,7,10,8,9,6,6,4,11]),
  Tractate(k: "Nedarim", v: [4,5,11,8,6,10,9,7,10,8,12]),
  Tractate(k: "Nazir", v: [7,10,7,7,7,11,4,2,5]),
  Tractate(k: "Sotah", v: [9,6,8,5,5,4,8,7,15]),
  Tractate(k: "Gittin", v: [6,7,8,9,9,7,9,10,10]),
  Tractate(k: "Kiddushin", v: [10,10,13,14]),
  Tractate(k: "Bava Kamma", v: [4,6,11,9,7,6,7,7,12,10]),
  Tractate(k: "Bava Metzia", v: [8,11,12,12,11,8,11,9,13,6]),
  Tractate(k: "Bava Batra", v: [6,14,8,9,11,8,4,8,10,8]),
  Tractate(k: "Sanhedrin", v: [6,5,8,5,5,6,11,7,6,6,6]),
  Tractate(k: "Makkot", v: [10,8,16]),
  Tractate(k: "Shevuot", v: [7,5,11,13,5,7,8,6]),
  Tractate(k: "Eduyot", v: [14,10,12,12,7,3,9,7]),
  Tractate(k: "Avodah Zarah", v: [9,7,10,12,12]),
  Tractate(k: "Avot", v: [18,16,18,22,23,11]),
  Tractate(k: "Horayot", v: [5,7,8]),
  Tractate(k: "Zevachim", v: [4,5,6,6,8,7,6,12,7,8,8,6,8,10]),
  Tractate(k: "Menachot", v: [4,5,7,5,9,7,6,7,9,9,9,5,11]),
  Tractate(k: "Chullin", v: [7,10,7,7,5,7,6,6,8,4,2,5]),
  Tractate(k: "Bekhorot", v: [7,9,4,10,6,12,7,10,8]),
  Tractate(k: "Arakhin", v: [4,6,5,4,6,5,5,7,8]),
  Tractate(k: "Temurah", v: [6,3,5,4,6,5,6]),
  Tractate(k: "Keritot", v: [7,6,10,3,8,9]),
  Tractate(k: "Meilah", v: [4,9,8,6,5,6]),
  Tractate(k: "Tamid", v: [4,5,9,3,6,3,4]),
  Tractate(k: "Middot", v: [9,6,8,7,4]),
  Tractate(k: "Kinnim", v: [4,5,6]),
  Tractate(k: "Kelim", v: [9,8,8,4,11,4,6,11,8,8,9,8,8,8,6,8,17,9,10,7,3,10,5,17,9,9,12,10,8,4]),
  Tractate(k: "Oholot", v: [8,7,7,3,7,7,6,6,16,7,9,8,6,7,10,5,5,10]),
  Tractate(k: "Negaim", v: [6,5,8,11,5,8,5,10,3,10,12,7,12,13]),
  Tractate(k: "Parah", v: [4,5,11,4,9,5,12,11,9,6,9,11]),
  Tractate(k: "Tahorot", v: [9,8,8,13,9,10,9,9,9,8]),
  Tractate(k: "Mikvaot", v: [8,10,4,5,6,11,7,5,7,8]),
  Tractate(k: "Niddah", v: [7,7,7,7,9,14,5,4,11,8]),
  Tractate(k: "Makhshirin", v: [6,11,8,10,11,8]),
  Tractate(k: "Zavim", v: [6,4,3,7,12]),
  Tractate(k: "Tevul Yom", v: [5,8,6,7]),
  Tractate(k: "Yadayim", v: [5,4,5,8]),
  Tractate(k: "Oktzin", v: [6,10,12]),
]

/// Start of the first Mishna Yomi cycle, 20 May 1947.
private let mishnaYomiStart = Int32(gregorianToRataDie(year: 1947, month: 5, day: 20))

public enum MishnaYomiError: Error, Equatable, Sendable {
    /// The date is before the first Mishna Yomi cycle began, on 20 May 1947.
    case beforeCycleBegan
}

private let numMishnayot = 4192
private let numDays = numMishnayot / 2

/// One mishna: its tractate, chapter and number within the chapter.
public struct Mishna: Equatable, Sendable {
    public let tractate: String
    public let chapter: Int
    public let mishna: Int
    public init(tractate: String, chapter: Int, mishna: Int) {
        self.tractate = tractate
        self.chapter = chapter
        self.mishna = mishna
    }
}

/// The two mishnayot studied on one day of the Mishna Yomi cycle.
public struct MishnaYomi: Equatable, Sendable, CustomStringConvertible {
    public let first: Mishna
    public let last: Mishna

    public init(first: Mishna, last: Mishna) {
        self.first = first
        self.last = last
    }

    /// The pair formatted compactly, e.g. "Berakhot 1:1-2",
    /// "Berakhot 2:8-3:1" or "Nedarim 11:12-Nazir 1:1".
    public var description: String {
        let start = "\(first.tractate) \(first.chapter):\(first.mishna)"
        if last.tractate != first.tractate {
            return "\(start)-\(last.tractate) \(last.chapter):\(last.mishna)"
        } else if last.chapter != first.chapter {
            return "\(start)-\(last.chapter):\(last.mishna)"
        } else {
            return "\(start)-\(last.mishna)"
        }
    }
}

/// The pair of mishnayot studied each day of the Mishna Yomi cycle.
public final class MishnaYomiIndex: Sendable {
    let days: [MishnaYomi]

    public init() {
        let all = mishnayot.flatMap { tractate in
            tractate.v.enumerated().flatMap { chapterIndex, count in
                (1...Int(count)).map { mishna in
                    Mishna(tractate: tractate.k, chapter: chapterIndex + 1, mishna: mishna)
                }
            }
        }
        days = (0..<numDays).map { MishnaYomi(first: all[2 * $0], last: all[2 * $0 + 1]) }
    }

    /// The pair of mishnayot studied on `date`.
    ///
    /// - Throws: ``MishnaYomiError/beforeCycleBegan`` before 20 May 1947.
    public func mishnaYomi(on date: Date) throws(MishnaYomiError) -> MishnaYomi {
        let rataDie = gregorianToRataDie(date: date)
        guard rataDie >= mishnaYomiStart else {
            throw .beforeCycleBegan
        }
        return days[Int(rataDie - mishnaYomiStart) % numDays]
    }
}
