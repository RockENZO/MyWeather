import Foundation

/// Finite, normalized points shared by the path and its markers.
enum ForecastGeometry {
    struct Point {
        let time: String
        let temperature: Double
        let x: Double
        let y: Double
    }

    /// One label per forecast entry: the weekday at the first entry of each day in the
    /// forecast city's own time zone, and an empty string elsewhere. OpenWeather's
    /// `dt_txt` is UTC, so days are taken from the Unix time and the city's UTC offset.
    /// The first day is left unlabeled when it has too few entries for its label to fit.
    static func dayLabels(unixTimes: [Int], secondsFromGMT: Int, locale: Locale = .current) -> [String] {
        let zone = TimeZone(secondsFromGMT: secondsFromGMT) ?? .gmt
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: zone).weekday(.abbreviated)
        let dates = unixTimes.map { Date(timeIntervalSince1970: TimeInterval($0)) }
        var starts = dates.indices.filter { $0 == 0 || !calendar.isDate(dates[$0], inSameDayAs: dates[$0 - 1]) }
        if starts.count > 1, starts[1] < 4 { starts.removeFirst() }
        var labels = [String](repeating: "", count: dates.count)
        for index in starts { labels[index] = dates[index].formatted(style) }
        return labels
    }

    static func points(_ input: [(time: String, temp: Double)]) -> [Point] {
        let valid = input.filter { $0.temp.isFinite }
        let smoothed = valid.indices.map { index -> (time: String, temp: Double) in
            guard valid.count >= 3 else { return valid[index] }
            let start = max(0, index - 1)
            let end = min(valid.count - 1, index + 1)
            let count = Double(end - start + 1)
            let scale = max(valid[start...end].map { abs($0.temp) }.max() ?? 1, 1)
            let normalized = valid[start...end].reduce(0.0) { $0 + ($1.temp / scale) / count }
            let average = min(1, max(-1, normalized)) * scale
            return (valid[index].time, average)
        }
        guard let low = smoothed.map(\.temp).min(),
              let high = smoothed.map(\.temp).max() else { return [] }
        let scale = max(abs(low), abs(high), 1)
        let minimum = low / scale
        let range = high / scale - minimum
        return smoothed.enumerated().map { index, point in
            let y = range > 0 ? 1 - (point.temp / scale - minimum) / range : 0.5
            return Point(time: point.time, temperature: point.temp,
                         x: smoothed.count > 1 ? Double(index) / Double(smoothed.count - 1) : 0.5,
                         y: min(1, max(0, y)))
        }
    }
}
