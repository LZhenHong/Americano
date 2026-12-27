//
//  AppState.swift
//  Americano
//
//  Created by Eden on 2023/9/20.
//

import SwiftUI

/// The current bundle's standard domain works in both distribution channels.
final class AppState: ObservableObject {
  /// Whether sleep prevention is currently active. (Runtime state, not persisted)
  @Published var preventSleep = false
  /// Whether the app is configured to launch at login. (Runtime state, not persisted)
  @Published var launchAtLogin = LaunchAtLogin.isEnabled

  // MARK: - General

  /// Automatically activate sleep prevention when the app launches.
  @AppStorage(PreferenceKey.activateOnLaunch.key, store: .standard) var activateOnLaunch = false
  /// Start screen saver when caffeinate timer expires.
  @AppStorage(PreferenceKey.activateScreenSaver.key, store: .standard) var activateScreenSaver = false
  /// Allow the display to sleep while preventing system sleep.
  @AppStorage(PreferenceKey.allowDisplaySleep.key, store: .standard) var allowDisplaySleep = false

  // MARK: - Durations

  /// Configurable duration presets for sleep prevention.
  @AppStorage(PreferenceKey.awakeDurations.key, store: .standard) var awakeDurations = AwakeDurations()

  // MARK: - Battery

  /// Enable automatic deactivation based on battery level.
  @AppStorage(PreferenceKey.batteryMonitorEnable.key, store: .standard) var batteryMonitorEnable = false {
    didSet { powerSettingsDidChange?() }
  }
  /// Battery percentage threshold below which caffeinate should deactivate.
  @AppStorage(PreferenceKey.batteryLowThreshold.key, store: .standard) var batteryLowThreshold = 50 {
    didSet { powerSettingsDidChange?() }
  }
  /// Deactivate caffeinate when Low Power Mode is enabled.
  @AppStorage(PreferenceKey.lowPowerMonitorEnable.key, store: .standard) var lowPowerMonitorEnable = false {
    didSet { powerSettingsDidChange?() }
  }
  /// Automatically activate caffeinate when power is connected.
  @AppStorage(PreferenceKey.activatePlug.key, store: .standard) var activatePlug = false {
    didSet { powerSettingsDidChange?() }
  }
  /// Automatically deactivate caffeinate when power is disconnected.
  @AppStorage(PreferenceKey.deactivateUnplug.key, store: .standard) var deactivateUnplug = false {
    didSet { powerSettingsDidChange?() }
  }

  var powerSettingsDidChange: (() -> Void)?

  // MARK: - Notifications

  /// Show notification when sleep prevention is activated.
  @AppStorage(PreferenceKey.notifyWhenActivate.key, store: .standard) var notifyWhenActivate = false
  /// Show notification when sleep prevention is deactivated.
  @AppStorage(PreferenceKey.notifyWhenDeactivate.key, store: .standard) var notifyWhenDeactivate = false

  /// Whether the user has seen the onboarding welcome window.
  @AppStorage(PreferenceKey.hasSeenOnboarding.key, store: .standard) var hasSeenOnboarding = false

  /// Shared singleton instance.
  static let shared: AppState = {
    SettingsMigration.migrateIfNeeded()
    return AppState()
  }()

  private init() {}
}

#if DEBUG
extension AppState {
  static var sample: AppState {
    .shared
  }
}
#endif
