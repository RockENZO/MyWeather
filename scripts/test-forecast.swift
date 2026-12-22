import Foundation

@main struct ForecastChecks {
    static func main() {
        assert(ForecastGeometry.points([]).isEmpty)
        let single = ForecastGeometry.points([("12", 20)])
        assert(single.count == 1 && single[0].x == 0.5 && single[0].y == 0.5)
        let flat = ForecastGeometry.points([("12", 20), ("13", 20), ("14", 20)])
        assert(flat.allSatisfy { $0.y == 0.5 })
        for values: [Double] in [[0, 10], [-30, -10, -20], [.nan, 20, .infinity],
                                [.greatestFiniteMagnitude, -.greatestFiniteMagnitude],
                                [.greatestFiniteMagnitude, .greatestFiniteMagnitude, .greatestFiniteMagnitude]] {
            let result = ForecastGeometry.points(values.enumerated().map { (String($0.offset), $0.element) })
            assert(result.allSatisfy { $0.temperature.isFinite && $0.x.isFinite && $0.y.isFinite
                && (0...1).contains($0.x) && (0...1).contains($0.y) })
        }
        let rising = ForecastGeometry.points([("12", 0), ("13", 10)])
        assert(rising[0].x == 0 && rising[1].x == 1)
        assert(rising[0].y == 1 && rising[1].y == 0)
        checkDayLabels()
        print("Forecast geometry: empty, singleton, flat, invalid, extreme, normal and day-label cases passed")
    }

    /// Times match docs/demo-capture/forecast.json: 40 entries, three hours apart,
    /// starting Thursday 15:00 UTC, which is Friday 01:30 in Adelaide (UTC+10:30).
    static func checkDayLabels() {
        let times = (0..<40).map { 1_792_681_200 + $0 * 10_800 }
        let english = Locale(identifier: "en_US")
        func placed(_ offset: Int) -> [String] {
            ForecastGeometry.dayLabels(unixTimes: times, secondsFromGMT: offset, locale: english)
                .enumerated().filter { !$0.element.isEmpty }.map { "\($0.offset) \($0.element)" }
        }
        precondition(placed(37_800) == ["0 Fri", "8 Sat", "16 Sun", "24 Mon", "32 Tue"], "\(placed(37_800))")
        // Thursday has only three entries in UTC, so its label would collide with Friday's.
        precondition(placed(0) == ["3 Fri", "11 Sat", "19 Sun", "27 Mon", "35 Tue"], "\(placed(0))")
        precondition(ForecastGeometry.dayLabels(unixTimes: [], secondsFromGMT: 0).isEmpty)
        precondition(ForecastGeometry.dayLabels(unixTimes: [times[0]], secondsFromGMT: 0, locale: english) == ["Thu"])
    }
}
