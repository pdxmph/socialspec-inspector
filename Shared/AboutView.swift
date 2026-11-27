import MarkdownUI
import SwiftUI
import SocialSpecCore

/// about.md, rendered natively: no scripts, forms or styles, links open outside.
struct AboutView: View {
    let document: AboutDocument

    init(about: String, fileURL: URL) {
        document = AboutDocument(about: about, fileURL: fileURL)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let summary = document.summary {
                    Text(summary).font(.headline)
                }
                Markdown(document.markdown)
                    .markdownTheme(.gitHub.text { BackgroundColor(nil) })
                    .textSelection(.enabled)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
