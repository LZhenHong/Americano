//
//  CaffeinateController.swift
//  Americano
//
//  Created by Eden on 2024/2/1.
//

import Combine
import Foundation
import os.log

/// Controls power assertions to prevent Mac from sleeping.
///
/// This singleton manages the sleep prevention lifecycle,
/// handles battery monitoring integration, and responds to URL scheme commands.
final class CaffeinateController {
  static let shared = CaffeinateController()

  private let logger = Logger(
    subsystem: AppDelegate.bundleIdentifier,
    category: String(describing: CaffeinateController.self)
  )
  private let caffWrapper: CaffeinateWrapper

  private let monitor = BatteryMonitor.shared
  private let powerToken = SubscriptionToken()
  private var previousPolicy: PowerPolicy?
  private var session: PowerPolicy.Session?

  private init() {
    caffWrapper = CaffeinateWrapper()
    caffWrapper.delegate = self
  }

  func setUp() {
    registerURLSchemes()
    AppState.shared.powerSettingsDidChange = { [weak self] in
      self?.updatePowerObservation()
    }
    updatePowerObservation()
    monitor.$state
      .dropFirst()
      .sink { [weak self] state in self?.applyPowerPolicy(state) }
      .seal(in: powerToken)

    if AppState.shared.activateOnLaunch { startIfAllowed() }
  }

  private func policy(for power: PowerState) -> PowerPolicy {
    let settings = AppState.shared
    return PowerPolicy(
      power: power,
      threshold: settings.batteryMonitorEnable ? settings.batteryLowThreshold : nil,
      startOnPlug: settings.activatePlug,
      stopOnUnplug: settings.deactivateUnplug,
      stopOnLowPower: settings.lowPowerMonitorEnable
    )
  }

  private func updatePowerObservation() {
    let settings = policy(for: monitor.state)
    monitor.observe(powerSource: settings.needsPowerSource, lowPower: settings.stopOnLowPower)
    monitor.refresh()
    applyPowerPolicy(monitor.state)
  }

  private func applyPowerPolicy(_ power: PowerState) {
    let current = policy(for: power)
    guard previousPolicy != current else { return }
    let action = current.decision(after: previousPolicy, running: session)
    previousPolicy = current
    switch action {
    case .start: start(session: .automatic)
    case .stop: stop()
    case .unchanged: break
    }
  }

  private func registerURLSchemes() {
    URLSchemeInvoker.shared.register("/activate") { [weak self] params in
      guard let duration = DurationInput.seconds(
        from: params, defaultInterval: AppState.shared.awakeDurations.default.time
      ) else { return }
      self?.startIfAllowed(interval: duration)
    }
    URLSchemeInvoker.shared.register("/deactivate") { [weak self] _ in self?.stop() }
    URLSchemeInvoker.shared.register("/toggle") { [weak self] _ in
      guard let self else { return }
      caffWrapper.running ? stop() : startIfAllowed()
    }
  }

  func toggle() {
    if caffWrapper.running {
      stop()
    } else {
      start(session: .manual)
    }
  }

  private func startIfAllowed(interval: TimeInterval? = nil) {
    monitor.refresh()
    guard policy(for: monitor.state).allowsActivation else { return }
    start(interval: interval, session: .automatic)
  }

  func start(interval: TimeInterval) {
    start(interval: interval, session: .manual)
  }

  private func start(interval: TimeInterval? = nil, session: PowerPolicy.Session) {
    let settings = AppState.shared
    if caffWrapper.start(
      interval: interval ?? settings.awakeDurations.default.time,
      allowDisplaySleep: settings.allowDisplaySleep
    ) {
      self.session = session
    }
  }

  func stop() {
    caffWrapper.stop()
  }
}

extension CaffeinateController: CaffeinateDelegate {
  func caffeinateDidStart(_: CaffeinateWrapper, interval: TimeInterval) {
    guard AppState.shared.notifyWhenActivate else { return }
    Task {
      do {
        let body = interval.isInfinite
          ? String(localized: "Sleep prevention will keep unless manually stopped.")
          : String(localized: "Sleep prevention will stop after \(interval.localizedTime).")
        try await UserNotifications.post(String(localized: "Sleep prevention activate."), body: body)
      } catch {
        logger.error("Failed to post notification: \(error)")
      }
    }
  }

  func caffeinateDidTerminate(_: CaffeinateWrapper) {
    session = nil
    guard AppState.shared.notifyWhenDeactivate else { return }
    Task {
      do {
        try await UserNotifications.post(String(localized: "Sleep prevention deactivate."))
      } catch {
        logger.error("Failed to post notification: \(error)")
      }
    }
  }

  func caffeinateAutoTerminate(_: CaffeinateWrapper) {
    if AppState.shared.activateScreenSaver {
      ScreenSaverWrapper.shared.run()
    }
  }
}
