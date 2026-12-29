//
//  SettingsMigration.swift
//  Americano
//
//  Created by Eden on 2026/8/19.
//

import Foundation
import os.log

/// Preserve the original lowercase keys across bundle and distribution changes.
enum PreferenceKey: String, CaseIterable {
  case activateOnLaunch, activateScreenSaver, allowDisplaySleep, awakeDurations
  case batteryMonitorEnable, batteryLowThreshold, lowPowerMonitorEnable, activatePlug, deactivateUnplug
  case notifyWhenActivate, notifyWhenDeactivate, hasSeenOnboarding

  static let prefix = "io.lzhlovesjyq.appstate."
  var key: String { Self.prefix + rawValue.lowercased() }
}

/// One-time migration of persisted settings from the legacy shared
/// `io.lzhlovesjyq.userdefaults` suite to the app's standard defaults domain.
///
/// The legacy suite is unreadable inside the App Sandbox (Mac App Store), so
/// settings now live in the standard domain. The legacy suite is shared with
/// other apps, so it is left untouched — only the keys Americano owns are copied.
enum SettingsMigration {
  private static let logger = Logger(
    subsystem: Bundle.main.bundleIdentifier ?? "io.lzhlovesjyq.Americano",
    category: String(describing: SettingsMigration.self)
  )

  private static let legacySuiteName = "io.lzhlovesjyq.userdefaults"
  private static let migratedFlag = PreferenceKey.prefix + "migratedToStandardDomain"

  /// Copies legacy suite values into the standard domain. The done flag is set
  /// only after at least one value was actually copied, so an early run that
  /// cannot read the legacy suite (e.g. a sandboxed MAS build) stays eligible
  /// to migrate on a later launch of a non-sandboxed build.
  static func migrateIfNeeded(standard: UserDefaults = .standard, legacy: UserDefaults? = nil) {
    guard !standard.bool(forKey: migratedFlag),
          let legacy = legacy ?? UserDefaults(suiteName: legacySuiteName) else { return }

    var migrated: [String] = []
    for preference in PreferenceKey.allCases {
      let fullKey = preference.key
      guard standard.object(forKey: fullKey) == nil,
            let value = legacy.object(forKey: fullKey) else { continue }
      standard.set(value, forKey: fullKey)
      migrated.append(preference.rawValue)
    }

    if !migrated.isEmpty {
      standard.set(true, forKey: migratedFlag)
      logger.info("Migrated settings from legacy suite: \(migrated.joined(separator: ", "))")
    }
  }
}
