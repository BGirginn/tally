import ActivityKit
import Foundation

@available(iOS 16.2, *)
struct TimerAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        let start: Date
        let trackerName: String
        let accentHex: String
    }
}
