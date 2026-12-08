import AppKit
import SwiftUI

@main
struct TapTalkApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var recordingState = AppRecordingState.shared

    init() {
        // Setup runs at launch regardless of window state.
        // Dispatch ensures the main run loop is ready for Timer/hotkey registration.
        DispatchQueue.main.async {
            AppController.shared.setup()
        }
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarView()
        } label: {
            MenuBarLabel(isRecording: recordingState.isRecording)
        }
        .menuBarExtraStyle(.menu)

        WindowGroup(id: "main") {
            ContentView()
        }
        .defaultSize(width: 520, height: 480)
        .windowStyle(.hiddenTitleBar)
    }
}

// Shared observable for menu bar + pill feedback
final class AppRecordingState: ObservableObject {
    static let shared = AppRecordingState()
    @Published var isRecording = false
    private init() {}
}

// Stops the llama-server subprocess and the microphone on quit so neither outlives TapTalk.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        MenuBarMenuPlacement.shared.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        LlamaServerManager.shared.stop()
        AppController.shared.shutdownAudio()
    }

    // MenuBarExtra keeps TapTalk alive for the global hotkey when the user closes the main window.
    // Without this, AppKit's default (true) terminates the process on last-window-close and tears down the CGEvent tap.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}

// The status item lives for the whole run, so its label hands the scene's openWindow to AppKit-hosted
// views such as the pill; openWindow read inside an NSHostingView outside a scene does nothing.
private struct MenuBarLabel: View {
    @Environment(\.openWindow) private var openWindow
    let isRecording: Bool

    var body: some View {
        Image(systemName: isRecording ? "waveform.badge.mic" : "waveform")
            .accessibilityLabel("TapTalk")
            .onAppear { MainWindowOpener.shared.action = openWindow }
    }
}

final class MainWindowOpener {
    static let shared = MainWindowOpener()
    var action: OpenWindowAction?
    private init() {}

    func open() {
        action?(id: "main")
        NSApp.activate(ignoringOtherApps: true)
    }
}
