import Foundation
import UniformTypeIdentifiers

/// What another app put on the share sheet: every URL and plain-text attachment, in order.
enum SharedInput {
    static func strings(in items: [NSExtensionItem]) async -> [String] {
        var found: [String] = []
        for item in items {
            for provider in item.attachments ?? [] {
                if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier),
                   let url = try? await provider.loadItem(forTypeIdentifier: UTType.url.identifier) as? URL {
                    found.append(url.absoluteString)
                } else if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier),
                          let text = try? await provider.loadItem(forTypeIdentifier: UTType.plainText.identifier) as? String {
                    found.append(text)
                }
            }
            if let text = item.attributedContentText?.string, !text.isEmpty { found.append(text) }
        }
        return found
    }
}
