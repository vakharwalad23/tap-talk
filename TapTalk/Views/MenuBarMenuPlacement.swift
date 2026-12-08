import AppKit

// Places the menu bar menu like the Control Center menus (Wi-Fi, Bluetooth) instead of the
// default status item menu spot: its top right under the menu bar, whatever the bar's height
// (30 pt on an external display, 38 pt under a notch), opening to the right (left edges lined
// up with the item's highlight) when there is room, to the left (right edges lined up) otherwise.
// MenuBarExtra hides its NSStatusItem, so the menu window is moved once tracking has started.
@MainActor
final class MenuBarMenuPlacement {
    static let shared = MenuBarMenuPlacement()

    private static let gapUnderMenuBar: CGFloat = 0.5
    private static let leftOverhang: CGFloat = 1
    private static let rightOverhang: CGFloat = 2
    private static let screenMargin: CGFloat = 6

    private var observer: NSObjectProtocol?

    private init() {}

    func start() {
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(
            forName: NSMenu.didBeginTrackingNotification, object: nil, queue: .main
        ) { notification in
            guard let menu = notification.object as? NSMenu, menu.supermenu == nil else { return }
            // The menu window exists once tracking is under way.
            RunLoop.main.perform(inModes: [.eventTracking, .common]) {
                MainActor.assumeIsolated { MenuBarMenuPlacement.shared.place() }
            }
        }
    }

    private func place() {
        guard let barWindow = NSApp.windows.first(where: {
            $0.isVisible && NSStringFromClass(type(of: $0)) == "NSStatusBarWindow"
        }), let screen = barWindow.screen else { return }
        let anchor = barWindow.frame
        guard let window = NSApp.windows.first(where: {
            $0.isVisible && $0 !== barWindow
                && $0.level.rawValue >= NSWindow.Level.popUpMenu.rawValue
                && $0.frame.minX < anchor.maxX && $0.frame.maxX > anchor.minX
        }) else { return }

        var frame = window.frame
        // Only the status item's menu, which macOS opens right under the item.
        guard abs(frame.maxY - anchor.minY) < 16 else { return }

        let visible = screen.visibleFrame
        let opensRight = anchor.minX - Self.leftOverhang
        let opensLeft = anchor.maxX + Self.rightOverhang - frame.width
        let fitsRight = opensRight + frame.width <= visible.maxX - Self.screenMargin
        frame.origin.x = min(max(fitsRight ? opensRight : opensLeft, visible.minX + Self.screenMargin),
                             visible.maxX - Self.screenMargin - frame.width)

        // The visible area starts under the menu bar, unless the bar hides itself.
        let barBottom = visible.maxY < screen.frame.maxY ? visible.maxY : anchor.minY
        frame.origin.y = barBottom - Self.gapUnderMenuBar - frame.height
        window.setFrameOrigin(frame.origin)
    }
}
