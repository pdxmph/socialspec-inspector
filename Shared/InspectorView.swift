import SwiftUI
import SocialSpecCore

/// A person's SocialSpec profile: header, trust line and the tabs their site has.
struct InspectorView: View {
    @State var model: InspectorModel
    var onClose: (() -> Void)?

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("SocialSpec")
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                #if os(iOS)
                .toolbar {
                    if let onClose {
                        ToolbarItem(placement: .confirmationAction) { Button("Done", action: onClose) }
                    }
                }
                #endif
        }
        #if os(macOS)
        // A Mac share sheet has no window toolbar, so the Done button goes in a bar of its own.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let onClose {
                HStack {
                    Spacer()
                    Button("Done", action: onClose)
                        .keyboardShortcut(.defaultAction)
                    Button("", action: onClose)
                        .keyboardShortcut(.cancelAction)
                        .hidden()
                        .frame(width: 0)
                }
                .padding(10)
                .background(.bar)
            }
        }
        #endif
        .task { await model.start() }
        // Links in someone else's content may only open web, mail and phone links.
        .environment(\.openURL, OpenURLAction { url in SafeURL.allowed(url) ? .systemAction : .discarded })
    }

    @ViewBuilder private var content: some View {
        switch model.state {
        case .loading:
            VStack(spacing: 8) {
                ProgressView("Looking for SocialSpec files…")
                if let step = model.step {
                    Text(step.line)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .message(let text):
            ContentUnavailableView {
                Label("No profile to show", systemImage: "person.crop.circle.badge.questionmark")
            } description: {
                Text(text).textSelection(.enabled)
            }
        case .loaded(let profile, let parsed):
            loaded(profile, parsed)
        }
    }

    private func loaded(_ profile: SocialProfile, _ parsed: ParsedSite) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(profile.account.displayName.isEmpty ? profile.account.acct : profile.account.displayName)
                        .font(.title2.bold())
                    Spacer()
                    SiteActionsMenu(site: profile.site.origin, feed: profile.site.feedURL)
                }
                Text("@\(profile.account.acct)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                TrustLineView(site: profile.site.origin, trust: profile.trust)
                if profile.site.tabs.count > 1 {
                    Picker("Section", selection: $model.tab) {
                        ForEach(profile.site.tabs, id: \.self) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .padding(.top, 6)
                }
            }
            .padding()
            Divider()
            tabContent(profile, parsed)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }

    @ViewBuilder private func tabContent(_ profile: SocialProfile, _ parsed: ParsedSite) -> some View {
        let site = profile.site
        switch model.tab {
        case .blog:
            if let feedURL = site.feedURL { BlogView(feedURL: feedURL, fetcher: model.loader.fetcher) }
        case .about:
            if let document = parsed.about {
                AboutView(document: document, fileURL: site.aboutURL ?? site.origin, fetcher: model.loader.fetcher)
            }
        case .following:
            if let opml = site.following {
                FollowingView(document: parsed.following, opml: opml, siteName: site.origin.displayHost)
            }
        case .contact:
            if let vcard = site.contact, let card = parsed.contact {
                ContactView(vcard: vcard, card: card, siteName: site.origin.displayHost)
            }
        }
    }
}

/// Shown in a tab whose file didn't parse.
struct UnreadableFileView: View {
    var body: some View {
        ContentUnavailableView("Couldn't read this file.", systemImage: "doc.questionmark")
    }
}

/// Copy or hand on this person's feed and site, for a reader or your own following list.
private struct SiteActionsMenu: View {
    let site: URL
    let feed: URL?

    var body: some View {
        Menu {
            if let feed {
                Button("Copy Feed URL", systemImage: "doc.on.doc") { Pasteboard.copy(feed.absoluteString) }
                ShareLink("Share Feed…", item: feed)
                Divider()
            }
            Button("Copy Site URL", systemImage: "link") { Pasteboard.copy(site.absoluteString) }
            Link(destination: site) { Label("Open Site", systemImage: "safari") }
        } label: {
            Image(systemName: "ellipsis.circle")
                .font(.title3)
                .accessibilityLabel("Feed and site")
        }
        #if os(macOS)
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        #endif
    }
}
