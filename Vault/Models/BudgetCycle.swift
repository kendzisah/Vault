import Foundation

// §A — reset cadence for an Envelope. Stored on Envelope as a String so
// SwiftData lightweight migrations stay safe; reconstituted into this enum
// via Envelope.cycle.
enum BudgetCycle: String, CaseIterable, Identifiable, Codable {
    case weekly
    case biweekly
    case monthly

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .weekly:   return "Weekly"
        case .biweekly: return "Every 2 weeks"
        case .monthly:  return "Monthly"
        }
    }

    // Trailing suffix for amount labels, e.g. "$240 / week".
    var perPeriodSuffix: String {
        switch self {
        case .weekly:   return "/ week"
        case .biweekly: return "/ 2 weeks"
        case .monthly:  return "/ month"
        }
    }

    // Short noun for terse copy, e.g. "Budget per month".
    var shortNoun: String {
        switch self {
        case .weekly:   return "week"
        case .biweekly: return "2 weeks"
        case .monthly:  return "month"
        }
    }

    // Phrase used in copy like "spent this week" / "Over by $5 this month".
    var periodNoun: String {
        switch self {
        case .weekly:   return "this week"
        case .biweekly: return "this 2-week period"
        case .monthly:  return "this month"
        }
    }

    // How many of these cycles fit in an average month. Used to normalize
    // mixed-cycle budgets into a single monthly figure for dashboards.
    var perMonth: Double {
        switch self {
        case .weekly:   return 52.0 / 12.0   // ≈ 4.333
        case .biweekly: return 26.0 / 12.0   // ≈ 2.167
        case .monthly:  return 1.0
        }
    }

    // How many sub-buckets to render in the per-cycle bar chart on the
    // envelope detail screen.
    var chartBucketCount: Int {
        switch self {
        case .weekly:   return 7
        case .biweekly: return 14
        case .monthly:  return 4
        }
    }

    func chartBucketLabel(index: Int) -> String {
        switch self {
        case .weekly, .biweekly:
            return "D\(index + 1)"
        case .monthly:
            return "W\(index + 1)"
        }
    }
}

extension DateInterval {
    // Split this interval into `count` evenly-sized contiguous buckets.
    // The final bucket extends to `self.end` exactly to absorb any rounding.
    func splitIntoBuckets(_ count: Int) -> [DateInterval] {
        guard count > 0 else { return [] }
        let bucketDuration = duration / Double(count)
        return (0..<count).map { idx in
            let s = start.addingTimeInterval(bucketDuration * Double(idx))
            let e = idx == count - 1
                ? end
                : start.addingTimeInterval(bucketDuration * Double(idx + 1))
            return DateInterval(start: s, end: e)
        }
    }
}
