import Foundation

// §A4 helper. Centralises calendar arithmetic for monthly windows so DST + leap years
// are handled in one place. Used by Envelope.spent(in:), Dashboard month stepper, and
// EnvelopeDetailView weekly bar chart.
struct MonthRange: Equatable, Hashable {
    let year: Int
    let month: Int

    static var current: MonthRange {
        let now = Date()
        let comps = Calendar.current.dateComponents([.year, .month], from: now)
        return MonthRange(year: comps.year ?? 1970, month: comps.month ?? 1)
    }

    var interval: DateInterval {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = 1
        let cal = Calendar.current
        let start = cal.date(from: comps) ?? Date()
        return cal.dateInterval(of: .month, for: start) ?? DateInterval(start: start, duration: 0)
    }

    var displayLabel: String {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("MMMMyyyy")
        return f.string(from: interval.start)
    }

    var monthLabel: String {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("MMMM")
        return f.string(from: interval.start)
    }

    func advanced(by months: Int) -> MonthRange {
        let cal = Calendar.current
        guard let base = cal.date(from: DateComponents(year: year, month: month, day: 1)),
              let shifted = cal.date(byAdding: .month, value: months, to: base) else {
            return self
        }
        let comps = cal.dateComponents([.year, .month], from: shifted)
        return MonthRange(year: comps.year ?? year, month: comps.month ?? month)
    }

    var isCurrent: Bool {
        self == .current
    }

    func weekIntervals() -> [DateInterval] {
        // §12.4 weekly bar chart — split the month into 4 buckets so every month
        // produces exactly W1..W4 regardless of how many calendar weeks intersect it.
        let total = interval.duration
        let bucketDuration = total / 4
        return (0..<4).map { idx in
            let start = interval.start.addingTimeInterval(bucketDuration * Double(idx))
            let end = idx == 3
                ? interval.end
                : interval.start.addingTimeInterval(bucketDuration * Double(idx + 1))
            return DateInterval(start: start, end: end)
        }
    }
}
