import Foundation

struct Profile: Codable, Equatable {
  var included = true
  var dim = 18.0
  var warmth = 45.0
  var overlay = false
  var w: Double { min(100, max(0, warmth)) / 100 }
  var d: Double { min(100, max(0, dim)) / 100 }
  var neutral: Bool { !included || (w == 0 && d == 0) }
  var gains: [Float] {
    let light = Float(1 - 0.72 * d)
    return [light, light * Float(1 - 0.97 * w), light * Float(pow(1 - w, 2))]
  }
  var tintAlpha: Double { 1 - (1 - 0.72 * d) * (1 - 0.48 * w) }
  var tintRed: Double { tintAlpha == 0 ? 0 : 0.55 * 0.48 * w * (1 - 0.72 * d) / tintAlpha }
}

typealias Ramp = [[Float]]
func scaled(_ original: Ramp, _ profile: Profile) -> Ramp {
  zip(original, profile.gains).map { channel, gain in channel.map { $0 * gain } }
}
func matches(_ a: Ramp, _ b: Ramp) -> Bool {
  a.count == 3 && b.count == 3
    && zip(a, b).allSatisfy { x, y in
      x.count == y.count && !x.isEmpty && zip(x, y).allSatisfy { abs($0 - $1) < 0.009 }
    }
}

// Always scale the original table, even through a long slider drag.
final class GammaSession {
  private let read: () -> Ramp?
  private let write: (Ramp) -> Bool
  private let reset: () -> Void
  private var original: Ramp?
  private var failed = false

  init(read: @escaping () -> Ramp?, write: @escaping (Ramp) -> Bool, reset: @escaping () -> Void) {
    self.read = read
    self.write = write
    self.reset = reset
  }

  func restore() {
    guard let original else { return }
    if !write(original) || !(read().map { matches($0, original) } ?? false) { reset() }
    self.original = nil
  }

  func apply(_ profile: Profile) -> Bool {
    guard !profile.neutral, !profile.overlay, !failed else {
      restore()
      return false
    }
    guard let base = original ?? read(), base.count == 3,
      base.allSatisfy({
        $0.count == base[0].count && ($0.last ?? 0) > 0.5
          && $0.allSatisfy { $0.isFinite && (0...1).contains($0) }
      })
    else {
      failed = true
      return false
    }
    let target = scaled(base, profile)
    if write(target) {
      original = base
      if let result = read(), matches(result, target) { return true }
    }
    failed = true
    restore()
    return false
  }
}
