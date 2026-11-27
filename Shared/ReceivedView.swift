import SwiftUI

/// Device check only: shows exactly what the sharing app sent. Replaced by the inspector in Task 13.
struct ReceivedView: View {
    let strings: [String]
    let onClose: () -> Void

    var body: some View {
        NavigationStack {
            List {
                if strings.isEmpty { Text("Nothing was shared.") }
                ForEach(Array(strings.enumerated()), id: \.offset) { _, string in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(string).font(.system(.body, design: .monospaced)).textSelection(.enabled)
                        Button("Copy") { copy(string) }.font(.caption)
                    }
                }
            }
            .navigationTitle("Received")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done", action: onClose) } }
        }
    }

    private func copy(_ string: String) {
        #if os(iOS)
        UIPasteboard.general.string = string
        #else
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(string, forType: .string)
        #endif
    }
}
