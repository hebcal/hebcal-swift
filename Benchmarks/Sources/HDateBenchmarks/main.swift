import Foundation
import Hebcal

// Each benchmark runs `body` over the whole workload several times and reports
// the best (minimum) time per operation, which is the least noisy statistic for
// short CPU-bound loops.

/// Keeps the optimizer from discarding a benchmark's result.
@_optimize(none)
func blackHole<T>(_ x: T) {}

func measure(_ name: String, ops: Int, rounds: Int = 7, _ body: () -> Int) {
    var best = Double.infinity
    var checksum = 0
    for _ in 0..<rounds {
        let start = DispatchTime.now().uptimeNanoseconds
        checksum &+= body()
        let elapsed = Double(DispatchTime.now().uptimeNanoseconds - start)
        best = min(best, elapsed)
    }
    blackHole(checksum)
    let nsPerOp = best / Double(ops)
    print(name.padding(toLength: 44, withPad: " ", startingAt: 0)
          + String(format: "%10.2f ns/op", nsPerOp))
}

// 1 Tishrei 5000 .. 1 Tishrei 6000 (~365,000 days, 1240 CE .. 2239 CE)
let startAbs = HDate(year: 5000, month: .tishrei, day: 1).rataDieDay
let endAbs = HDate(year: 6000, month: .tishrei, day: 1).rataDieDay
let dayCount = Int(endAbs - startAbs)

// The same days as (year, month, day) triples.
let triples: [(Int, HebrewMonth, Int)] = (startAbs..<endAbs).map {
    let h = HDate(rataDieDay: $0)
    return (h.year, h.month, h.day)
}

let years = (1...10_000).shuffled()

print("Hebcal HDate benchmarks (\(dayCount) days, \(years.count) years)")
print("HDate size (stored inline, no heap)".padding(toLength: 44, withPad: " ", startingAt: 0)
      + String(format: "%10d bytes", MemoryLayout<HDate>.size))

measure("HDate(rataDieDay:)", ops: dayCount) {
    var sum = 0
    for abs in startAbs..<endAbs {
        let h = HDate(rataDieDay: abs)
        sum &+= h.day &+ h.month.rawValue &+ h.year
    }
    return sum
}

measure("HDate(year:month:day:)", ops: triples.count) {
    var sum = 0
    for (y, m, d) in triples {
        sum &+= Int(HDate(year: y, month: m, day: d).rataDieDay)
    }
    return sum
}

measure("HDate.next() (walk 1000 years)", ops: dayCount) {
    var h = HDate(rataDieDay: startAbs)
    for _ in 0..<dayCount {
        h = h.next()
    }
    return h.day
}

measure("HDate range (walk 1000 years)", ops: dayCount) {
    var last = 0
    for h in HDate(rataDieDay: startAbs)..<HDate(rataDieDay: startAbs + Int32(dayCount)) {
        last = h.day
    }
    return last
}

measure("HDate.daysInYear(_:)", ops: years.count, rounds: 50) {
    var sum = 0
    for y in years {
        sum &+= HDate.daysInYear(y)
    }
    return sum
}

measure("HDate.daysInMonth(_:year:) x13", ops: years.count * 13, rounds: 20) {
    var sum = 0
    for y in years {
        for m in HebrewMonth.allCases {
            sum &+= HDate.daysInMonth(m, year: y)
        }
    }
    return sum
}

measure("HDate.isLeapYear(_:)", ops: years.count, rounds: 50) {
    var sum = 0
    for y in years {
        blackHole(HDate.isLeapYear(y))
        sum &+= 1
    }
    return sum
}

let holidayYears = 5700..<5900
measure("HEvent.allHolidays(forYear:)", ops: holidayYears.count, rounds: 5) {
    var sum = 0
    for y in holidayYears {
        sum &+= HEvent.allHolidays(forYear: y).count
    }
    return sum
}

measure("Sedra(year:inIsrael:)", ops: holidayYears.count, rounds: 5) {
    var sum = 0
    for y in holidayYears {
        blackHole(Sedra(year: y, inIsrael: false))
        sum &+= 1
    }
    return sum
}
