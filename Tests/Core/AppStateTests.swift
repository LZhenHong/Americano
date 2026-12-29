import Combine
import struct SwiftUI.ObservedObject
import XCTest
@testable import AmericanoCore

final class AppStateTests: XCTestCase {
  private func makeDefaults() throws -> UserDefaults {
    let domain = "AmericanoCoreTests.\(UUID().uuidString)"
    let defaults = try XCTUnwrap(UserDefaults(suiteName: domain))
    addTeardownBlock { defaults.removePersistentDomain(forName: domain) }
    return defaults
  }

  func testBatteryBindingsPublishOnceAndApplyTheNewPolicyAfterSaving() throws {
    let defaults = try makeDefaults()
    let state = AppState(defaults: defaults)
    let bindings = ObservedObject(wrappedValue: state).projectedValue
    var changes = 0
    let subscription = state.objectWillChange.sink { changes += 1 }
    defer { subscription.cancel() }
    var updates = 0
    state.powerSettingsDidChange = { [unowned state] in
      updates += 1
      XCTAssertEqual(defaults.bool(forKey: PreferenceKey.batteryMonitorEnable.key), state.batteryMonitorEnable)
      XCTAssertEqual(AppState(defaults: defaults).batteryLowThreshold, state.batteryLowThreshold)
    }

    bindings.batteryMonitorEnable.wrappedValue = true
    XCTAssertTrue(state.batteryMonitorEnable)
    XCTAssertEqual(changes, 1)
    XCTAssertEqual(updates, 1)

    bindings.batteryLowThreshold.wrappedValue = 70
    XCTAssertEqual(state.batteryLowThreshold, 70)
    XCTAssertEqual(changes, 2)
    XCTAssertEqual(updates, 2)

    bindings.batteryMonitorEnable.wrappedValue = false
    XCTAssertFalse(state.batteryMonitorEnable)
    XCTAssertEqual(changes, 3)
    XCTAssertEqual(updates, 3)
  }

  func testEditingPresetsPublishesEachMutationAndRestoresOrderAndDefault() throws {
    let defaults = try makeDefaults()
    let state = AppState(defaults: defaults)
    var changes = 0
    let subscription = state.objectWillChange.sink { changes += 1 }
    defer { subscription.cancel() }
    state.powerSettingsDidChange = { XCTFail("Preset edits must not change the power policy") }

    XCTAssertTrue(state.awakeDurations.append(331))
    XCTAssertEqual(changes, 1)
    XCTAssertTrue(state.awakeDurations.markAsDefault(interval: .init(time: 331)))
    XCTAssertEqual(changes, 2)
    state.awakeDurations.sort()
    XCTAssertEqual(changes, 3)

    let restored = AppState(defaults: defaults)
    XCTAssertEqual(restored.awakeDurations.default.time, 331)
    XCTAssertEqual(restored.awakeDurations.intervals.map(\.time), [331, .infinity, 300, 600, 1800, 3600, 10800])
  }

  func testBooleanPreferencesKeepTheirOriginalKeysAndPublishIndependently() throws {
    let defaults = try makeDefaults()
    let state = AppState(defaults: defaults)
    let flags: [(PreferenceKey, ReferenceWritableKeyPath<AppState, Bool>)] = [
      (.activateOnLaunch, \.activateOnLaunch),
      (.activateScreenSaver, \.activateScreenSaver),
      (.allowDisplaySleep, \.allowDisplaySleep),
      (.batteryMonitorEnable, \.batteryMonitorEnable),
      (.lowPowerMonitorEnable, \.lowPowerMonitorEnable),
      (.activatePlug, \.activatePlug),
      (.deactivateUnplug, \.deactivateUnplug),
      (.notifyWhenActivate, \.notifyWhenActivate),
      (.notifyWhenDeactivate, \.notifyWhenDeactivate),
      (.hasSeenOnboarding, \.hasSeenOnboarding),
    ]
    var changes = 0
    let subscription = state.objectWillChange.sink { changes += 1 }
    defer { subscription.cancel() }
    for (key, path) in flags {
      let before = changes
      XCTAssertFalse(state[keyPath: path], key.key)
      state[keyPath: path] = true
      XCTAssertEqual(changes, before + 1, key.key)
      XCTAssertTrue(defaults.bool(forKey: key.key), key.key)
      XCTAssertTrue(AppState(defaults: defaults)[keyPath: path], key.key)
    }
  }

  func testOpeningSettingsDoesNotWriteDefaultsOrPersistRuntimeState() throws {
    let defaults = try makeDefaults()
    let state = AppState(defaults: defaults, launchAtLogin: true)
    XCTAssertTrue(state.launchAtLogin)
    XCTAssertEqual(state.batteryLowThreshold, 50)
    XCTAssertTrue(state.awakeDurations.default.isInfinite)
    state.preventSleep = true
    for key in PreferenceKey.allCases {
      XCTAssertNil(defaults.object(forKey: key.key), key.key)
    }
    let restored = AppState(defaults: defaults)
    XCTAssertFalse(restored.preventSleep)
    XCTAssertFalse(restored.launchAtLogin)
  }
}
