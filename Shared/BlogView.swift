import SwiftUI
import SocialSpecCore

/// The site's recent posts, from its feed.
struct BlogView: View {
    let feedURL: URL
    let fetcher: Fetching
    @State private var feed: Feed?
    @State private var failed = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        Group {
            if let feed {
                List {
                    if let title = feed.title { Text(title).font(.headline) }
                    ForEach(feed.items) { item in row(item) }
                    if let home = feed.home {
                        Link("More at \(home.displayHost)", destination: home)
                    }
                }
            } else if failed {
                ContentUnavailableView {
                    Label("Couldn't load the feed.", systemImage: "dot.radiowaves.up.forward")
                } actions: {
                    Link("Open the feed", destination: feedURL)
                }
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task(id: feedURL) { await load() }
    }

    private func row(_ item: FeedItem) -> some View {
        Button {
            if let url = item.url { openURL(url) }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                if let date = item.date {
                    Text(date, format: .dateTime.year().month(.abbreviated).day())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if let title = item.title { Text(title).font(.headline) }
                if let summary = item.summary {
                    Text(summary).font(.subheadline).foregroundStyle(item.title == nil ? .primary : .secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(item.url == nil)
    }

    private func load() async {
        let r = await fetcher.get(feedURL)
        if r.status == 200, let text = r.text, let parsed = FeedParser.parse(text, baseURL: r.finalURL) {
            feed = parsed
        } else {
            failed = true
        }
    }
}
