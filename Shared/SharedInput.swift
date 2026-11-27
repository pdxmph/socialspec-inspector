import Foundation
import OSLog
import SocialSpecCore
import UniformTypeIdentifiers

/// What another app put on the share sheet: every link and piece of text, in order.
enum SharedInput {
    private static let log = Logger(subsystem: "com.mph.SocialSpecInspector", category: "share")

    static func strings(in items: [NSExtensionItem]) async -> [String] {
        var found: [String] = []
        for item in items {
            for provider in item.attachments ?? [] {
                let types = provider.registeredTypeIdentifiers
                log.info("shared attachment types: \(types.joined(separator: ", "), privacy: .public)")
                if let text = await firstText(from: provider, types: types) { found.append(text) }
            }
            if let text = item.attributedContentText?.string, !text.isEmpty { found.append(text) }
            if let text = item.attributedTitle?.string, !text.isEmpty { found.append(text) }
        }
        log.info("shared \(found.count, privacy: .public) strings")
        return found
    }

    /// Tries the attachment's link types first, then its text types, taking the first that loads as text.
    private static func firstText(from provider: NSItemProvider, types: [String]) async -> String? {
        let linkTypes = types.filter { UTType($0)?.conforms(to: .url) == true }
        let textTypes = types.filter { UTType($0)?.conforms(to: .text) == true && !linkTypes.contains($0) }
        for type in linkTypes + textTypes {
            do {
                let item = try await provider.loadItem(forTypeIdentifier: type)
                if let text = SharedItem.text(from: item) { return text }
                log.info("\(type, privacy: .public) loaded as \(String(describing: Swift.type(of: item)), privacy: .public), not text")
            } catch {
                log.info("\(type, privacy: .public) didn't load: \(error.localizedDescription, privacy: .public)")
            }
        }
        return nil
    }
}
