import MarkdownUI
import SwiftUI
import SocialSpecCore

/// about.md, rendered natively: no scripts, forms or styles; images only from the document's own
/// list, fetched through the capped fetcher and decoded small.
struct AboutView: View {
    let document: AboutDocument
    let fileURL: URL
    let fetcher: Fetching

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let summary = document.summary {
                    Text(summary).font(.headline)
                }
                Markdown(document.markdown)
                    .markdownTheme(.gitHub.text { BackgroundColor(nil) })
                    .markdownImageProvider(CappedImageProvider(allowed: Set(document.imageURLs), fetcher: fetcher))
                    .markdownInlineImageProvider(CappedInlineImageProvider(allowed: Set(document.imageURLs), fetcher: fetcher))
                    .textSelection(.enabled)
                if document.truncated {
                    Link("This page continues on the site", destination: fileURL)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Loads an image only when it is one of the document's own, through the app's fetcher, decoded to at most 1600 px.
enum CappedImageLoader {
    static let maxPixels = 1600

    static func load(_ url: URL, allowed: Set<URL>, fetcher: Fetching) async -> Image? {
        guard allowed.contains(url) else { return nil }
        let r = await fetcher.get(url)
        guard r.status == 200, let data = r.body else { return nil }
        let image = await Task.detached { ImageDecoding.thumbnail(data, maxPixels: maxPixels) }.value
        return image.map { Image(decorative: $0, scale: 1) }
    }
}

struct CappedImageProvider: ImageProvider {
    let allowed: Set<URL>
    let fetcher: Fetching

    func makeImage(url: URL?) -> some View {
        CappedImageView(url: url, allowed: allowed, fetcher: fetcher)
    }
}

private struct CappedImageView: View {
    let url: URL?
    let allowed: Set<URL>
    let fetcher: Fetching
    @State private var image: Image?

    var body: some View {
        Group {
            if let image {
                image.resizable().aspectRatio(contentMode: .fit).clipShape(.rect(cornerRadius: 4))
            } else {
                Color.clear.frame(height: 0)
            }
        }
        .task(id: url) {
            if let url { image = await CappedImageLoader.load(url, allowed: allowed, fetcher: fetcher) }
        }
    }
}

struct CappedInlineImageProvider: InlineImageProvider {
    let allowed: Set<URL>
    let fetcher: Fetching

    struct NotLoaded: Error {}

    func image(with url: URL, label: String) async throws -> Image {
        guard let image = await CappedImageLoader.load(url, allowed: allowed, fetcher: fetcher) else { throw NotLoaded() }
        return image
    }
}
