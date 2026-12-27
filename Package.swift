// swift-tools-version: 5.9
import PackageDescription

// Exercise the app's production logic without launching a menu bar process.
let package = Package(
  name: "AmericanoCore",
  platforms: [.macOS("26.0")],
  targets: [
    .target(
      name: "AmericanoCore",
      path: "Americano",
      exclude: [
        "AppDelegate.swift", "main.swift", "Main", "Onboarding", "PrivacyInfo.xcprivacy",
        "Resources", "Settings", "Wrapper", "Data/AppState.swift",
        "Utils/Ext/Bundle+.swift", "Utils/LaunchAtLogin.swift", "Utils/MenuBuilder.swift",
        "Utils/MenuItemBuilder.swift", "Utils/SettingsDesignTokens.swift",
        "Utils/URLSchemeUtils.swift", "Utils/UserNotifications.swift", "Utils/ViewUtils.swift",
      ]
    ),
    .testTarget(name: "AmericanoCoreTests", dependencies: ["AmericanoCore"], path: "Tests/Core"),
  ]
)
