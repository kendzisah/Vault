import Foundation

// §13.4 status thresholds.
enum EnvelopeStatus {
    case onTrack
    case nearLimit
    case overspent

    static func from(fraction: Double) -> EnvelopeStatus {
        if fraction >= 1.0      { return .overspent }
        if fraction >= 0.85     { return .nearLimit }
        return .onTrack
    }
}
