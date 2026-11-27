import SwiftUI
import SocialSpecCore

/// following.opml: who this person follows, grouped by their folders.
struct FollowingView: View {
    let document: OPMLDocument?
    /// The file as published, for handing the whole list to a reader.
    let opml: String
    let siteName: String
    @State private var query = ""

    private var fileName: String {
        "\(siteName.replacing(/[^\w .-]/, with: "")) following.opml"
    }

    var body: some View {
        if let document {
            List {
                Section {
                    ShareLink(item: OPMLFile(text: opml, name: fileName), preview: SharePreview(fileName)) {
                        Label("Share the Whole List (OPML)", systemImage: "square.and.arrow.up")
                    }
                } footer: {
                    Text("Most feed readers can import this file to follow everyone on the list.")
                }
                Section {
                    ForEach(filtered(document)) { group in
                        Section(group.heading ?? "") {
                            ForEach(group.entries) { FollowingRow(entry: $0) }
                        }
                    }
                } header: {
                    Text("\(document.title ?? "Following") · \(document.count) \(document.count == 1 ? "site" : "sites")")
                }
            }
            .modifier(SearchIfLong(enabled: document.count > 25, query: $query, count: document.count))
        } else {
            UnreadableFileView()
        }
    }

    private func filtered(_ doc: OPMLDocument) -> [OPMLGroup] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return doc.groups }
        return doc.groups.compactMap { g in
            let hits = g.entries.filter {
                $0.name.lowercased().contains(q) || ($0.site?.absoluteString.lowercased().contains(q) ?? false)
            }
            return hits.isEmpty ? nil : OPMLGroup(heading: g.heading, entries: hits)
        }
    }
}

private struct SearchIfLong: ViewModifier {
    let enabled: Bool
    @Binding var query: String
    let count: Int

    func body(content: Content) -> some View {
        if enabled {
            content.searchable(text: $query, prompt: "Filter \(count) sites")
        } else {
            content
        }
    }
}

private struct FollowingRow: View {
    let entry: OPMLEntry

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                if let site = entry.site {
                    Link(entry.name, destination: site).font(.body.weight(.semibold))
                    Text(site.displayHost).font(.caption).foregroundStyle(.secondary)
                } else {
                    Text(entry.name).font(.body.weight(.semibold))
                }
            }
            Spacer()
            if let feed = entry.feed {
                Menu {
                    Button("Copy Feed URL", systemImage: "doc.on.doc") { Pasteboard.copy(feed.absoluteString) }
                    ShareLink("Share Feed", item: feed)
                } label: {
                    Image(systemName: "dot.radiowaves.up.forward")
                        .accessibilityLabel("Feed options for \(entry.name)")
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
            }
        }
    }
}

enum Pasteboard {
    static func copy(_ string: String) {
        #if os(iOS)
        UIPasteboard.general.string = string
        #else
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(string, forType: .string)
        #endif
    }
}

/// following.opml as a file, for sharing or importing into a reader.
struct OPMLFile: Transferable {
    let text: String
    let name: String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .xml) { Data($0.text.utf8) }
            .suggestedFileName { $0.name }
    }
}
