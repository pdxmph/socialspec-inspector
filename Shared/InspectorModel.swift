import Foundation
import Observation
import SocialSpecCore

/// Turns what was shared (or pasted) into a loaded profile or a plain message.
@Observable
final class InspectorModel {
    enum State {
        case loading
        case loaded(SocialProfile, ParsedSite)
        case message(String)
    }

    let input: [String]
    let loader: ProfileLoader
    /// Where a found profile is remembered for the home screen's recent list.
    let recents: RecentLookupStore?
    private(set) var state: State = .loading
    /// What the load is waiting on, shown under the spinner.
    private(set) var step: LoadStep?
    var tab: InspectorTab = .blog
    /// The tab to open on when the site has it; otherwise the first one it has.
    var preferredTab: InspectorTab?

    init(input: [String], loader: ProfileLoader, recents: RecentLookupStore? = .shared) {
        self.input = input
        self.loader = loader
        self.recents = recents
    }

    func start() async {
        guard let ref = ProfileLink.parse(input) else {
            state = .message(InspectorMessage.notAProfile(input))
            return
        }
        let outcome = await loader.load(ref) { step in
            Task { @MainActor in self.step = step }
        }
        if case .found(let profile) = outcome {
            recents?.record(handle: ref.acct, name: profile.account.displayName)
            let site = profile.site
            let parsed = await Task.detached(priority: .userInitiated) { ParsedSite(site) }.value
            let tabs = profile.site.tabs
            tab = preferredTab.flatMap { tabs.contains($0) ? $0 : nil } ?? tabs.first ?? .blog
            state = .loaded(profile, parsed)
        } else {
            state = .message(outcome.message(for: ref) ?? "")
        }
    }
}

extension ProfileLoader {
    /// The loader the app and the share extensions use.
    static let live = ProfileLoader(fetcher: URLSessionFetcher(), cache: ProbeCache())
}
