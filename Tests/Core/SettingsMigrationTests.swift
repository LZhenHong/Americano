import XCTest
@testable import AmericanoCore

final class SettingsMigrationTests: XCTestCase {
  func testMigratesOwnedKeysOnceAndPreservesExistingPreferences() throws {
    let oldDomain = UUID().uuidString
    let newDomain = UUID().uuidString
    let old = try XCTUnwrap(UserDefaults(suiteName: oldDomain))
    let current = try XCTUnwrap(UserDefaults(suiteName: newDomain))
    defer {
      old.removePersistentDomain(forName: oldDomain)
      current.removePersistentDomain(forName: newDomain)
    }
    let threshold = "io.lzhlovesjyq.appstate.batterylowthreshold"
    let launch = "io.lzhlovesjyq.appstate.activateonlaunch"
    SettingsMigration.migrateIfNeeded(standard: current, legacy: old)
    current.set(20, forKey: threshold)
    old.set(60, forKey: threshold)
    old.set(true, forKey: launch)
    old.set(42, forKey: "unrelated")
    SettingsMigration.migrateIfNeeded(standard: current, legacy: old)
    XCTAssertEqual(current.integer(forKey: threshold), 20)
    XCTAssertTrue(current.bool(forKey: launch))
    XCTAssertNil(current.object(forKey: "unrelated"))
    current.removeObject(forKey: launch)
    SettingsMigration.migrateIfNeeded(standard: current, legacy: old)
    XCTAssertNil(current.object(forKey: launch))
  }
}
