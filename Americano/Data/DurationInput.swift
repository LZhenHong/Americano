import Foundation

enum DurationInput {
  static let maxHours = 999
  static let maxMinutesOrSeconds = 59
  // Keep the delay representable as signed nanoseconds for DispatchTime.
  private static let maxSeconds = Int.max / 1_000_000_000

  /// Normalize Unicode decimal digits before parsing, including full-width input.
  private static func digits(_ text: String) -> String? {
    var result = ""
    for scalar in text.unicodeScalars {
      guard scalar.properties.numericType == .decimal,
            let value = Character(scalar).wholeNumberValue else { return nil }
      result += String(value)
    }
    return result
  }

  static func field(_ text: String, maximum: Int) -> String? {
    guard let normalized = digits(text), !normalized.isEmpty else { return text.isEmpty ? "" : nil }
    guard let value = Int(normalized), value <= maximum else { return String(maximum) }
    return normalized
  }

  /// URL callers may express a duration in any unit, e.g. 90 minutes.
  static func seconds(from params: [String: String], defaultInterval: TimeInterval? = nil) -> TimeInterval? {
    if params.values.allSatisfy(\.isEmpty) { return defaultInterval }
    var total = 0
    for (key, multiplier) in [("hours", 3600), ("minutes", 60), ("seconds", 1)] {
      guard let text = params[key], !text.isEmpty else { continue }
      guard let digits = digits(text), let amount = Int(digits),
            amount <= (maxSeconds - total) / multiplier else { return nil }
      total += amount * multiplier
    }
    return total > 0 ? TimeInterval(total) : nil
  }
}
