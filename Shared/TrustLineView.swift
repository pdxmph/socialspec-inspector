import SwiftUI
import SocialSpecCore

/// "From mph.example · ✓ verified by hachyderm.io"
struct TrustLineView: View {
    let site: URL
    let trust: Trust

    var body: some View {
        HStack(spacing: 4) {
            Text("From")
            Link(site.displayHost, destination: site)
            Text("·")
            Label(trust.line, systemImage: trust.isTrusted ? "checkmark.seal" : "exclamationmark.triangle")
                .labelStyle(.titleAndIcon)
                .foregroundStyle(trust.isTrusted ? Color.green : Color.orange)
                .italic(!trust.isTrusted)
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .lineLimit(2)
        .accessibilityElement(children: .combine)
    }
}

extension URL {
    /// The host without `www.`, for showing a site's name.
    var displayHost: String {
        (host() ?? absoluteString).replacing(/^www\./, with: "")
    }
}
