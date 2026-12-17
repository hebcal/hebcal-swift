# hebcal-swift

Hebcal is a perpetual Jewish Calendar. This library converts between
Hebrew and Gregorian dates, and generates lists of Jewish holidays for
any year (past, present or future).

Hebcal was created in 1992 by Danny Sadinoff as a Unix/Linux program
written in C, inspired by similar functionality written in Emacs
Lisp. This Swift implementation was released in 2021 by
Michael J. Radwin.

```swift
import Foundation
import Hebcal

let hdate = HDate(date: Date())       // today, in the current calendar
print(hdate)                          // e.g. "26 Kislev 5787"
print(hdate.render(language: .he))    // e.g. "כ״ו כסלו תשפ״ז"

let sedra = Sedra(year: hdate.year, inIsrael: false)
if let parsha = sedra.parsha(on: hdate) {
    print(parsha)                     // e.g. "Miketz"
}

for event in HEvent.holidays(forYear: hdate.year, inIsrael: false) where event.flags.contains(.chag) {
    print(event.hdate.date(), event.desc)
}
```

`HDate` is a small value type (8 bytes). It is `Comparable`, `Hashable`,
`Codable` and `Strideable`, so you can step through dates with ranges and
strides:

```swift
let roshHashana = HDate(year: 5787, month: .tishrei, day: 1)
let yomKippur = HDate(year: 5787, month: .tishrei, day: 10)
for hd in roshHashana...yomKippur {
    print(hd, hd.dayOfWeek)
}
let firstShabbat = roshHashana.onOrAfter(dayOfWeek: .saturday)
for shabbat in stride(from: firstShabbat, to: HDate(year: 5788, month: .tishrei, day: 1), by: 7) {
    print(shabbat, sedra.parsha(on: shabbat) ?? "holiday reading")
}
```

Calendar arithmetic is on `HDate` too: `HDate.isLeapYear(5787)`,
`HDate.daysInYear(5787)`, `HDate.daysInMonth(.kislev, year: 5787)`.
`rataDieDay` gives the Rata Die day number (1 January 1 CE is day 1), and
`HDate(rataDieDay:)` converts back.

`HDate` supports 1 Tishrei 1 through 29 Elul 65535 (`HDate.minRataDieDay` ...
`HDate.maxRataDieDay`). A date outside that range, or a day that isn't in its
month, is a programmer error: the initializers, navigation methods (`next()`,
`previous()`, `onOrAfter(dayOfWeek:)`, `advanced(by:)` ...), `date(in:)`, and
functions that take a year (`HDate.daysInYear(_:)`, `Sedra(year:inIsrael:)`,
`HEvent.holidays(forYear:inIsrael:)` ...) trap with a precondition failure.
For untrusted input, use `HDate(validatingYear:month:day:)` or
`HDate(validatingRataDieDay:)`, which throw `HDateError` instead. Decoding an
out-of-range `HDate` throws `DecodingError.dataCorrupted`.

## Counting the Omer

`OmerEvent` represents one of the 49 days of the Omer (16 Nisan through 5 Sivan).

```swift
import Hebcal

let hdate = HDate(year: 5784, month: .nisan, day: 25)
if let omer = OmerEvent(hdate: hdate) {  // nil outside the Omer
    print(omer.render())                     // 10th day of the Omer
    print(omer.todayIs())                    // Today is 10 days, which are 1 week and 3 days of the Omer
    print(omer.sefira(language: .translit))  // Tiferet shebiGevurah
    print(omer.emoji)                        // ⑩
}
```

It also provides the Hebrew count (`todayIs(language: .heNikud)`), and the day's
word from Psalm 67 (`lamnatzeachWord`), letter from Psalm 67:5
(`lamnatzeachLetter`) and word from Ana BeKoach (`anaBekoachWord`).
`HEvent(omer)` turns it into an event to merge with a holiday list.

## Zmanim Calculations (Shabbat and Havdalah Times)

