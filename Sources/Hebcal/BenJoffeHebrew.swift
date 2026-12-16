// MIT License
//
// Copyright (c) 2026 - Ben Joffe <https://www.benjoffe.com/>
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

// Swift port of Ben Joffe's fast Hebrew calendar algorithm.
//
// Article: https://www.benjoffe.com/fast-hebrew-date
// Source:  https://github.com/benjoffe/fast-world-calendars/blob/main/hebrew/algorithms/benjoffe.hpp
//
// This file is distributed under the MIT License above, separately from the
// rest of Hebcal. It is a line-by-line port of the C++ `hebrew_benjoffe`
// struct (conversion functions only; the date-manipulation helpers are not
// ported). The C++ relies on unsigned 32-bit wrap-around, so the port uses
// `UInt32` with the wrapping operators (`&+`, `&-`, `&*`) throughout, and
// `Int32(bitPattern:)` / `UInt32(bitPattern:)` where the C++ casts.
//
// Months use "civil" numbering: Tishrei = 1 ... Adar = 6 ... Elul = 12;
// in a leap year Adar I = 6, Adar II = 7 ... Elul = 13.
//
// Day numbers are rata die (R.D. 1 = 1 January 1 proleptic Gregorian).

enum BenJoffeHebrew {

    // MARK: Constants

    /// The day before 1 Tishri 1 AM (which is RD -1373427).
    static let epoch: Int32 = -1373428

    /// Chalakim per day (per definition).
    static let cpDay: UInt32 = 24 * 1080 // 25920
    /// Excess chalakim per lunar month above 29 days (per definition).
    static let mFrac: UInt32 = 12 * 1080 + 793 // 13753
    /// Whole weeks, measured in days of 2^16 months of excess chalakim.
    static let chRem: UInt32 = (mFrac << 16) / (cpDay * 7) * 7 // 34769

    /// Fixed-point multiplier to estimate a year from a day.
    /// 235 months per 19 years; 29 days and `mFrac` parts per month.
    static let yearNum: UInt64 = 235 * (29 * UInt64(cpDay) + UInt64(mFrac))
    static let yearDen: UInt64 = 19 * UInt64(cpDay)
    static let dToYear: UInt32 = UInt32((yearDen << 40) / yearNum + 1)

    /// `cyclesM` and `cyclesD` relate to the periods separating Hebrew calendar
    /// years that begin on a Monday with `d_r = 0`. There are 47 such years per
    /// full cycle of the Hebrew calendar; 9 cycles puts everything needed into
    /// the positive domain.
    static let cycles: UInt32 = 47 * 9
    static let cyclesM: UInt32 = 181440 * 19
    static let cyclesD: UInt32 = 5358031

    /// Shift the epoch back to Hebrew year -8031 - cyclesM * cycles / 235. Such a
    /// year starts on a Monday with `d_r = 0`, which removes the need for any
    /// additive constants in the chalakim calculation.
    static let shiftM: UInt32 = 1887378 + cyclesM * cycles // 1,460,120,658
    static let shiftD: UInt32 = 2933804 + cyclesD * cycles // 2,269,380,917

    // MARK: Helper math functions

    /// Faster `d % 7`, accurate for `d` in 0...178,956,972.
    /// See: https://www.benjoffe.com/fast-day-of-week#fn=u32_narrow
    @inline(__always)
    static func fastMod7(_ d: UInt32) -> UInt32 {
        let m: UInt32 = UInt32((UInt64(1) << 32) / 7 + 1) // 613,566,757
        return (d &* m) >> 29 // top 3 bits
    }

    /// Faster `x / 19`, accurate over ~88% of the 32-bit range.
    @inline(__always)
    static func fastDiv19(_ x: UInt32) -> UInt32 {
        let m: UInt64 = (UInt64(1) << 35) / 19 + 1 // 1,808,407,283
        return UInt32(truncatingIfNeeded: (UInt64(x) &* m) >> 35)
    }

    // MARK: Helper utility functions

    /// Days from `epoch` to the first day of `year`.
    @inline(__always)
    static func yearToRd(_ year: Int32) -> Int32 {
        // Metonic cycle (235 months per 19 years):
        let m = UInt32(bitPattern: year) &* 235 &+ shiftM
        let mon = fastDiv19(m)
        let mR = m &- 19 &* mon

        // Chalakim cycle:
        let mhi = mon >> 16 // upper 16 bits
        let d = mon &* mFrac &- mhi &* (chRem &* cpDay)
        let dD = d / cpDay
        let dR = d % cpDay

        // Weekday cycle (Mon..Sun -> 0..6):
        let weekday = fastMod7(mon &+ dD)

        // Molad (lunar logic), only for Mon/Tue but always check both:
        let monBump: UInt32 = (mR < 7 && dR >= 23269) ? 1 : 0
        let tueBump: UInt32 = (mR < 12 && dR >= 16404) ? 2 : 0

        // Shift by weekday or lunar logic:
        let wkdBump: UInt32 = 1 &- (weekday % 2)
        let molBump = weekday != 0 ? tueBump : monBump
        let bump = weekday > 1 ? wkdBump : molBump

        // Day constructed off the critical path:
        let day = mon &* 29 &+ mhi &* chRem &+ dD

        // Combine results:
        return Int32(bitPattern: day &- shiftD &+ bump)
    }

