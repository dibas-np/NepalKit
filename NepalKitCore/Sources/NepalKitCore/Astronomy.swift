// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import Foundation

/// Low-precision solar and lunar positions after Meeus, *Astronomical
/// Algorithms* (2nd ed.), chapters 15, 22, 25 and 47.
///
/// The Sun is good to about 0.01° and the Moon to about 10″, which puts a
/// tithi boundary within a few minutes of an ephemeris.
enum Astronomy {
    static let kathmandu = (latitude: 27.7172, longitude: 85.3240)

    static func julianDay(_ date: Date) -> Double {
        date.timeIntervalSince1970 / 86400 + 2_440_587.5
    }

    static func date(julianDay: Double) -> Date {
        Date(timeIntervalSince1970: (julianDay - 2_440_587.5) * 86400)
    }

    /// Julian centuries of Terrestrial Time since J2000.0.
    static func centuries(julianDayUT jd: Double) -> Double {
        (jd + deltaT(julianDayUT: jd) / 86400 - 2_451_545) / 36525
    }

    /// TT − UT in seconds, from the Espenak–Meeus polynomials for 1900–2050.
    static func deltaT(julianDayUT jd: Double) -> Double {
        let year = 2000 + (jd - 2_451_545) / 365.25
        switch year {
        case ..<1920:
            let t = year - 1900
            return -2.79 + 1.494119 * t - 0.0598939 * t * t + 0.0061966 * pow(t, 3) - 0.000197 * pow(t, 4)
        case ..<1941:
            let t = year - 1920
            return 21.20 + 0.84493 * t - 0.076100 * t * t + 0.0020936 * pow(t, 3)
        case ..<1961:
            let t = year - 1950
            return 29.07 + 0.407 * t - t * t / 233 + pow(t, 3) / 2547
        case ..<1986:
            let t = year - 1975
            return 45.45 + 1.067 * t - t * t / 260 - pow(t, 3) / 718
        case ..<2005:
            let t = year - 2000
            return 63.86 + 0.3345 * t - 0.060374 * t * t + 0.0017275 * pow(t, 3)
                + 0.000651814 * pow(t, 4) + 0.00002373599 * pow(t, 5)
        default:
            let t = year - 2000
            return 62.92 + 0.32217 * t + 0.005589 * t * t
        }
    }

    /// The Sun's apparent tropical longitude in degrees.
    static func sunLongitude(_ t: Double) -> Double {
        let meanLongitude = 280.46646 + 36000.76983 * t + 0.0003032 * t * t
        let anomaly = radians(357.52911 + 35999.05029 * t - 0.0001537 * t * t)
        let center = (1.914602 - 0.004817 * t - 0.000014 * t * t) * sin(anomaly)
            + (0.019993 - 0.000101 * t) * sin(2 * anomaly)
            + 0.000289 * sin(3 * anomaly)
        let node = radians(125.04 - 1934.136 * t)
        return normalized(meanLongitude + center - 0.00569 - 0.00478 * sin(node))
    }

    /// The Moon's tropical longitude in degrees, without nutation. Nutation
    /// moves the Sun and the Moon alike, so the elongation is unaffected.
    static func moonLongitude(_ t: Double) -> Double {
        let meanLongitude = 218.3164477 + 481_267.88123421 * t - 0.0015786 * t * t
            + pow(t, 3) / 538_841 - pow(t, 4) / 65_194_000
        let elongation = 297.8501921 + 445_267.1114034 * t - 0.0018819 * t * t
            + pow(t, 3) / 545_868 - pow(t, 4) / 113_065_000
        let sunAnomaly = 357.5291092 + 35999.0502909 * t - 0.0001536 * t * t + pow(t, 3) / 24_490_000
        let moonAnomaly = 134.9633964 + 477_198.8675055 * t + 0.0087414 * t * t
            + pow(t, 3) / 69699 - pow(t, 4) / 14_712_000
        let latitudeArgument = 93.2720950 + 483_202.0175233 * t - 0.0036539 * t * t
            - pow(t, 3) / 3_526_000 + pow(t, 4) / 863_310_000
        let eccentricity = 1 - 0.002516 * t - 0.0000074 * t * t

        let d = radians(elongation), m = radians(sunAnomaly)
        let mp = radians(moonAnomaly), f = radians(latitudeArgument)
        var sum = 0.0
        for term in moonLongitudeTerms {
            let argument = Double(term.d) * d + Double(term.m) * m + Double(term.mp) * mp + Double(term.f) * f
            let scale = term.m == 0 ? 1 : (abs(term.m) == 1 ? eccentricity : eccentricity * eccentricity)
            sum += Double(term.coefficient) * scale * sin(argument)
        }
        let a1 = radians(119.75 + 131.849 * t)
        let a2 = radians(53.09 + 479_264.290 * t)
        sum += 3958 * sin(a1) + 1962 * sin(radians(meanLongitude) - f) + 318 * sin(a2)
        return normalized(meanLongitude + sum / 1_000_000)
    }

