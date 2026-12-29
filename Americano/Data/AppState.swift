//
//  AppState.swift
//  Americano
//
//  Created by Eden on 2023/9/20.
//

import Combine
import Foundation

/// Publish each edit once. Persist only after the new value is visible to the power controller.
final class AppState: ObservableObject {
  static let shared: AppState = {
    SettingsMigration.migrateIfNeeded()
    return AppState(defaults: .standard, launchAtLogin: LaunchAtLogin.isEnabled)
  }()

  private let defaults: UserDefaults

  // MARK: - Runtime state

  @Published var preventSleep = false
  @Published var launchAtLogin: Bool

  // MARK: - General

  @Published var activateOnLaunch: Bool {
    didSet { defaults.set(activateOnLaunch, forKey: PreferenceKey.activateOnLaunch.key) }
  }
  @Published var activateScreenSaver: Bool {
    didSet { defaults.set(activateScreenSaver, forKey: PreferenceKey.activateScreenSaver.key) }
  }
  @Published var allowDisplaySleep: Bool {
    didSet { defaults.set(allowDisplaySleep, forKey: PreferenceKey.allowDisplaySleep.key) }
  }

  // MARK: - Durations

  @Published var awakeDurations: AwakeDurations {
    didSet { defaults.set(awakeDurations.rawValue, forKey: PreferenceKey.awakeDurations.key) }
  }

  // MARK: - Battery

  @Published var batteryMonitorEnable: Bool {
    didSet { savePowerSetting(batteryMonitorEnable, for: .batteryMonitorEnable) }
  }
  @Published var batteryLowThreshold: Int {
    didSet { savePowerSetting(batteryLowThreshold, for: .batteryLowThreshold) }
  }
  @Published var lowPowerMonitorEnable: Bool {
    didSet { savePowerSetting(lowPowerMonitorEnable, for: .lowPowerMonitorEnable) }
  }
  @Published var activatePlug: Bool {
    didSet { savePowerSetting(activatePlug, for: .activatePlug) }
  }
  @Published var deactivateUnplug: Bool {
    didSet { savePowerSetting(deactivateUnplug, for: .deactivateUnplug) }
  }

  var powerSettingsDidChange: (() -> Void)?

  private func savePowerSetting(_ value: Any, for preference: PreferenceKey) {
    defaults.set(value, forKey: preference.key)
    powerSettingsDidChange?()
  }

  // MARK: - Notifications and onboarding

  @Published var notifyWhenActivate: Bool {
    didSet { defaults.set(notifyWhenActivate, forKey: PreferenceKey.notifyWhenActivate.key) }
  }
  @Published var notifyWhenDeactivate: Bool {
    didSet { defaults.set(notifyWhenDeactivate, forKey: PreferenceKey.notifyWhenDeactivate.key) }
  }
  @Published var hasSeenOnboarding: Bool {
    didSet { defaults.set(hasSeenOnboarding, forKey: PreferenceKey.hasSeenOnboarding.key) }
  }

  init(defaults: UserDefaults, launchAtLogin: Bool = false) {
    self.defaults = defaults
    self.launchAtLogin = launchAtLogin
    activateOnLaunch = defaults.bool(forKey: PreferenceKey.activateOnLaunch.key)
    activateScreenSaver = defaults.bool(forKey: PreferenceKey.activateScreenSaver.key)
    allowDisplaySleep = defaults.bool(forKey: PreferenceKey.allowDisplaySleep.key)
    awakeDurations = defaults.string(forKey: PreferenceKey.awakeDurations.key)
      .flatMap(AwakeDurations.init(rawValue:)) ?? AwakeDurations()
    batteryMonitorEnable = defaults.bool(forKey: PreferenceKey.batteryMonitorEnable.key)
    batteryLowThreshold = defaults.object(forKey: PreferenceKey.batteryLowThreshold.key) as? Int ?? 50
    lowPowerMonitorEnable = defaults.bool(forKey: PreferenceKey.lowPowerMonitorEnable.key)
    activatePlug = defaults.bool(forKey: PreferenceKey.activatePlug.key)
    deactivateUnplug = defaults.bool(forKey: PreferenceKey.deactivateUnplug.key)
    notifyWhenActivate = defaults.bool(forKey: PreferenceKey.notifyWhenActivate.key)
    notifyWhenDeactivate = defaults.bool(forKey: PreferenceKey.notifyWhenDeactivate.key)
    hasSeenOnboarding = defaults.bool(forKey: PreferenceKey.hasSeenOnboarding.key)
  }
}

#if DEBUG
extension AppState {
  static var sample: AppState {
    .shared
  }
}
#endif
