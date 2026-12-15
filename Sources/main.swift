import SwiftUI

@MainActor final class Delegate: NSObject, NSApplicationDelegate {
  let model = Model()
  lazy var dropdown = Dropdown(model: model)
  var item: NSStatusItem!
  var signals = [DispatchSourceSignal]()
  func applicationDidFinishLaunching(_ notification: Notification) {
    model.scan()
    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    if let button = item.button {
      let image = NSImage(size: NSSize(width: 20, height: 20), flipped: false) { _ in
        NSColor.black.setFill()
        let shape = NSBezierPath()
        shape.appendOval(in: NSRect(x: 1, y: 1, width: 18, height: 18))
        shape.appendOval(in: NSRect(x: 5, y: 5, width: 14, height: 14))
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(ovalIn: NSRect(x: 1, y: 1, width: 18, height: 18)).addClip()
        shape.windingRule = .evenOdd
        shape.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSBezierPath(ovalIn: NSRect(x: 10, y: 10, width: 5, height: 5)).fill()
        return true
      }
      image.isTemplate = true
      button.image = image
      button.toolTip = "Redglass • Right-click to restore"
      button.target = self
      button.action = #selector(click)
      button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }
    NotificationCenter.default.addObserver(
      self, selector: #selector(scan), name: NSApplication.didChangeScreenParametersNotification,
      object: nil)
    let center = NSWorkspace.shared.notificationCenter
    for name in [NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification]
    {
      center.addObserver(self, selector: #selector(suspend), name: name, object: nil)
    }
    for name in [
      NSWorkspace.didWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification,
      NSWorkspace.screensDidWakeNotification,
    ] {
      center.addObserver(self, selector: #selector(resume), name: name, object: nil)
    }
    for number in [SIGTERM, SIGINT, SIGHUP] {
      signal(number, SIG_IGN)
      let source = DispatchSource.makeSignalSource(signal: number, queue: .main)
      source.setEventHandler { NSApp.terminate(nil) }
      source.resume()
      signals.append(source)
    }
  }
  @objc func scan() { dropdown.checkPlacement(); model.scan() }
  @objc func suspend() {
    dropdown.dismiss()
    model.suspended = true
    model.restore()
  }
  @objc func resume() {
    model.suspended = false
    model.scan()
  }
  @objc func click() {
    if NSApp.currentEvent?.type == .rightMouseUp
      || NSApp.currentEvent?.modifierFlags.contains(.option) == true
    {
      model.active = false
    } else if dropdown.isVisible {
      dropdown.dismiss()
    } else if let button = item.button {
      dropdown.present(at: button)
    }
  }
  func applicationWillTerminate(_ notification: Notification) { model.restore() }
}
let app = NSApplication.shared
let delegate = Delegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