This library provides functions to calculate Shabbat candle lighting times and Havdalah times based on geographic coordinates and date. Sunrise and sunset are computed with `NOAACalculator`, a Swift port of the NOAA algorithm from the [KosherJava Zmanim API](https://github.com/KosherJava/zmanim), and times are rounded to the minute the same way as [@hebcal/core](https://github.com/hebcal/hebcal-es6).

### Candle Lighting Time

To calculate candle lighting time, use the `Zmanim.candleLighting(on:latitude:longitude:timeZone:minutesBeforeSunset:)` function. Candle lighting is typically 18 minutes before sunset. For Jerusalem, it is 40 minutes before sunset. Pass the offset as `minutesBeforeSunset` (defaults to 18); its sign is ignored, so `40` and `-40` are equivalent.

```swift
import Hebcal
import Foundation // For Date and TimeZone

// Ensure you are using the correct date (Friday for candle lighting)
// For example, December 1st, 2023
var components = DateComponents()
components.year = 2023
components.month = 12
components.day = 1
components.hour = 12 // Noon, to avoid DST issues with the date itself
let calendar = Calendar.current
let fridayDate = calendar.date(from: components)!

// Example for Jerusalem
let jerusalemLatitude = 31.7683
let jerusalemLongitude = 35.2137
let jerusalemTimeZone = TimeZone(identifier: "Asia/Jerusalem")!

let jerusalemCandleLighting = Zmanim.candleLighting(
    on: fridayDate,
    latitude: jerusalemLatitude,
    longitude: jerusalemLongitude,
    timeZone: jerusalemTimeZone,
    minutesBeforeSunset: 40 // Jerusalem's 40-minute custom
)

if let jerusalemTime = jerusalemCandleLighting {
    // Format the date for printing
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    formatter.timeStyle = .medium
    formatter.timeZone = jerusalemTimeZone
    print("Jerusalem Candle Lighting on \(formatter.string(from: fridayDate)): \(formatter.string(from: jerusalemTime))")
    // Example Output: Jerusalem Candle Lighting on Dec 1, 2023: 3:55:00 PM
}

// Example for New York (18 minutes before sunset)
let nyLatitude = 40.7128
let nyLongitude = -74.0060
let nyTimeZone = TimeZone(identifier: "America/New_York")!

let nyCandleLighting = Zmanim.candleLighting(
    on: fridayDate,
    latitude: nyLatitude,
    longitude: nyLongitude,
    timeZone: nyTimeZone,
    minutesBeforeSunset: 18 // Defaults to 18, explicitly shown here
)

if let nyTime = nyCandleLighting {
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    formatter.timeStyle = .medium
    formatter.timeZone = nyTimeZone
    print("New York Candle Lighting on \(formatter.string(from: fridayDate)): \(formatter.string(from: nyTime))")
    // Example Output: New York Candle Lighting on Dec 1, 2023: 4:11:00 PM
}
```

### Havdalah Time

To calculate Havdalah time, use the `Zmanim.havdalah(on:latitude:longitude:timeZone:opinion:)` function. You must specify an `HavdalahOpinion` which determines how Havdalah is calculated:

- `.minutesAfterSunset(minutes: Int)`: Havdalah is a fixed number of minutes after sunset (e.g., 42, 50, or 72 minutes).
- `.degreesBelowHorizon(angle: Double)`: Havdalah is when the sun reaches a specific angle below the horizon (e.g., 7.0833 degrees, 8.5 degrees).

```swift
import Hebcal
import Foundation // For Date and TimeZone

// Ensure you are using the correct date (Saturday for Havdalah)
// For example, December 2nd, 2023
var componentsSat = DateComponents()
componentsSat.year = 2023
componentsSat.month = 12
componentsSat.day = 2
componentsSat.hour = 12 // Noon
let calendarSat = Calendar.current
let saturdayDate = calendarSat.date(from: componentsSat)!

let nyLatitude = 40.7128
let nyLongitude = -74.0060
let nyTimeZone = TimeZone(identifier: "America/New_York")!

// Option 1: Havdalah 42 minutes after sunset
let havdalah42Min = Zmanim.havdalah(
    on: saturdayDate,
    latitude: nyLatitude,
    longitude: nyLongitude,
    timeZone: nyTimeZone,
    opinion: .minutesAfterSunset(minutes: 42)
)

if let havdalah42 = havdalah42Min {
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    formatter.timeStyle = .medium
    formatter.timeZone = nyTimeZone
    print("Havdalah (42 min) in New York on \(formatter.string(from: saturdayDate)): \(formatter.string(from: havdalah42))")
    // Example Output: Havdalah (42 min) in New York on Dec 2, 2023: 5:11:00 PM
}

// Option 2: Havdalah when the sun is 8.5 degrees below the horizon
let havdalah8_5Deg = Zmanim.havdalah(
    on: saturdayDate,
    latitude: nyLatitude,
    longitude: nyLongitude,
    timeZone: nyTimeZone,
    opinion: .degreesBelowHorizon(angle: 8.5)
)

if let havdalah8_5 = havdalah8_5Deg {
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    formatter.timeStyle = .medium
    formatter.timeZone = nyTimeZone
    print("Havdalah (8.5°) in New York on \(formatter.string(from: saturdayDate)): \(formatter.string(from: havdalah8_5))")
    // Example Output: Havdalah (8.5°) in New York on Dec 2, 2023: 5:14:00 PM
}
```

**Note:**
- Always provide an accurate `TimeZone` for the location, as this significantly affects time calculations.
- The `on date:` parameter in these functions is used to determine the day for the solar calculations; the calendar date is taken in the given `timeZone`. Ensure it corresponds to the correct day of the week (Friday for candle lighting, Saturday for Havdalah).
- Calculations for locations in polar regions (where sunset/sunrise might not occur or behave differently) will return `nil` if the requested solar event does not happen or cannot be calculated.
- For other solar times (sunrise, solar noon, dawn/dusk at an arbitrary angle, elevation-adjusted sunrise/sunset), use `AstronomicalCalendar` directly, e.g. `AstronomicalCalendar(geoLocation: GeoLocation(latitude: lat, longitude: lon, elevation: meters, timeZone: tz), date: date).getSunrise()`.

## Upgrading from 1.x

Version 2 renames much of the API to follow the
[Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/):
lowerCamelCase enum cases and flags (`.tishrei`, `.saturday`, `.chag`),
`year`/`month`/`day` for `yy`/`mm`/`dd`, `rataDieDay` for `abs()`, properties
in place of `get…()` methods, and static members in place of free functions
(`HDate.isLeapYear(_:)`, `HEvent.holidays(forYear:inIsrael:)`, `Daf(date:)` ...).
The old names still compile, with a deprecation warning and an Xcode fix-it,
and will be removed in a later release. Two cannot be kept because they now
name properties: call `monthName` and `OmerEvent.url` without parentheses.
Encoded `HDate` JSON is unchanged.

## Performance and third-party code

Hebrew ↔ R.D. conversions use a Swift port of Ben Joffe's fast Hebrew calendar
algorithm ([article](https://www.benjoffe.com/fast-hebrew-date),
[C++ source](https://github.com/benjoffe/fast-world-calendars/blob/main/hebrew/algorithms/benjoffe.hpp)).
The port lives in `Sources/Hebcal/BenJoffeHebrew.swift` and remains under the
MIT License (Copyright (c) 2026 Ben Joffe), as stated at the top of that file.
The rest of Hebcal is GPL-2.0.

Micro-benchmarks are in a separate package:

```sh
cd Benchmarks && swift run -c release
```
