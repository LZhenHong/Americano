//
//  LaunchAtLogin.swift
//  Americano
//
//  Created by Eden on 2023/9/26.
//

import Foundation
import os.log
import ServiceManagement

enum LaunchAtLogin {
  private static let logger = Logger(
    subsystem: Bundle.main.bundleIdentifier ?? "io.lzhlovesjyq.Americano",
    category: String(describing: LaunchAtLogin.self)
  )

  static var isEnabled: Bool {
    SMAppService.mainApp.status == .enabled
  }

  static func setEnabled(_ enabled: Bool) {
    guard enabled != isEnabled else { return }
    let service = SMAppService.mainApp
    do {
      if !enabled {
        try service.unregister()
      } else if service.status != .requiresApproval {
        try service.register()
      }
    } catch {
      logger.error("Failed to change launch at login: \(error)")
    }
    if enabled, service.status == .requiresApproval {
      SMAppService.openSystemSettingsLoginItems()
    }
  }
}