    /// Converts a rata die and year to a 0-based day of the year. If `year` is
    /// correct the result is in `0..<yearSize`; if `rd` fell in the year before,
    /// the result wraps around to a large value (2^32 - 1 - k, where k < 385).
    @inline(__always)
    static func rdYearToDoy(_ rd: Int32, _ year: Int32) -> UInt32 {
        return UInt32(bitPattern: rd) &- UInt32(bitPattern: epoch) &- UInt32(bitPattern: yearToRd(year))
    }

    /// Rata die to Hebrew `year`, year length `len` and 0-based day of year `doy`.
    @inline(__always)
    static func rdToYearLenDoy(_ rd: Int32) -> (year: Int32, len: UInt32, doy: UInt32) {
        // Estimate the year. It may undershoot slightly (corrected below) but
        // never overshoots. SHIFT = 962873.
        let shift = Int32(truncatingIfNeeded: ((347 - Int64(epoch)) * Int64(dToYear)) >> 32)
        let offset = Int32(truncatingIfNeeded: (Int64(rd) * Int64(dToYear)) >> 32)
        let estYear = (offset &+ shift) >> 8

        // Branchless and independent, so the compiler can vectorise them.
        let doy0 = rdYearToDoy(rd, estYear)
        let doy1 = rdYearToDoy(rd, estYear &+ 1)

        // Whether the estimated year was one too low (doy1 underflows if not):
        let undershot = doy1 < 385

        let year = estYear &+ (undershot ? 1 : 0)
        let len = doy0 &- doy1
        let doy = undershot ? doy1 : doy0
        return (year, len, doy)
    }

    /// 0-based day of year `doy` and year length `len` to civil month and day.
    ///
    /// Modulus of 256 and 65536 are shifts of 8 and 16, chosen for speed.
    @inline(__always)
    static func monthDay(doy: UInt32, len: UInt32) -> (month: UInt32, day: UInt32) {
        let k: UInt32 = doy < 88 ? 239 : 187
        let p = (len &* k) % 256
        let n = doy &* 2218 &+ 62048 &+ p &* 32
        let mon = n / 65536
        let day = (n % 65536) / 2218 + 1
        return (mon, day)
    }

    // MARK: Main public functions

    /// Converts a rata die to Hebrew year, civil month and day.
    /// Accurate over the full 32-bit range.
    @inline(__always)
    static func fromRd(_ rd: Int32) -> (year: Int32, month: UInt32, day: UInt32) {
        let (year, len, doy) = rdToYearLenDoy(rd)
        let (mon, day) = monthDay(doy: doy, len: len)
        return (year, mon, day)
    }

    /// Hebrew year to year length: 353, 354, 355, 383, 384 or 385.
    @inline(__always)
    static func yearSize(_ year: Int32) -> UInt32 {
        return UInt32(bitPattern: yearToRd(year &+ 1) &- yearToRd(year))
    }

    /// Civil month and year length to days in month.
    ///
    /// Alternates 30, 29, 30, 29... except for these, which are inverted:
    /// month 6 onwards in a leap year; month 2 in a "complete" year (355/385);
    /// month 3 in a "deficient" year (353/383).
    @inline(__always)
    static func monthSize(_ month: UInt32, _ len: UInt32) -> UInt32 {
        // Adjust Adar I onwards
        let leapAdj = month >= 6 && len > 355
        // Anomalous month: 353/383 -> 3, 355/385 -> 2, 354/384 -> 0 (none)
        let typeAdj = month == (len &* 0x4428_0000) >> 30
        return 29 + ((month & 1) ^ (leapAdj || typeAdj ? 1 : 0))
    }

    /// Whether `year` is a leap year (13 months): `(7 * year + 1) mod 19 < 7`.
    /// Accurate for years -536,838,161 ... 536,903,679.
    @inline(__always)
    static func isLeap(_ year: Int32) -> Bool {
        let mul = UInt32((UInt64(7) << 32) / 19)
        let a: UInt32 = 0x1436_0000
        return UInt32(bitPattern: year) &* mul &+ a < mul
    }

    /// Hebrew year, civil month and day to rata die.
    @inline(__always)
    static func toRd(_ year: Int32, _ month: UInt32, _ day: UInt32) -> Int32 {
        // The two calls form the critical path:
        let y = yearToRd(year)
        let len = UInt32(bitPattern: yearToRd(year &+ 1) &- y)

        // `m` computed off the critical path:
        let leap = isLeap(year)
        let m = (month &* 945 &- 926 &+ (leap ? 8 : 0)) / 32

        // `5 - month * 2` computed off the critical path:
        let type = Int32(bitPattern: len) - (leap ? 384 : 354) // -1, 0, +1
        let d = Int32(bitPattern: 5 &- month &* 2) < type
            ? day &+ UInt32(bitPattern: type)
            : day

        // Year + month (absorbs the leap adjustment) + day (absorbs the
        // deficient/complete adjustment); the constant absorbs the 1-indexed day.
        return Int32(bitPattern: UInt32(bitPattern: epoch &- 1) &+ UInt32(bitPattern: y) &+ m &+ d)
    }
}
