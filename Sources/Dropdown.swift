import SwiftUI

@MainActor final class Dropdown: NSPanel {
  override var canBecomeKey: Bool { true }
  private weak var anchorButton: NSStatusBarButton?
  private var placement: (anchor: CGRect, visible: CGRect)?
  private var outsideClick: Any?
  private var localClick: Any?
  private let host: NSHostingView<Dashboard>
  private let scroll = NSScrollView()

  init(model: Model) {
    host = NSHostingView(rootView: Dashboard(model: model))
    super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
               backing: .buffered, defer: false)
    isReleasedWhenClosed = false
    isOpaque = false
    backgroundColor = .clear
    hasShadow = true
    appearance = NSAppearance(named: .darkAqua)
    level = .popUpMenu
    collectionBehavior = [.transient, .moveToActiveSpace, .fullScreenAuxiliary]
    scroll.drawsBackground = false
    scroll.wantsLayer = true
    scroll.layer?.cornerRadius = 20
    scroll.layer?.cornerCurve = .continuous
    scroll.layer?.masksToBounds = true
    scroll.layer?.borderWidth = 1
    scroll.layer?.borderColor = NSColor.white.withAlphaComponent(0.13).cgColor
    scroll.documentView = host
    contentView = scroll
    NotificationCenter.default.addObserver(self, selector: #selector(resizePanel),
      name: NSView.frameDidChangeNotification, object: host)
    host.postsFrameChangedNotifications = true
  }

  @objc private func resizePanel() {
    guard let (anchor, visible) = placement else { return }
    let size = host.fittingSize
    let target = dropdownFrame(size: size, anchor: anchor, visible: visible)
    if frame != target { setFrame(target, display: true) }
    if host.frame.size != size { host.setFrameSize(size) }
  }

  func present(at button: NSStatusBarButton, pointer: CGPoint = NSEvent.mouseLocation) {
    // A status item can have a hidden proxy window or belong to another display.
    guard let screen = NSScreen.screens.first(where: { $0.frame.contains(pointer) })
      ?? button.window?.screen ?? NSScreen.main else { return }
    let visible = screen.visibleFrame
    let buttonRect = button.window?.convertToScreen(button.convert(button.bounds, to: nil))
    let center = buttonRect.flatMap { $0.contains(pointer) ? $0.midX : nil } ?? pointer.x
    let menuHeight = max(NSStatusBar.system.thickness, screen.frame.maxY - visible.maxY)
    let anchor = CGRect(x: center, y: screen.frame.maxY - menuHeight, width: 0, height: menuHeight)
    placement = (anchor, visible)
    anchorButton = button
    resizePanel()
    host.scrollToVisible(NSRect(x: 0, y: 0, width: 1, height: 1))
    let animate = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    alphaValue = animate ? 0 : 1
    makeKeyAndOrderFront(nil)
    if animate {
      NSAnimationContext.runAnimationGroup { context in
        context.duration = 0.14
        animator().alphaValue = 1
      }
    }
    let events: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
    outsideClick = NSEvent.addGlobalMonitorForEvents(matching: events) { [weak self] _ in
      self?.dismiss()
    }
    localClick = NSEvent.addLocalMonitorForEvents(matching: events) { [weak self] event in
      if let self, event.window !== self, event.window !== self.anchorButton?.window,
         event.window?.level != .popUpMenu, NSApp.currentEvent?.window?.parent !== self {
        self.dismiss()
      }
      return event
    }
  }

  func checkPlacement() {
    if let placement, !NSScreen.screens.contains(where: { $0.visibleFrame == placement.visible }) {
      dismiss()
    }
  }

  override func cancelOperation(_ sender: Any?) { dismiss() }
  func dismiss() {
    if let outsideClick { NSEvent.removeMonitor(outsideClick) }
    if let localClick { NSEvent.removeMonitor(localClick) }
    outsideClick = nil
    localClick = nil
    placement = nil
    anchorButton = nil
    orderOut(nil)
  }
}
