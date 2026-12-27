//
//  BatterySetting.swift
//  Americano
//
//  Created by Eden on 2024/1/9.
//

import SettingsKit
import SwiftUI

struct BatterySetting: SettingsPane {
  var tabViewImage: NSImage? {
    NSImage(systemSymbolName: BatteryMonitor.shared.capacitySymbol, accessibilityDescription: nil)
  }

  var preferredTitle: String {
    String(localized: "Battery")
  }

  var isEnabled: Bool {
    BatteryMonitor.shared.hasBattery
  }

  var view: some View {
    BatterySettingView(state: .shared)
      .frame(width: SettingsDesignTokens.settingsPaneWidth)
  }
}

struct BatterySettingView: View {
  @ObservedObject var state: AppState

  @ObservedObject private var monitor = BatteryMonitor.shared

  private var batteryColor: Color {
    (monitor.state.capacity ?? 0) > state.batteryLowThreshold ? .blue : .red
  }

  private var batteryText: LocalizedStringKey {
    state.batteryMonitorEnable
      ? "Stop at or below this battery level"
      : "Deactivate prevention when battery level is low"
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: SettingsDesignTokens.sectionSpacing) {
        // MARK: - Battery Level Monitoring Section

        SettingsCard("Battery Level", icon: "battery.50percent") {
          Toggle(batteryText, isOn: $state.batteryMonitorEnable)

          if state.batteryMonitorEnable {
            VStack(alignment: .leading, spacing: 8) {
              BatterySlider(
                minValue: 10,
                maxValue: 90,
                currentValue: $state.batteryLowThreshold,
                enabled: $state.batteryMonitorEnable
              )

              HStack(spacing: 4) {
                Text("Current battery capacity: \(monitor.state.capacity ?? 0)%")
                  .font(.caption)
                Image(systemName: monitor.capacitySymbol)
                  .foregroundStyle(batteryColor)
              }

              Text("If manually activate prevention, this setting will be ignored.")
                .fixedSize(horizontal: false, vertical: true)
                .settingDescription()
            }
            .padding(.top, SettingsDesignTokens.toggleDescriptionSpacing)
          }
        }

        // MARK: - Low Power Mode Section

        SettingsCard("Low Power Mode", icon: "leaf") {
          SettingToggleRow(
            "Deactivate prevention when Low Power Mode",
            description: "Automatically deactivate prevention when Mac's Low Power Mode is activated.",
            isOn: $state.lowPowerMonitorEnable
          )
        }

        // MARK: - Power Adapter Section

        SettingsCard("Power Adapter", icon: "bolt.fill") {
          SettingToggleRow(
            "Activate prevention when plugged in",
            description: "Automatically activate prevention when Mac is connected to the charger.",
            isOn: $state.activatePlug
          )

          SettingToggleRow(
            "Deactivate prevention when unplugged",
            description: "Automatically deactivate prevention when Mac isn't connected to the charger.",
            isOn: $state.deactivateUnplug
          )
        }
      }
      .padding(SettingsDesignTokens.formPadding)
    }
    .onAppear { monitor.refresh() }
    .scrollBounceBehavior(.basedOnSize)
  }
}

#if DEBUG
#Preview {
  BatterySettingView(state: .sample)
    .frame(width: SettingsDesignTokens.settingsPaneWidth)
}
#endif