    /// Moon minus Sun, 0 to 360 degrees: 0 is new moon and 180 full moon.
    static func elongation(julianDayUT jd: Double) -> Double {
        let t = centuries(julianDayUT: jd)
        return normalized(moonLongitude(t) - sunLongitude(t))
    }

    /// The Lahiri (Chitrapaksha) ayanamsa in degrees.
    static func ayanamsa(_ t: Double) -> Double {
        23.857092 + 1.396971 * t + 0.000308 * t * t
    }

    static func siderealSunLongitude(julianDayUT jd: Double) -> Double {
        let t = centuries(julianDayUT: jd)
        return normalized(sunLongitude(t) - ayanamsa(t))
    }

    static func siderealMoonLongitude(julianDayUT jd: Double) -> Double {
        let t = centuries(julianDayUT: jd)
        return normalized(moonLongitude(t) - ayanamsa(t))
    }

    /// The last instant at or before `jd` when the elongation was `target`
    /// degrees.
    static func previousElongation(_ target: Double, before jd: Double) -> Double {
        crossing(target, near: jd - normalized(elongation(julianDayUT: jd) - target) / meanDailyElongation)
    }

    /// The first instant after `jd` when the elongation is `target` degrees.
    static func nextElongation(_ target: Double, after jd: Double) -> Double {
        crossing(target, near: jd + normalized(target - elongation(julianDayUT: jd)) / meanDailyElongation)
    }

    /// Newton steps from an estimate within a few days of the crossing.
    private static func crossing(_ target: Double, near estimate: Double) -> Double {
        var day = estimate
        for _ in 0 ..< 8 {
            day -= wrapped(elongation(julianDayUT: day) - target) / meanDailyElongation
        }
        return day
    }

    private static let meanDailyElongation = 360 / 29.530588

    /// Sunrise and sunset at Kathmandu on the civil day that contains `noonUT`,
    /// for the Sun's upper limb with standard refraction.
    static func sunriseAndSunset(nearJulianDay noonUT: Double) -> (rise: Double, set: Double)? {
        guard let rise = solarEvent(nearJulianDay: noonUT, rising: true),
              let set = solarEvent(nearJulianDay: noonUT, rising: false)
        else { return nil }
        return (rise, set)
    }

    private static func solarEvent(nearJulianDay noonUT: Double, rising: Bool) -> Double? {
        let latitude = radians(kathmandu.latitude)
        let altitude = radians(-0.833)
        var event = noonUT + (rising ? -0.25 : 0.25)
        for _ in 0 ..< 4 {
            let t = centuries(julianDayUT: event)
            let longitude = radians(sunLongitude(t))
            let obliquity = radians(23.439291 - 0.0130042 * t)
            let declination = asin(sin(obliquity) * sin(longitude))
            let rightAscension = degrees(atan2(cos(obliquity) * sin(longitude), cos(longitude)))
            let meanLongitude = 280.46646 + 36000.76983 * t
            let equationOfTime = wrapped(meanLongitude - 0.0057183 - rightAscension) / 15 / 24
            let cosHour = (sin(altitude) - sin(latitude) * sin(declination)) / (cos(latitude) * cos(declination))
            guard (-1 ... 1).contains(cosHour) else { return nil }
            let hourAngle = degrees(acos(cosHour)) / 360
            let midnight = (noonUT - 0.5).rounded(.down) + 0.5
            let transit = midnight + 0.5 - kathmandu.longitude / 360 - equationOfTime
            event = transit + (rising ? -hourAngle : hourAngle)
        }
        return event
    }

