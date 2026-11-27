import SwiftUI

/// Placeholder until Task 12 renders the Markdown.
struct AboutView: View {
    let about: String
    let fileURL: URL

    var body: some View {
        ScrollView { Text(about).padding().frame(maxWidth: .infinity, alignment: .leading) }
    }
}
