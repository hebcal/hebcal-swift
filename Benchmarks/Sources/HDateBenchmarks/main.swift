import Foundation
import Hebcal
#if canImport(Darwin)
import Darwin
#else
// glibc declares this in <malloc.h>, which the Glibc module does not export.
@_silgen_name("malloc_usable_size")
func malloc_usable_size(_ ptr: UnsafeMutableRawPointer?) -> Int
#endif

/// Bytes the allocator reserved for an object (its size class), which is what
/// each instance actually costs on the heap.
func heapSize(_ object: AnyObject) -> Int {
    let p = Unmanaged.passUnretained(object).toOpaque()
    #if canImport(Darwin)
    return malloc_size(p)
    #else
    return malloc_usable_size(p)
    #endif
}

// Inputs are all valid, so `try!` never traps here; it keeps the timed loops
// free of error-handling code paths that a caller with valid data would elide.
//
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
let startAbs = try! HDate(yy: 5000, mm: .TISHREI, dd: 1).abs()
let endAbs = try! HDate(yy: 6000, mm: .TISHREI, dd: 1).abs()
let dayCount = Int(endAbs - startAbs)

// The same days as (year, month, day) triples.
let triples: [(Int, HebrewMonth, Int)] = (startAbs..<endAbs).map {
    let h = try! HDate(absdate: $0)
    return (h.yy, h.mm, h.dd)
}

let years = (1...10_000).shuffled()

print("Hebcal HDate benchmarks (\(dayCount) days, \(years.count) years)")
print("HDate heap allocation".padding(toLength: 44, withPad: " ", startingAt: 0)
      + String(format: "%10d bytes", heapSize(try! HDate(yy: 5785, mm: .TISHREI, dd: 1))))

measure("HDate(absdate:)", ops: dayCount) {
    var sum = 0
    for abs in startAbs..<endAbs {
        let h = try! HDate(absdate: abs)
        sum &+= h.dd &+ h.mm.rawValue &+ h.yy
    }
    return sum
}

measure("HDate(yy:mm:dd:)", ops: triples.count) {
    var sum = 0
    for (y, m, d) in triples {
        sum &+= Int(try! HDate(yy: y, mm: m, dd: d).abs())
    }
    return sum
}

measure("hebrew2abs(year:month:day:)", ops: triples.count) {
    var sum = 0
    for (y, m, d) in triples {
        sum &+= Int(try! hebrew2abs(year: y, month: m, day: d))
    }
    return sum
}

measure("HDate.next() (walk 1000 years)", ops: dayCount) {
    var h = try! HDate(absdate: startAbs)
    for _ in 0..<dayCount {
        h = try! h.next()
    }
    return h.dd
}

measure("daysInYear(year:)", ops: years.count, rounds: 50) {
    var sum = 0
    for y in years {
        sum &+= try! daysInYear(year: y)
    }
    return sum
}

measure("daysInMonth(month:year:) x13", ops: years.count * 13, rounds: 20) {
    var sum = 0
    for y in years {
        for m in HebrewMonth.allCases {
            sum &+= try! daysInMonth(month: m, year: y)
        }
    }
    return sum
}

measure("isLeapYear(year:)", ops: years.count, rounds: 50) {
    var sum = 0
    for y in years {
        blackHole(isLeapYear(year: y))
        sum &+= 1
    }
    return sum
}

let holidayYears = 5700..<5900
measure("getAllHolidaysForYear(year:)", ops: holidayYears.count, rounds: 5) {
    var sum = 0
    for y in holidayYears {
        sum &+= try! getAllHolidaysForYear(year: y).count
    }
    return sum
}

measure("Sedra(year:il:)", ops: holidayYears.count, rounds: 5) {
    var sum = 0
    for y in holidayYears {
        blackHole(try! Sedra(year: y, il: false))
        sum &+= 1
    }
    return sum
}
