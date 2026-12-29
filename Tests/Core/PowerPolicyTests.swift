import IOKit.ps
import XCTest
@testable import AmericanoCore

final class PowerPolicyTests: XCTestCase {
  func testAdapterSupplyIsIndependentOfChargingStatus() {
    var power = PowerState()
    power.updateBattery([
      kIOPSPowerSourceStateKey: kIOPSACPowerValue,
      kIOPSCurrentCapacityKey: 100,
      kIOPSIsChargingKey: false,
    ])
    XCTAssertEqual(power.connected, true)
    XCTAssertFalse(power.charging)
    XCTAssertEqual(power.capacity, 100)
    power.updateBattery([kIOPSPowerSourceStateKey: kIOPSBatteryPowerValue])
    XCTAssertEqual(power.connected, false)
  }

  func testEnablingProtectionAndEditingThresholdReevaluatesCurrentSession() {
    var policy = PowerPolicy(power: PowerState(capacity: 60))
    XCTAssertFalse(policy.needsPowerSource)
    policy.threshold = 50
    XCTAssertTrue(policy.needsPowerSource)
    XCTAssertTrue(policy.allowsActivation)
    policy.threshold = 60
    XCTAssertEqual(policy.decision(after: nil, running: .automatic), .stop)
    XCTAssertEqual(policy.decision(after: nil, running: .manual), .unchanged)
    policy.power.capacity = 15
    XCTAssertTrue(policy.needsPowerSource)
    policy.threshold = nil
    XCTAssertFalse(policy.needsPowerSource)
    XCTAssertTrue(policy.allowsActivation)
  }

  func testPowerConnectionIsAnEdgeEvenAfterManualOrTimedStop() {
    var unplugged = PowerPolicy(power: PowerState(connected: false))
    unplugged.startOnPlug = true
    unplugged.stopOnUnplug = true
    var plugged = unplugged
    plugged.power.connected = true
    plugged.power.charging = true
    XCTAssertEqual(plugged.decision(after: unplugged, running: nil), .start)
    XCTAssertEqual(plugged.decision(after: nil, running: nil), .start)
    var full = plugged
    full.power.capacity = 100
    full.power.charging = false
    XCTAssertEqual(full.decision(after: plugged, running: nil), .unchanged)
    XCTAssertEqual(full.decision(after: plugged, running: .automatic), .unchanged)
    XCTAssertEqual(unplugged.decision(after: full, running: .manual), .stop)
    XCTAssertEqual(full.decision(after: full, running: nil), .unchanged)
    XCTAssertEqual(full.decision(after: unplugged, running: nil), .start)
    var disabled = full
    disabled.startOnPlug = false
    XCTAssertEqual(full.decision(after: disabled, running: nil), .start)
  }

  func testLowPowerModeAndUnplugStillStopManualSessions() {
    var policy = PowerPolicy(power: PowerState(capacity: 20, connected: true))
    policy.threshold = 50
    policy.stopOnLowPower = true
    let previous = policy
    policy.power.lowPower = true
    XCTAssertEqual(policy.decision(after: previous, running: .manual), .stop)
    policy.startOnPlug = true
    XCTAssertEqual(policy.decision(after: previous, running: nil), .unchanged)
  }

  func testEnablingStopRulesDoesNotInventAnUnplugOrLowPowerTransition() {
    var policy = PowerPolicy(power: PowerState(connected: false, lowPower: true))
    let previous = policy
    policy.stopOnUnplug = true
    policy.stopOnLowPower = true
    XCTAssertEqual(policy.decision(after: previous, running: .manual), .unchanged)
    XCTAssertEqual(policy.decision(after: previous, running: .automatic), .stop)
  }
}
