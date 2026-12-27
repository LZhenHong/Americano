struct PowerState: Equatable {
  var capacity: Int?
  var connected: Bool?
  var charging = false
  var lowPower = false
}

/// One snapshot of the conditions and preferences that govern a session.
struct PowerPolicy: Equatable {
  enum Session { case manual, automatic }
  enum Decision { case start, stop, unchanged }

  var power: PowerState
  var threshold: Int?
  var startOnPlug = false
  var stopOnUnplug = false
  var stopOnLowPower = false

  var needsPowerSource: Bool {
    threshold != nil || startOnPlug || stopOnUnplug
  }

  private var plugged: Bool { startOnPlug && power.connected == true }
  private var unplugged: Bool { stopOnUnplug && power.connected == false }
  private var lowPower: Bool { stopOnLowPower && power.lowPower }

  var allowsActivation: Bool {
    if let threshold, let capacity = power.capacity, capacity <= threshold { return false }
    return !lowPower && !unplugged
  }

  func decision(after previous: Self?, running: Session?) -> Decision {
    switch running {
    case .manual:
      // Manual sessions ignore the battery threshold, but still respond to a
      // subsequent unplug or entry into Low Power Mode.
      if unplugged && previous?.power.connected == true { return .stop }
      if lowPower && previous?.power.lowPower == false { return .stop }
    case .automatic:
      if !allowsActivation { return .stop }
    case nil:
      // Initial launch and explicitly enabling this setting also count as edges.
      if plugged && previous?.plugged != true && allowsActivation { return .start }
    }
    return .unchanged
  }
}