    static func normalized(_ angle: Double) -> Double {
        let value = angle.truncatingRemainder(dividingBy: 360)
        return value < 0 ? value + 360 : value
    }

    /// An angle in −180 through 180 degrees.
    private static func wrapped(_ angle: Double) -> Double {
        let value = normalized(angle)
        return value > 180 ? value - 360 : value
    }

    static func radians(_ degrees: Double) -> Double { degrees * .pi / 180 }
    static func degrees(_ radians: Double) -> Double { radians * 180 / .pi }
}

private struct MoonTerm {
    let d: Int, m: Int, mp: Int, f: Int, coefficient: Int
    init(_ d: Int, _ m: Int, _ mp: Int, _ f: Int, _ coefficient: Int) {
        (self.d, self.m, self.mp, self.f, self.coefficient) = (d, m, mp, f, coefficient)
    }
}

/// Meeus table 47.A, longitude column, in millionths of a degree.
private let moonLongitudeTerms: [MoonTerm] = [
    MoonTerm(0, 0, 1, 0, 6_288_774), MoonTerm(2, 0, -1, 0, 1_274_027), MoonTerm(2, 0, 0, 0, 658_314),
    MoonTerm(0, 0, 2, 0, 213_618), MoonTerm(0, 1, 0, 0, -185_116), MoonTerm(0, 0, 0, 2, -114_332),
    MoonTerm(2, 0, -2, 0, 58793), MoonTerm(2, -1, -1, 0, 57066), MoonTerm(2, 0, 1, 0, 53322),
    MoonTerm(2, -1, 0, 0, 45758), MoonTerm(0, 1, -1, 0, -40923), MoonTerm(1, 0, 0, 0, -34720),
    MoonTerm(0, 1, 1, 0, -30383), MoonTerm(2, 0, 0, -2, 15327), MoonTerm(0, 0, 1, 2, -12528),
    MoonTerm(0, 0, 1, -2, 10980), MoonTerm(4, 0, -1, 0, 10675), MoonTerm(0, 0, 3, 0, 10034),
    MoonTerm(4, 0, -2, 0, 8548), MoonTerm(2, 1, -1, 0, -7888), MoonTerm(2, 1, 0, 0, -6766),
    MoonTerm(1, 0, -1, 0, -5163), MoonTerm(1, 1, 0, 0, 4987), MoonTerm(2, -1, 1, 0, 4036),
    MoonTerm(2, 0, 2, 0, 3994), MoonTerm(4, 0, 0, 0, 3861), MoonTerm(2, 0, -3, 0, 3665),
    MoonTerm(0, 1, -2, 0, -2689), MoonTerm(2, 0, -1, 2, -2602), MoonTerm(2, -1, -2, 0, 2390),
    MoonTerm(1, 0, 1, 0, -2348), MoonTerm(2, -2, 0, 0, 2236), MoonTerm(0, 1, 2, 0, -2120),
    MoonTerm(0, 2, 0, 0, -2069), MoonTerm(2, -2, -1, 0, 2048), MoonTerm(2, 0, 1, -2, -1773),
    MoonTerm(2, 0, 0, 2, -1595), MoonTerm(4, -1, -1, 0, 1215), MoonTerm(0, 0, 2, 2, -1110),
    MoonTerm(3, 0, -1, 0, -892), MoonTerm(2, 1, 1, 0, -810), MoonTerm(4, -1, -2, 0, 759),
    MoonTerm(0, 2, -1, 0, -713), MoonTerm(2, 2, -1, 0, -700), MoonTerm(2, 1, -2, 0, 691),
    MoonTerm(2, -1, 0, -2, 596), MoonTerm(4, 0, 1, 0, 549), MoonTerm(0, 0, 4, 0, 537),
    MoonTerm(4, -1, 0, 0, 520), MoonTerm(1, 0, -2, 0, -487), MoonTerm(2, 1, 0, -2, -399),
    MoonTerm(0, 0, 2, -2, -381), MoonTerm(1, 1, 1, 0, 351), MoonTerm(3, 0, -2, 0, -340),
    MoonTerm(4, 0, -3, 0, 330), MoonTerm(2, -1, 2, 0, 327), MoonTerm(0, 2, 1, 0, -323),
    MoonTerm(1, 1, -1, 0, 299), MoonTerm(2, 0, 3, 0, 294),
]
