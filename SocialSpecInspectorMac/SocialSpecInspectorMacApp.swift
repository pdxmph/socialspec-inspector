import Sparkle
import SwiftUI

@main
struct SocialSpecInspectorMacApp: App {
    /// Sparkle's updater, alive for the app's lifetime. It reads SUFeedURL and SUPublicEDKey from
    /// Info.plist (project.yml). Debug builds never start it, so a dev build doesn't update itself.
    private let updaterController = SPUStandardUpdaterController(
        startingUpdater: Self.startsUpdater, updaterDelegate: nil, userDriverDelegate: nil)

    private static var startsUpdater: Bool {
        #if DEBUG
        false
        #else
        true
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Check for Updates…") { updaterController.updater.checkForUpdates() }
            }
        }
    }
}
