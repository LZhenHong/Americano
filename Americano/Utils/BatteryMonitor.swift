//
//  BatteryMonitor.swift
//  Americano
//

import Combine
import Foundation
import IOKit.ps

extension PowerState {
  mutating func updateBattery(_ info: [String: Any]) {
    capacity = info[kIOPSCurrentCapacityKey] as? Int
    charging = info[kIOPSIsChargingKey] as? Bool ?? false
    if let supply = info[kIOPSPowerSourceStateKey] as? String {
      connected = supply == kIOPSACPowerValue
    }
  }
}

/// Publishes one consistent snapshot per change. AppKit and IOKit callbacks run on main.
final class BatteryMonitor: ObservableObject {
  static let shared = BatteryMonitor()

  @Published private(set) var state = PowerState()
  private let lowPowerToken = SubscriptionToken()
  private var source: CFRunLoopSource?

  private init() {
    refresh()
  }

  var hasBattery: Bool { state.capacity != nil || state.connected != nil }

  var capacitySymbol: String {
    if state.charging { return "battery.100percent.bolt" }
    switch state.capacity ?? 0 {
    case ..<10: return "battery.0percent"
    case ..<25: return "battery.25percent"
    case ..<50: return "battery.50percent"
    case ..<75: return "battery.75percent"
    default: return "battery.100percent"
    }
  }

  private func batteryInfo() -> [String: Any]? {
    guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
          let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [AnyObject]
    else { return nil }

    for source in sources {
      if let info = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any],
         info[kIOPSTypeKey] as? String == kIOPSInternalBatteryType {
        return info
      }
    }
    return nil
  }

  func refresh() {
    var current = state
    current.lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    if let info = batteryInfo() { current.updateBattery(info) }
    if current != state { state = current }
  }

  func observe(powerSource: Bool, lowPower: Bool) {
    if powerSource, source == nil {
      // No context pointer is needed for the process-wide monitor.
      source = IOPSNotificationCreateRunLoopSource({ _ in
        BatteryMonitor.shared.refresh()
      }, nil)?.takeRetainedValue()
      if let source { CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes) }
    } else if !powerSource, let source {
      CFRunLoopSourceInvalidate(source)
      self.source = nil
    }

    if lowPower, !lowPowerToken.isValid {
      NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)
        .receive(on: DispatchQueue.main)
        .sink { [weak self] _ in self?.refresh() }
        .seal(in: lowPowerToken)
    } else if !lowPower {
      lowPowerToken.unseal()
    }
  }
}
