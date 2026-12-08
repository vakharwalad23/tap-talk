import SwiftUI

// Rendered as a real NSMenu (.menu MenuBarExtra style), so hover, keyboard navigation, the
// status item highlight and the menu glass, edge and shadow all come from the system.
struct MenuBarView: View {
    @Environment(\.openWindow) private var openWindow
    @ObservedObject private var updates = UpdateService.shared

    var body: some View {
        Button {
            openMainWindow()
        } label: {
            Label("Open TapTalk", systemImage: "macwindow")
        }
        .keyboardShortcut("o")

        // The Record page carries the command or download button for it.
        if let notice = updates.notice {
            Button {
                AppNavigation.shared.selection = .record
                openMainWindow()
            } label: {
                Label("Update available: \(notice.version)", systemImage: "arrow.down.circle")
            }
            .keyboardShortcut("u")
        }

        Divider()

        Button {
            NSApp.terminate(nil)
        } label: {
            Label("Quit TapTalk", systemImage: "power")
        }
        .keyboardShortcut("q")
    }

    private func openMainWindow() {
        openWindow(id: "main")
        NSApp.activate(ignoringOtherApps: true)
    }
}
