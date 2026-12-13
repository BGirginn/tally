import Foundation
import Testing

struct RunnerTests {
  @Test func launchesTheTallyApplicationBundle() {
    #expect(Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String == "Tally")
    #expect(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String != nil)
  }
}
