import AppIntents
import SocialSpecCore
#if os(iOS)
import UIKit
#else
import AppKit
#endif

/// "Inspect a Profile": opens the app on a profile link or @user@server, or on what's on the clipboard.
/// Shows up in Shortcuts and Spotlight; give it a keyboard shortcut in the Shortcuts app.
struct InspectProfileIntent: AppIntent {
    static let title: LocalizedStringResource = "Inspect a Profile"
    static let description = IntentDescription(
        "Opens SocialSpec Inspector on a Mastodon profile. Leave Profile empty to use the link on the clipboard.")
    static let supportedModes: IntentModes = .foreground

    @Parameter(title: "Profile", description: "A profile link or @user@server. Empty: the clipboard.")
    var profile: String?

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let text = IntentInput.text(given: profile, clipboard: Self.clipboard()) else {
            return .result(dialog: "Copy a profile link first, or give the action a profile.")
        }
        InspectRouter.shared.pending = InspectRequest(text: text)
        return .result(dialog: "Inspecting \(text)")
    }

    @MainActor
    private static func clipboard() -> String? {
        #if os(iOS)
        UIPasteboard.general.string
        #else
        NSPasteboard.general.string(forType: .string)
        #endif
    }
}

struct InspectorShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: InspectProfileIntent(),
            phrases: ["Inspect a profile with \(.applicationName)", "Inspect the clipboard in \(.applicationName)"],
            shortTitle: "Inspect a Profile",
            systemImageName: "magnifyingglass")
    }
}
