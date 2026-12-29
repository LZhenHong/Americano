//
//  NotificationSetting.swift
//  Americano
//
//  Created by Eden on 2024/2/25.
//

import OSLog
import SettingsKit
import SwiftUI

struct NotificationSetting: SettingsPane {
  var tabViewImage: NSImage? {
    NSImage(systemSymbolName: "bell.badge", accessibilityDescription: nil)
  }

  var preferredTitle: String {
    String(localized: "Notification")
  }

  var view: some View {
    NotificationSettingView(state: .shared)
      .frame(width: SettingsDesignTokens.settingsPaneWidth)
  }
}

struct NotificationSettingView: View {
  @ObservedObject var state: AppState

  private static let logger = Logger(subsystem: AppDelegate.bundleIdentifier, category: "NotificationSetting")

  @State private var loading = true
  @State private var status: UserNotifications.Status = .undetermined
  @State private var refreshID = UUID()

  private var statusDisplay: (color: Color, text: String) {
    switch status {
    case .undetermined: (.secondary, String(localized: "Undetermined"))
    case .granted: (.green, String(localized: "Granted"))
    case .denied: (.red, String(localized: "Denied"))
    }
  }

  var body: some View {
    VStack(alignment: .leading, spacing: SettingsDesignTokens.sectionSpacing) {
      // MARK: - Permission Status Section

      SettingsCard("Permission", icon: "lock.shield") {
        HStack {
          Text("Permission status:")
          Spacer()
          if loading {
            ProgressView()
              .scaleEffect(0.5)
          } else {
            HStack(spacing: 6) {
              Circle()
                .fill(statusDisplay.color)
                .frame(width: 8, height: 8)
              Text(statusDisplay.text)
                .fontWeight(.medium)
                .foregroundStyle(statusDisplay.color)
            }
          }
        }

        if !loading {
          switch status {
          case .undetermined:
            Button("Request permission") {
              Task {
                do {
                  try await UserNotifications.requestNotificationAuthorization()
                } catch {
                  Self.logger.error("Notification request failed: \(error)")
                }
                refreshID = UUID()
              }
            }

          case .denied:
            Button("Open notification settings") {
              Task {
                do {
                  try await UserNotifications.openSystemNotificationSetting()
                } catch {
                  Self.logger.error("Opening notification settings failed: \(error)")
                }
              }
            }

          case .granted:
            EmptyView()
          }
        }
      }

      // MARK: - Notification Preferences Section

      SettingsCard("Notify when", icon: "bell") {
        Toggle("Notify when activate prevention", isOn: $state.notifyWhenActivate)
        Toggle("Notify when deactivate prevention", isOn: $state.notifyWhenDeactivate)
      }
    }
    .padding(SettingsDesignTokens.formPadding)
    .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
      refreshID = UUID()
    }
    .task(id: refreshID) {
      let current = await UserNotifications.requestAuthorizationStatus()
      guard !Task.isCancelled else { return }
      status = current
      loading = false
    }
  }
}
