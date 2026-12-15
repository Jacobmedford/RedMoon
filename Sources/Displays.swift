import AppKit
import SwiftUI

struct Monitor: Identifiable {
  let screen: NSScreen
  let number: CGDirectDisplayID
  let id: String
  init?(_ screen: NSScreen) {
    guard let n = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? UInt32
    else { return nil }
    self.screen = screen
    number = n
    id =
      CGDisplayCreateUUIDFromDisplayID(n).map {
        CFUUIDCreateString(nil, $0.takeRetainedValue()) as String
      } ?? "screen-\(n)"
  }
}

func readRamp(_ id: UInt32) -> Ramp? {
  let capacity = CGDisplayGammaTableCapacity(id)
  guard (2...65536).contains(capacity) else { return nil }
  var r = [Float](repeating: 0, count: Int(capacity))
  var g = r
  var b = r
  var count: UInt32 = 0
  guard CGGetDisplayTransferByTable(id, capacity, &r, &g, &b, &count) == .success, count > 1,
    count <= capacity
  else { return nil }
  return [r, g, b].map { Array($0.prefix(Int(count))) }
}
func writeRamp(_ id: UInt32, _ ramp: Ramp) -> Bool {
  CGSetDisplayTransferByTable(id, UInt32(ramp[0].count), ramp[0], ramp[1], ramp[2]) == .success
}

@MainActor final class Output {
  let id: UInt32
  let gamma: GammaSession
  var panel: NSPanel?
  init(_ id: UInt32) {
    self.id = id
    gamma = GammaSession(
      read: { readRamp(id) }, write: { writeRamp(id, $0) },
      reset: { CGDisplayRestoreColorSyncSettings() })
  }
  func restore() {
    panel?.orderOut(nil)
    panel = nil
    gamma.restore()
  }
  func apply(_ profile: Profile, screen: NSScreen) -> String {
    if profile.neutral {
      restore()
      return profile.included ? "Neutral" : "Excluded"
    }
    if gamma.apply(profile) {
      panel?.orderOut(nil)
      panel = nil
      return "RGB"
    }
    if panel == nil {
      let p = NSPanel(
        contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
        backing: .buffered, defer: false)
      p.isOpaque = false
      p.ignoresMouseEvents = true
      p.hasShadow = false
      p.hidesOnDeactivate = false
      p.isReleasedWhenClosed = false
      p.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.statusWindow)) - 1)
      p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
      panel = p
    }
    panel?.setFrame(screen.frame, display: true)
    panel?.backgroundColor = NSColor(
      srgbRed: profile.tintRed, green: profile.tintRed * 0.09, blue: 0, alpha: profile.tintAlpha)
    panel?.orderFrontRegardless()
    return "Overlay"
  }
}

@MainActor final class Model: ObservableObject {
  @Published var monitors = [Monitor]()
  @Published var selection = ""
  @Published var active = false { didSet { refresh() } }
  @Published var modes = [String: String]()
  @Published var settings: [String: Profile] = {
    let defaults = UserDefaults.standard
    // Import only display profiles from the previous bundle, never the active filter state.
    if defaults.object(forKey: "profiles") == nil && !defaults.bool(forKey: "checkedLegacyProfiles") {
      if let data = defaults.persistentDomain(forName: "com.jacobmedford.Redglass")?["profiles"] as? Data,
         (try? JSONDecoder().decode([String: Profile].self, from: data)) != nil {
        defaults.set(data, forKey: "profiles")
      }
      defaults.set(true, forKey: "checkedLegacyProfiles")
    }
    return defaults.data(forKey: "profiles").flatMap {
      try? JSONDecoder().decode([String: Profile].self, from: $0)
    } ?? [:]
  }()
  private var outputs = [String: Output]()
  var profile: Profile {
    get { settings[selection] ?? Profile() }
    set {
      settings[selection] = newValue
      UserDefaults.standard.set(try? JSONEncoder().encode(settings), forKey: "profiles")
      refresh()
    }
  }
  func scan() {
    let screens = NSScreen.screens.compactMap(Monitor.init)
    for (key, output) in outputs
    where !screens.contains(where: { $0.id == key && $0.number == output.id }) {
      if CGDisplayIsOnline(output.id) != 0 && !screens.contains(where: { $0.number == output.id }) {
        output.restore()
      } else {
        output.panel?.orderOut(nil)
      }
      outputs[key] = nil
    }
    monitors = screens
    if !screens.contains(where: { $0.id == selection }) { selection = screens.first?.id ?? "" }
    refresh()
  }
  func restore() {
    outputs.values.forEach { $0.restore() }
    outputs = [:]
    modes = [:]
  }
  var suspended = false
  func refresh() {
    guard active && !suspended else {
      restore()
      return
    }
    for m in monitors {
      let output = outputs[m.id] ?? Output(m.number)
      outputs[m.id] = output
      modes[m.id] = output.apply(settings[m.id] ?? Profile(), screen: m.screen)
    }
  }
}
