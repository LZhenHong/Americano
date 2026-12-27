import XCTest
@testable import AmericanoCore

final class DurationTests: XCTestCase {
  func testURLDurationPreservesLargerUnitsAndRejectsInvalidValues() {
    XCTAssertEqual(DurationInput.seconds(from: ["hours": "1", "minutes": "30"]), 5400)
    XCTAssertEqual(DurationInput.seconds(from: ["minutes": "90"]), 5400)
    XCTAssertEqual(DurationInput.seconds(from: ["minutes": "", "seconds": "30"]), 30)
    for text in ["0", "-1", "3.5", "ignored", String(Int.max), String(repeating: "9", count: 100)] {
      XCTAssertNil(DurationInput.seconds(from: ["hours": text]))
    }
    XCTAssertNil(DurationInput.seconds(from: ["hours": "oops", "minutes": "1"]))
    XCTAssertEqual(DurationInput.seconds(from: ["hours": "999", "minutes": "60"]), 3_600_000)
    XCTAssertEqual(DurationInput.seconds(from: ["hours": "", "minutes": ""], defaultInterval: 600), 600)
    XCTAssertNil(DurationInput.seconds(from: ["minutes": "invalid"], defaultInterval: 600))
    XCTAssertNil(DurationInput.seconds(from: ["seconds": String(Int.max)]))
  }

  func testEditorNormalizesBeforePreview() {
    XCTAssertEqual(DurationInput.field("２", maximum: 999), "2")
    XCTAssertEqual(DurationInput.field(String(repeating: "9", count: 100), maximum: 59), "59")
    XCTAssertEqual(DurationInput.seconds(from: ["hours": "２", "minutes": "7"]), 7620)
  }

  func testChangingDefaultKeepsIdentityAndPersists() throws {
    var durations = AwakeDurations()
    let original = AwakeDurations.Interval(time: 300)
    XCTAssertTrue(durations.markAsDefault(interval: original))
    XCTAssertEqual(Set([original, durations.default]).count, 1)
    XCTAssertFalse(durations.append(300))
    let restored = try XCTUnwrap(AwakeDurations(rawValue: durations.rawValue))
    XCTAssertEqual(restored.default.time, 300)
    XCTAssertEqual(restored.intervals.filter { $0.default }.count, 1)
    XCTAssertTrue(restored.has(.infinity as TimeInterval))
  }
}
