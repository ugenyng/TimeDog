import Cocoa
import SwiftUI
import TimeDogCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private let store = TimerStore()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.action = #selector(togglePopover)
            button.target = self
            button.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
            button.setAccessibilityLabel("TimeDog")
            if let icon = NSImage(named: "MenuBarIcon") {
                icon.isTemplate = true
                button.image = icon
                button.imagePosition = .imageLeading
            }
        }

        let host = NSHostingController(rootView: PopoverView().environmentObject(store))
        host.sizingOptions = .preferredContentSize
        popover = NSPopover()
        popover.behavior = .transient
        popover.appearance = NSAppearance(named: .darkAqua)
        popover.contentViewController = host

        // Common mode keeps the clock moving while a menu is open.
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.update() }
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        update()
    }

    private func update() {
        store.refresh()
        guard let button = statusItem.button else { return }
        // Without the bundle resources (`swift run`) the emoji stands in for the icon.
        let icon = button.image == nil ? "⏳" : ""
        let time = store.running == nil ? "" : " " + DurationFormat.menuBar(store.runningElapsed)
        if button.title != icon + time { button.title = icon + time }
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            update()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}
