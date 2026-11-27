# SocialSpec Inspector Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An iPhone and Mac app whose share extension takes a Mastodon profile link (from Ivory or any app) and shows Blog, About, Following and Contact from the person's own site's SocialSpec files.

**Architecture:** A Swift package `SocialSpecCore` at the repo root holds everything that isn't UI: link parsing, fetching with limits, account lookup, site probing, the four parsers and the loader that picks a site and a trust level. It is tested with `swift test` against fixtures. `Shared/` holds the SwiftUI views, used by four targets: the iOS app, the iOS share extension, the Mac app and the Mac share extension. Scaffolded and shipped by the factory.

**Tech Stack:** Swift 6.2 tools, SwiftUI, iOS 26 / macOS 26, Swift Testing, XcodeGen via the factory, Foundation `XMLParser`, MarkdownUI (`gonzalezreal/swift-markdown-ui`) for About, Sparkle 2.10.0 (from the template).

**Spec:** corpus `products/socialspec/socialspec-inspector-design.md` (`corpus:01M8DDMVS0CF0C7BX49ZV2ASAV`), https://mikes-mac-mini.taild4384.ts.net/code/corpus/products/socialspec/socialspec-inspector-design.md. The userscript it ports: `gh gist view f229429d549d69cc4753bb7cd6041a34 --raw`. Where the spec says something it wins; where it is silent, the userscript's behaviour is the spec.

## Global Constraints

- Repo: `~/code/socialspec-inspector`. Slug `socialspec-inspector`, name "SocialSpec Inspector", scheme `SocialSpecInspector` / `SocialSpecInspectorMac`.
- Bundle ids: `com.mph.SocialSpecInspector`, `com.mph.SocialSpecInspector.Share`, `com.mph.SocialSpecInspector.Mac`, `com.mph.SocialSpecInspector.Mac.Share`. Fixed once shipped.
- Minimum iOS 26.0, macOS 26.0. Everything ships through `factory`; no release scripts in this repo.
- Limits: 10 s timeout per request, 2 MB cap per file, at most 4 sites, at most 15 feed items, at most 12 images in About, 6 hour cache.
- User-Agent: `SocialSpecInspector/<CFBundleShortVersionString> (+https://socialspec.org)`.
- No analytics, accounts, crash reporting or server of ours. Requests go only to the person's Mastodon server(s) and their site.
- All fetched content is untrusted: no scripts, forms or styles rendered; no crash on malformed input.
- Nothing about Mike or puddingtime in what the app shows or how it behaves (signing, bundle prefix and dist hosting are his, by decision).
- Copy rules for trust lines, exactly: `verified by <host>`, `site links back to this account`, `linked from profile, not verified`.
- **Deviation from the spec (plan author's call):** no App Group. The spec put the 6 h cache in a shared App Group; on iOS a new App Group needs Mike in the developer portal and breaks cloud signing (factory papercut "A new iOS app with App Groups cannot be archived"). Each process keeps its own in-memory cache instead. The closeout task records this in the design doc.
- Every status note during the run opens "Task x/17"; the checklist lives in `.claude/TASKS.md` (gitignored).

## Review Focus

1. **A response that never ends or is huge** (a 50 MB "about.md", a slow drip): stop at 2 MB or 10 s, treat it as absent, and keep the share sheet responsive. → Task 4 `capsBodyAtTwoMegabytes`, `timesOutAsMissing`.
2. **Sites that answer every path with a 200 HTML page**: no tabs from those, and "nothing found" names the site. → Task 7 `htmlForEverythingSiteHasNothing`.
3. **Ivory shares a link shape we didn't plan for** (`/@user/with_replies`, `/users/user`, the handle in a sentence, a trailing slash, an `ivory://` link wrapping an https one): parse what can be parsed, otherwise the plain message showing the link. → Task 3 parser tests.
4. **Malformed files** (broken XML, a vCard with folded lines and escapes, front matter without a closing `---`): render what parses; an unparseable file shows "Couldn't read this file." in its tab, never a crash. → Tasks 8, 9 malformed-input tests.
5. **Redirects and relative URLs** (`http` → `https`, `example.com` → `www.example.com`, relative image and link paths in about.md, relative feed links): resolve against the final URL after redirects. → Task 7 `relativeFeedLinkResolvesAgainstFinalURL`, Task 12 `resolvesRelativeImageAgainstFileURL`.

---

### Task 1: Scaffold the app and the core package

**Files:**
- Create (by `factory new`): `factory.yml`, `project.yml`, `CLAUDE.md`, `docs/release.md`, `.gitignore`, `SocialSpecInspector/`, `SocialSpecInspectorMac/`, `Shared/ContentView.swift`
- Create: `Package.swift`, `Sources/SocialSpecCore/SocialSpecCore.swift`, `Tests/SocialSpecCoreTests/SmokeTests.swift`, `Tests/SocialSpecCoreTests/Fixtures/.keep`
- Modify: `project.yml`, `factory.yml`, `.gitignore`

**Interfaces:**
- Produces: package product `SocialSpecCore` (library), test target `SocialSpecCoreTests` with `resources: [.copy("Fixtures")]`; `public enum SocialSpecCore { public static let userAgent: String }`.

- [ ] **Step 1:** `cd ~/code && factory new socialspec-inspector --name "SocialSpec Inspector" --platforms ios,mac --blurb "SocialSpec profiles from your Mastodon app" --dir ~/code/socialspec-inspector`. Expected: `write` lines, xcodegen success, `git init`. It never overwrites, so the existing `docs/superpowers/plans/` stays.
- [ ] **Step 2:** In `project.yml`: add package `SocialSpecCore: {path: .}` and make both app targets depend on product `SocialSpecCore`. Remove `com.apple.security.application-groups` from the **iOS** target's entitlements (see the deviation in Global Constraints). Leave the Mac target's entitlements exactly as the template wrote them.
- [ ] **Step 3:** Write `Package.swift` on the rss-apple pattern (`~/code/rss-apple/Package.swift`): tools 6.2, platforms `.iOS(.v26), .macOS(.v26)`, library `SocialSpecCore`, test target with Fixtures. `SocialSpecCore.userAgent` reads `CFBundleShortVersionString` from `Bundle.main`, falling back to `"dev"`.
- [ ] **Step 4:** Test `SmokeTests.userAgentNamesTheApp`: `#expect(SocialSpecCore.userAgent.hasPrefix("SocialSpecInspector/"))` and `#expect(SocialSpecCore.userAgent.contains("+https://socialspec.org"))`. Run `swift test`. Expected: PASS.
- [ ] **Step 5:** Add `.claude/` to `.gitignore`; write `.claude/TASKS.md` with Tasks 1 to 17 as checkboxes.
- [ ] **Step 6:** `factory doctor`, `factory build ios`, `factory build mac`. Expected: no `FAIL` lines (a Mac profile `FAIL` is expected until Task 2), both builds succeed.
- [ ] **Step 7:** Commit `chore: scaffold SocialSpec Inspector with the factory and a core package`.

### Task 2: Bare share extensions and the Ivory device check

**Files:**
- Create: `SocialSpecInspectorShare/{Info.plist,SocialSpecInspectorShare.entitlements,ShareViewController.swift}`, `SocialSpecInspectorMacShare/{Info.plist,SocialSpecInspectorMacShare.entitlements,ShareViewController.swift}`, `Shared/SharedInput.swift`, `Shared/ReceivedView.swift`, `docs/ivory-share-check.md`
- Modify: `project.yml`, `factory.yml`

**Interfaces:**
- Produces: `enum SharedInput { static func strings(in items: [NSExtensionItem]) async -> [String] }` returns every URL (`absoluteString`) and plain text attachment, in order. Task 13 replaces `ReceivedView` with the inspector; it keeps `SharedInput`.

- [ ] **Step 1:** Add targets `SocialSpecInspectorShare` (iOS) and `SocialSpecInspectorMacShare` (macOS) to `project.yml`, copying the shape of `RSSTriageShare` / `RSSTriageMacShare` in `~/code/rss-apple/project.yml` (`com.apple.share-services`, `NSExtensionActivationSupportsWebURLWithMaxCount: 1`, `NSExtensionActivationSupportsText: true`, `APPLICATION_EXTENSION_API_ONLY: YES`, embedded in its app). iOS extension entitlements: none. Mac extension entitlements: `app-sandbox`, `network.client`, the Mac app's group `WS4GXJ44LJ.com.mph.SocialSpecInspector`, `com.apple.application-identifier`, `com.apple.developer.team-identifier`. Both depend on `SocialSpecCore`.
- [ ] **Step 2:** `factory.yml`: `platforms.mac.profiles: [com.mph.SocialSpecInspector.Mac, com.mph.SocialSpecInspector.Mac.Share]`.
- [ ] **Step 3:** The controllers follow `~/code/rss-apple/RSSTriageShare/ShareViewController.swift` and its Mac twin (host a SwiftUI view, close on Done). `ReceivedView(strings:onClose:)` lists each received string in monospaced text, with a Copy button.
- [ ] **Step 4:** `factory build ios`, `factory build mac`. Expected: both succeed.
- [ ] **Step 5:** `factory profiles --check`. **Stop for Mike's go-ahead** before `factory profiles --yes`: it registers the two Mac bundle ids and makes Developer ID profiles in his developer account.
- [ ] **Step 6:** With the go-ahead: `factory profiles --yes`, `factory local` (Mac, install into `/Applications`), `factory release ios` (ad hoc, to his iPhone `mph16Pro`).
- [ ] **Step 7:** **Mike, at the keyboard:** in Ivory on iPhone and on Mac, open a local profile and a remote profile, share each to SocialSpec Inspector, and paste what `ReceivedView` shows. Also note whether Ivory on Mac lists the extension at all.
- [ ] **Step 8:** Record the received strings verbatim in `docs/ivory-share-check.md`, and add them as cases to Task 3's tests. If the Mac extension isn't offered, Task 15 runs; otherwise Task 15 is skipped.
- [ ] **Step 9:** Commit `feat: share extensions that show what Ivory sends`.

iOS work (Tasks 3 to 12) doesn't wait on Steps 6 to 8.

### Task 3: Parse a profile link

**Files:**
- Create: `Sources/SocialSpecCore/ProfileLink.swift`, `Tests/SocialSpecCoreTests/ProfileLinkTests.swift`

**Interfaces:**
- Produces: `public struct ProfileRef: Equatable, Sendable { public let user: String; public let home: String; public let viewedOn: String? }` (`home` and `viewedOn` are lowercase hosts; `viewedOn` is set only when it differs from `home`). `public enum ProfileLink { public static func parse(_ input: String) -> ProfileRef?; public static func parse(_ inputs: [String]) -> ProfileRef? }` (the first input that parses).

- [ ] **Step 1: Write the failing tests** in `ProfileLinkTests`:
  - `localProfile`: `"https://hachyderm.io/@mph"` → `ProfileRef(user: "mph", home: "hachyderm.io", viewedOn: nil)`
  - `remoteProfileSeenFromHome`: `"https://hachyderm.io/@jane@example.social"` → `user "jane", home "example.social", viewedOn "hachyderm.io"`
  - `profileSubpaths`: `"https://mastodon.social/@mph/with_replies"` and `"https://mastodon.social/@mph/"` → `user "mph", home "mastodon.social"`
  - `usersPath`: `"https://mastodon.social/users/mph"` → `user "mph", home "mastodon.social"`
  - `bareHandle`: `"@mph@hachyderm.io"` and `"mph@hachyderm.io"` → `user "mph", home "hachyderm.io"`
  - `handleInsideText`: `"Check out https://hachyderm.io/@mph on Mastodon"` → `user "mph"`
  - `hostCaseFolds`: `"https://Hachyderm.IO/@mph"` → `home "hachyderm.io"`
  - `statusLinkIsNotAProfile`: `"https://hachyderm.io/@mph/113456789"` → `nil`
  - `notAProfile`: `"https://example.com/blog/post"`, `"hello"`, `""` → `nil`
  - `firstParsableInputWins`: `parse(["hello", "https://hachyderm.io/@mph"])` → `user "mph"`
  - plus one case per string recorded in `docs/ivory-share-check.md` (Task 2), when that exists.
- [ ] **Step 2:** `swift test --filter ProfileLinkTests`. Expected: FAIL (no `ProfileLink`).
- [ ] **Step 3:** Implement. Pull the first `https?://…` URL out of the text with `NSDataDetector`, else match a handle with `^@?([A-Za-z0-9_.-]+)@([A-Za-z0-9.-]+\.[A-Za-z]{2,})$`. A path segment that is all digits after `@user` means a status.
- [ ] **Step 4:** `swift test --filter ProfileLinkTests`. Expected: PASS.
- [ ] **Step 5:** Commit `feat: parse Mastodon profile links and handles`.

### Task 4: Fetch with limits

**Files:**
- Create: `Sources/SocialSpecCore/Fetching.swift`, `Tests/SocialSpecCoreTests/FetchingTests.swift`, `Tests/SocialSpecCoreTests/Support/StubFetcher.swift`

**Interfaces:**
- Produces:
  - `public struct FetchResult: Sendable { public let status: Int; public let body: Data?; public let finalURL: URL; public let contentType: String; public var text: String? }` (`status` 0 for network failure, timeout or an oversized body; `contentType` lowercased, without parameters; `text` is UTF-8 with an ISO Latin-1 fallback).
  - `public protocol Fetching: Sendable { func get(_ url: URL) async -> FetchResult }`
  - `public struct URLSessionFetcher: Fetching { public init(timeout: TimeInterval = 10, maxBytes: Int = 2_000_000, session: URLSession = .shared) }`
  - Test support: `final class StubFetcher: Fetching { init(_ routes: [String: StubResponse]); private(set) var requested: [URL] }`, `struct StubResponse { status, body: String, contentType, finalURL: String? }`. An unknown URL returns 404.

- [ ] **Step 1: Write the failing tests** with a `URLProtocol` stub registered on an ephemeral `URLSessionConfiguration`:
  - `sendsUserAgent`: the request's `User-Agent == SocialSpecCore.userAgent`
  - `capsBodyAtTwoMegabytes`: a 2_000_001-byte body → `status == 0`, `body == nil`
  - `timesOutAsMissing`: with `timeout: 0.2` and a stub that never answers → `status == 0` within 1 s
  - `reportsFinalURLAfterRedirect`: a 301 from `http://a.test/x` to `https://a.test/x` → `finalURL.absoluteString == "https://a.test/x"`
  - `contentTypeWithoutParameters`: `"Text/HTML; charset=utf-8"` → `"text/html"`
- [ ] **Step 2:** `swift test --filter FetchingTests`. Expected: FAIL.
- [ ] **Step 3:** Implement `URLSessionFetcher.get` with `session.bytes(for:)`: stop reading past `maxBytes`, set `timeoutInterval` and the header on the request, and catch everything into `status 0`.
- [ ] **Step 4:** `swift test --filter FetchingTests`. Expected: PASS.
- [ ] **Step 5:** Commit `feat: fetch with a timeout, a size cap and the app's User-Agent`.

### Task 5: Look up the account

**Files:**
- Create: `Sources/SocialSpecCore/Account.swift`, `Sources/SocialSpecCore/AccountLookup.swift`, `Tests/SocialSpecCoreTests/AccountLookupTests.swift`, `Tests/SocialSpecCoreTests/Fixtures/account-mph.json`

**Interfaces:**
- Consumes: `ProfileRef` (Task 3), `Fetching`, `StubFetcher` (Task 4).
- Produces: `public struct Account: Decodable, Sendable { public let url: String; public let acct: String; public let displayName: String; public let note: String; public let fields: [Field] }`, `public struct Field: Decodable, Sendable { public let name: String; public let value: String; public let verifiedAt: Date? }` (snake_case keys, ISO 8601 with fractional seconds). `public struct LookupResult: Sendable { public let account: Account; public let checkedBy: String }`. `public enum AccountLookup { public static func lookup(_ ref: ProfileRef, using: Fetching) async -> LookupResult? }`.

- [ ] **Step 1: Write the failing tests.** The fixture is a real-shaped Mastodon account: two fields, one verified pointing at `https://mph.example/`, one at `https://github.com/mph`; a bio with a mention, a hashtag and a link to `https://blog.example/`.
  - `decodesFieldsAndVerification`: two fields; the first has `verifiedAt != nil`
  - `asksTheHomeServer`: a `ProfileRef(user: "jane", home: "example.social", viewedOn: "hachyderm.io")` requests `https://example.social/api/v1/accounts/lookup?acct=jane` first; `checkedBy == "example.social"`
  - `fallsBackToViewingServer`: home returns 500 → requests `https://hachyderm.io/api/v1/accounts/lookup?acct=jane@example.social`; `checkedBy == "hachyderm.io"`
  - `notFoundIsNil`: both 404 → `nil`
  - `garbageJSONIsNil`: a 200 HTML page → `nil`
- [ ] **Step 2:** `swift test --filter AccountLookupTests`. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** `swift test --filter AccountLookupTests`. Expected: PASS.
- [ ] **Step 5:** Commit `feat: look up the account on the person's own server first`.

### Task 6: Find the person's sites

**Files:**
- Create: `Sources/SocialSpecCore/SiteCandidates.swift`, `Sources/SocialSpecCore/HTMLText.swift`, `Tests/SocialSpecCoreTests/SiteCandidatesTests.swift`

**Interfaces:**
- Consumes: `Account` (Task 5).
- Produces:
  - `public struct SiteCandidate: Equatable, Sendable { public let origin: URL; public let verified: Bool }` (origin with no path or trailing slash, e.g. `https://mph.example`)
  - `public enum SiteCandidates { public static func from(_ account: Account, max: Int = 4) -> [SiteCandidate] }`
  - `enum HTMLText { static func links(in html: String, skippingClasses: [String]) -> [String]; public static func plain(_ html: String, max: Int = 280) -> String }` (`plain` strips tags, decodes entities including numeric ones, collapses whitespace, truncates with `…`)

- [ ] **Step 1: Write the failing tests:**
  - `verifiedFirst`: the fixture account → `[mph.example (verified), blog.example (unverified)]`
  - `skipsNonRootLinks`: `github.com/mph` is excluded; so are `https://x.test/?a=1` and `https://x.test/page`
  - `keepsRootWithSlash`: `https://x.test/` → origin `https://x.test`
  - `skipsMentionsAndHashtags`: bio `<a class="u-url mention" href="https://hachyderm.io/@a">` and `<a class="mention hashtag" href="https://hachyderm.io/tags/x">` are ignored
  - `dedupesKeepingVerified`: the same origin in an unverified bio link and a verified field → one candidate, verified
  - `capsAtFour`: six root links → four
  - `plainTextDecodesEntities`: `plain("<p>Tom &amp; Jerry&#39;s</p>") == "Tom & Jerry's"`
- [ ] **Step 2:** `swift test --filter SiteCandidatesTests`. Expected: FAIL.
- [ ] **Step 3:** Implement. Extract `<a …>` tags with a regex over the HTML Mastodon emits (`href="…"`, `class="…"`, either attribute order); http(s) only.
- [ ] **Step 4:** `swift test --filter SiteCandidatesTests`. Expected: PASS.
- [ ] **Step 5:** Commit `feat: pick a person's site roots from their profile`.

### Task 7: Sniff and probe a site

**Files:**
- Create: `Sources/SocialSpecCore/Sniff.swift`, `Sources/SocialSpecCore/SiteProbe.swift`, `Tests/SocialSpecCoreTests/SiteProbeTests.swift`, fixtures `about.md`, `following.opml`, `contact.vcf`, `rss.xml`, `atom.xml`, `feed.json`, `everything.html` (a 200 HTML page), `home-with-alternate.html`

**Interfaces:**
- Consumes: `Fetching` (Task 4), `SiteCandidate` (Task 6).
- Produces:
  - `enum Sniff { static func looksHTML(_ r: FetchResult) -> Bool; static func isOPML(_ text: String) -> Bool; static func isVCard(_ text: String) -> Bool; public static func feedKind(_ text: String) -> FeedKind? }`, `public enum FeedKind { case xml, json }`
  - `public struct SiteProbe: Sendable, Codable { public let origin: URL; public var about: String?; public var aboutURL: URL?; public var following: String?; public var contact: String?; public var feedURL: URL?; public var hasWellKnown: Bool { get } }`
  - `public enum Prober { public static func probe(_ origin: URL, using: Fetching) async -> SiteProbe }`: the three well-known files and the feed search, run concurrently.

- [ ] **Step 1: Write the failing tests:**
  - `findsAllThree`: origin serving the three fixtures and `/feed.xml` → all set; `aboutURL` is the about file's final URL
  - `htmlForEverythingSiteHasNothing`: every path returns `everything.html` with 200 → `hasWellKnown == false`, `feedURL == nil`
  - `aboutServedAsTextPlainCounts` / `aboutThatStartsWithTagIsRejected`
  - `feedSearchOrder`: `/feed.xml` 404, `/feed.json` valid → `feedURL` ends `/feed.json`; neither → the `<link rel="alternate" type="application/atom+xml" href="/atom.xml">` in `home-with-alternate.html`
  - `relativeFeedLinkResolvesAgainstFinalURL`: home redirected to `https://www.x.test/` with `href="/atom.xml"` → `https://www.x.test/atom.xml`
  - `feedKindDetects`: rss, atom (`feed`), RDF and JSON Feed (`version` containing `jsonfeed`) are recognised; HTML and plain JSON are `nil`
- [ ] **Step 2:** `swift test --filter SiteProbeTests`. Expected: FAIL.
- [ ] **Step 3:** Implement. The XML root element name comes from a small `XMLParser` delegate that stops after the first element.
- [ ] **Step 4:** `swift test --filter SiteProbeTests`. Expected: PASS.
- [ ] **Step 5:** Commit `feat: probe a site for SocialSpec files and a feed, sniffing every response`.

### Task 8: Parse front matter, vCard and OPML

**Files:**
- Create: `Sources/SocialSpecCore/FrontMatter.swift`, `Sources/SocialSpecCore/VCard.swift`, `Sources/SocialSpecCore/OPML.swift`, `Tests/SocialSpecCoreTests/ParserTests.swift`

**Interfaces:**
- Produces:
  - `public struct FrontMatter { public let meta: [String: String]; public let body: String; public static func split(_ md: String) -> FrontMatter }`
  - `public struct VCardProperty: Sendable { public let name: String; public let params: [String: String]; public let raw: String; public let value: String }`, `public enum VCard { public static func parse(_ text: String) -> [VCardProperty] }`
  - `public struct ContactCard: Sendable { public var name: String?; public var rows: [ContactRow] }`, `public struct ContactRow: Sendable, Identifiable { public let label: String; public let value: String; public let link: URL? }`, `public extension ContactCard { init(vcard: String) }`. Row labels and order as the userscript's `renderContact`: Name, Organization, Title, Email / `Email · preferred`, Phone, Website, social profile type or `Profile`, Address, Note.
  - `public struct OPMLEntry: Sendable, Identifiable { public let name: String; public let site: URL?; public let feed: URL? }`, `public struct OPMLGroup: Sendable, Identifiable { public let heading: String?; public let entries: [OPMLEntry] }`, `public struct OPMLDocument: Sendable { public let title: String?; public let groups: [OPMLGroup]; public var count: Int { get } }`, `public enum OPML { public static func parse(_ text: String) -> OPMLDocument? }`

- [ ] **Step 1: Write the failing tests:**
  - `frontMatterSplits`: `"---\nsummary: \"Hi\"\nname: 'Mike'\n---\nBody"` → `meta == ["summary": "Hi", "name": "Mike"]`, `body == "Body"`
  - `frontMatterWithBOM` (a leading `\u{FEFF}`) parses; `unclosedFrontMatterIsAllBody`: no closing `---` → `meta.isEmpty`, `body` is the whole input
  - `vcardUnfoldsAndUnescapes`: `"NOTE:line one\\nline\n  two\\, ok"` → value `"line one\nline two, ok"`
  - `vcardGroupedNames`: `item1.EMAIL;TYPE=work:a@b.test` → `name == "EMAIL"`, `params["TYPE"] == "work"`
  - `contactCardMarksPreferredEmail`: `EMAIL;PREF=1:a@b.test` → a row labelled `Email · preferred`
  - `contactCardDedupesSocialProfiles`: the same URL in `SOCIALPROFILE` and `X-SOCIALPROFILE` → one row
  - `opmlGroupsByFolder`: the fixture with a top-level entry and a folder "Friends" with two → groups `[nil: 1, "Friends": 2]`, `count == 3`; a name falls back from `title` to `text` to the site's host
  - `brokenOPMLIsNil`: `"<opml><body><outline"` → `nil`
- [ ] **Step 2:** `swift test --filter ParserTests`. Expected: FAIL.
- [ ] **Step 3:** Implement. OPML uses an `XMLParser` delegate keeping a stack of outlines (`xmlUrl`, `htmlUrl`/`url`, `title`/`text`).
- [ ] **Step 4:** `swift test --filter ParserTests`. Expected: PASS.
- [ ] **Step 5:** Commit `feat: parse about.md front matter, contact.vcf and following.opml`.

### Task 9: Parse feeds

**Files:**
- Create: `Sources/SocialSpecCore/Feed.swift`, `Tests/SocialSpecCoreTests/FeedTests.swift`

**Interfaces:**
- Consumes: `Sniff.feedKind`, `HTMLText.plain`.
- Produces: `public struct FeedItem: Sendable, Identifiable { public let title: String?; public let url: URL?; public let date: Date?; public let summary: String? }`, `public struct Feed: Sendable { public let title: String?; public let home: URL?; public let items: [FeedItem] }`, `public enum FeedParser { public static func parse(_ text: String, baseURL: URL, maxItems: Int = 15) -> Feed? }`

- [ ] **Step 1: Write the failing tests:**
  - `parsesRSS`, `parsesAtom`, `parsesJSONFeed`: from the Task 7 fixtures, title, home, the first item's title, absolute url, date and summary
  - `rssDatesBothFormats`: RFC 822 `pubDate` and `dc:date` ISO 8601 both parse
  - `relativeItemLinksResolve`: `<link>/p/1</link>` with base `https://x.test/feed.xml` → `https://x.test/p/1`
  - `capsAtFifteen`: a 40-item feed → 15 items
  - `titleStemDropsTitle`: title `"Went for a walk and…"`, summary `"Went for a walk and saw a heron"` → `title == nil`
  - `summaryIsPlainText`: `content:encoded` HTML → plain text, at most 280 characters
  - `malformedFeedIsNil`: truncated XML → `nil`
- [ ] **Step 2:** `swift test --filter FeedTests`. Expected: FAIL.
- [ ] **Step 3:** Implement with an `XMLParser` delegate (RSS `item`, Atom `entry`, Atom link preference `rel="alternate"`, then no `rel`, then the first link) and `JSONDecoder` for JSON Feed.
- [ ] **Step 4:** `swift test --filter FeedTests`. Expected: PASS.
- [ ] **Step 5:** Commit `feat: parse RSS, Atom and JSON feeds`.

### Task 10: Load a profile

**Files:**
- Create: `Sources/SocialSpecCore/ProfileLoader.swift`, `Sources/SocialSpecCore/ProbeCache.swift`, `Tests/SocialSpecCoreTests/ProfileLoaderTests.swift`

**Interfaces:**
- Consumes: Tasks 3 to 7.
- Produces:
  - `public enum Trust: Equatable, Sendable { case verified(by: String), backlink, unverified; public var line: String }` with `line` exactly `verified by <host>`, `site links back to this account`, `linked from profile, not verified`
  - `public struct SocialProfile: Sendable { public let account: Account; public let site: SiteProbe; public let trust: Trust }`
  - `public enum ProfileOutcome: Sendable { case found(SocialProfile); case nothing(checked: [URL]); case noSites; case accountNotFound }`
  - `public actor ProbeCache { public init(ttl: TimeInterval = 6 * 3600, now: @escaping @Sendable () -> Date = Date.init); public func probe(_ origin: URL, using: Fetching) async -> SiteProbe }`
  - `public struct ProfileLoader { public init(fetcher: Fetching, cache: ProbeCache); public func load(_ ref: ProfileRef) async -> ProfileOutcome }`

- [ ] **Step 1: Write the failing tests:**
  - `picksFirstSiteWithWellKnown`: candidate 1 has only a feed, candidate 2 has about.md → site 2
  - `feedOnlyFallback`: no well-known files anywhere, candidate 2 has a feed → site 2
  - `nothingNamesCheckedSites`: nothing anywhere → `.nothing(checked: [origin1, origin2])`
  - `noRootLinks` → `.noSites`; `lookupFails` → `.accountNotFound`
  - `trustVerifiedNamesServer`: verified candidate, looked up on `example.social` → `.verified(by: "example.social")`, `line == "verified by example.social"`
  - `trustBacklink`: unverified, contact.vcf contains the account URL (case-insensitive) → `.backlink`
  - `trustUnverified` → `line == "linked from profile, not verified"`
  - `cacheServesWithinTTL`: two loads within 6 h → the about URL is requested once; past 6 h (injected `now`) → twice
- [ ] **Step 2:** `swift test --filter ProfileLoaderTests`. Expected: FAIL.
- [ ] **Step 3:** Implement. Probe the candidates concurrently with a `TaskGroup`, keeping candidate order for the pick.
- [ ] **Step 4:** `swift test` (whole package). Expected: PASS.
- [ ] **Step 5:** Commit `feat: load a profile, pick a site and say how far to trust it`.

### Task 11: The inspector views

**Files:**
- Create: `Shared/InspectorModel.swift`, `Shared/InspectorView.swift`, `Shared/TrustLineView.swift`, `Shared/BlogView.swift`, `Shared/FollowingView.swift`, `Shared/ContactView.swift`, `Tests/SocialSpecCoreTests/InspectorTabsTests.swift`, `Sources/SocialSpecCore/InspectorTabs.swift`
- Delete: `Shared/ContentView.swift` (template), once the app root shows `HomeView` (Task 14). Until then the app root shows `InspectorView` for a hard-coded test handle in DEBUG.

**Interfaces:**
- Consumes: `ProfileLoader`, `ProfileOutcome`, `FeedParser`, `OPML`, `ContactCard`.
- Produces:
  - `public enum InspectorTab: String, CaseIterable, Sendable { case blog, about, following, contact }`, `public extension SiteProbe { var tabs: [InspectorTab] }` (in that order, only present ones; `blog` when `feedURL != nil`)
  - `@Observable final class InspectorModel { enum State { case loading, loaded(SocialProfile), message(String) }; init(input: [String], loader: ProfileLoader); var state: State; var tab: InspectorTab; func start() async }`. Messages, exactly: not a profile → `This doesn't look like a Mastodon profile link:\n<first input>`; `.accountNotFound` → `Couldn't find that account on <home>.`; `.noSites` → `This profile doesn't link to a website.`; `.nothing(checked)` → `No SocialSpec files or feed on <hosts joined by ", ">.`
  - `struct InspectorView: View { init(model: InspectorModel, onClose: (() -> Void)?) }`: header with the display name, `@acct` and site host, `TrustLineView`, a segmented `Picker` over `tabs`, the tab's content.

- [ ] **Step 1:** Test `InspectorTabsTests`: a probe with about and a feed → `[.blog, .about]`; all four → all in order; none → `[]`. Run `swift test --filter InspectorTabsTests`, expect FAIL; implement; expect PASS.
- [ ] **Step 2:** Build the views. **Blog** loads `feedURL` lazily: rows with the date (`.abbreviated`), the title, the summary; tapping opens the URL with `openURL`; a failed load shows `Couldn't load the feed.` with a link. **Following**: groups as sections; `.searchable` filter when `count > 25`; per entry `Link` to the site and a menu with Copy feed URL and `ShareLink(item: feed)`. **Contact**: rows from `ContactCard`; **Add to Contacts** on iOS presents `CNContactViewController(forUnknownContact:)` built from `CNContactVCardSerialization.contacts(with:)`; on macOS a `ShareLink` of the `.vcf` (a `Transferable` file with UTType `.vCard`), labelled Save Contact Card. A tab whose content fails to parse shows `Couldn't read this file.`
- [ ] **Step 3:** `factory build ios --run` and `factory build mac`; DEBUG root against a real SocialSpec profile (Mike's `@mph@hachyderm.io` works for dev only, not shipped). Expected: tabs appear and each renders. Screenshot for the record.
- [ ] **Step 4:** Commit `feat: Blog, Following and Contact views with the trust line`.

### Task 12: The About view

**Files:**
- Create: `Shared/AboutView.swift`, `Sources/SocialSpecCore/AboutDocument.swift`, `Tests/SocialSpecCoreTests/AboutDocumentTests.swift`
- Modify: `project.yml` (package `MarkdownUI`: `url: https://github.com/gonzalezreal/swift-markdown-ui`, `exactVersion: 2.4.1`, a dependency of the four targets)

**Interfaces:**
- Consumes: `FrontMatter`, `SiteProbe.about`, `aboutURL`.
- Produces: `public struct AboutDocument: Sendable { public let summary: String?; public let markdown: String; public let imageURLs: [URL] }`, `public extension AboutDocument { init(about: String, fileURL: URL, maxImages: Int = 12) }`. `markdown` has relative link and image targets rewritten to absolute URLs against `fileURL`, images past the 12th replaced by links, and raw HTML blocks removed.

- [ ] **Step 1: Write the failing tests:**
  - `summaryFromFrontMatter`
  - `resolvesRelativeImageAgainstFileURL`: `![me](../me.jpg)` with `https://x.test/.well-known/about.md` → `![me](https://x.test/me.jpg)`
  - `resolvesRelativeLinks`: `[cv](/cv)` → `https://x.test/cv`
  - `capsImagesAtTwelve`: 14 images → 12 in `imageURLs`; the 13th and 14th become `[alt](url)` links
  - `dropsRawHTML`: `<script>x</script>` and `<form>` blocks don't survive in `markdown`
- [ ] **Step 2:** `swift test --filter AboutDocumentTests`. Expected: FAIL.
- [ ] **Step 3:** Implement with regexes over Markdown link and image syntax; leave absolute `http(s)` and `mailto:` alone; drop any other scheme's link (keep the text).
- [ ] **Step 4:** `swift test --filter AboutDocumentTests`. Expected: PASS.
- [ ] **Step 5:** `AboutView`: the summary as a lede (`.headline`), then `Markdown(document.markdown)` with links opened through `openURL`. Check that MarkdownUI 2.4.1 resolves and builds for iOS 26 and macOS 26 (`factory build ios`, `factory build mac`); if it doesn't, stop and report rather than switching libraries.
- [ ] **Step 6:** Commit `feat: render about.md safely`.

### Task 13: Put the inspector in the share sheet

**Files:**
- Modify: both `ShareViewController.swift`
- Delete: `Shared/ReceivedView.swift`

**Interfaces:**
- Consumes: `SharedInput.strings` (Task 2), `InspectorModel`, `InspectorView` (Task 11).

- [ ] **Step 1:** Both controllers build `InspectorModel(input: await SharedInput.strings(in: items), loader: ProfileLoader(fetcher: URLSessionFetcher(), cache: ProbeCache()))`, host `InspectorView` with `onClose` completing the request, and call `start()`. On Mac keep `preferredContentSize` 440 × 600.
- [ ] **Step 2:** Memory: `factory build ios --run`, share a profile from Safari in the simulator to a site with a large following.opml, and watch the extension in Xcode's memory gauge (or `xcodebuildmcp` logs). Expected: well under 120 MB.
- [ ] **Step 3:** `factory local` (Mac) and `factory release ios`; Mike shares a profile from Ivory on both (**[keyboard]**). Expected: the sheet shows the tabs.
- [ ] **Step 4:** Commit `feat: the share sheet shows a person's SocialSpec profile`.

### Task 14: The app's home screen

**Files:**
- Create: `Shared/HomeView.swift`, `Shared/PublishYourOwnView.swift`, `Shared/Copy.swift`
- Modify: `SocialSpecInspector/SocialSpecInspectorApp.swift`, `SocialSpecInspectorMac/SocialSpecInspectorMacApp.swift`; delete `Shared/ContentView.swift`

**Interfaces:**
- Consumes: `InspectorModel`, `InspectorView`, `ProfileLink.parse`.

- [ ] **Step 1:** `HomeView`, in a `NavigationStack`, from top to bottom:
  1. What SocialSpec is: two or three sentences in `Copy.swift`, with a link to `https://socialspec.org`.
  2. "How to use it": share a profile from your Mastodon app; a short numbered list for Ivory (open the profile, tap the share button, choose SocialSpec Inspector).
  3. A text field, placeholder `Profile link or @user@server`, with an Inspect button (disabled until `ProfileLink.parse` succeeds) that pushes `InspectorView`. It accepts a paste.
  4. A link to `PublishYourOwnView`: the three files, what each holds and the path it goes at (`/.well-known/about.md`, `/.well-known/following.opml`, `/.well-known/contact.vcf`), and a link to socialspec.org.
  
  All copy lives in `Copy.swift`, in plain words, and says nothing about Mike or puddingtime.
- [ ] **Step 2:** Both app roots show `HomeView`; remove the DEBUG test handle from Task 11.
- [ ] **Step 3:** `factory build ios --run`, `factory build mac`. Paste `@mph@hachyderm.io` (dev check only) → the inspector opens. Screenshots for the record.
- [ ] **Step 4:** Commit `feat: a home screen that explains SocialSpec and inspects a pasted profile`.

### Task 15: Mac Services menu entry (only if Task 2 found Ivory for Mac doesn't offer the extension)

**Files:**
- Create: `SocialSpecInspectorMac/ServicesProvider.swift`
- Modify: `project.yml` (`NSServices` in the Mac app's `Info.plist`: menu item `Inspect SocialSpec Profile`, `NSMessage: inspectProfile`, `NSSendTypes: [public.utf8-plain-text, public.url]`)

**Interfaces:**
- Consumes: `ProfileLink.parse`, `HomeView` navigation.

- [ ] **Step 1:** `ServicesProvider.inspectProfile(_:userData:error:)` reads the pasteboard's string or URL, brings the app forward and opens the inspector for it. Register with `NSApp.servicesProvider` at launch.
- [ ] **Step 2:** `factory local`; select a profile link in Ivory (or any text), then Services → Inspect SocialSpec Profile (**[keyboard]**, Mike). Expected: the app opens on that profile.
- [ ] **Step 3:** Commit `feat: inspect a selected profile link from the Services menu`.

### Task 16: Public repo, privacy and first releases

**Files:**
- Create: `README.md`, `LICENSE` (MIT, "Michael Hall"), `PRIVACY.md`, `SocialSpecInspector/PrivacyInfo.xcprivacy`, `SocialSpecInspectorShare/PrivacyInfo.xcprivacy`, `SocialSpecInspectorMac/PrivacyInfo.xcprivacy`, `SocialSpecInspectorMacShare/PrivacyInfo.xcprivacy`, `RELEASE_NOTES.md`
- Modify: `project.yml` (the privacy manifests as resources of their targets)

- [ ] **Step 1:** `PRIVACY.md`: the app collects nothing; it sends requests only to the Mastodon server(s) of the profile you share and to that person's website, from your device; it keeps a cache in memory only while it runs; no accounts, analytics or crash reporting. Each `PrivacyInfo.xcprivacy`: `NSPrivacyTracking false`, no collected data types, no tracking domains, no required-reason APIs (add one only if the build's privacy report lists it).
- [ ] **Step 2:** `README.md`: what it does, the two install links, how it decides what to trust (the three trust lines), what it fetches, the userscript gist for the web, the license.
- [ ] **Step 3:** **Stop for Mike's go-ahead** before making the repo public: `gh repo create pdxmph/socialspec-inspector --public --source . --push`. Publishing code is outward-facing.
- [ ] **Step 4:** `factory release all` (Mac DMG with Sparkle on dist; iOS ad hoc for Mike's devices). Expected: install pages at `https://dist.puddingtime.net/socialspec-inspector/mac/install.html` and `/ios/install.html`.
- [ ] **Step 5:** Once Mike has made the App Store Connect app record (**[keyboard]**): `factory testflight`. Then Mike adds the build to an external group with the privacy URL `https://github.com/pdxmph/socialspec-inspector/blob/main/PRIVACY.md` and turns on the public link.
- [ ] **Step 6:** Commit `docs: README, privacy policy and license` (the release commits are the factory's own).

### Task 17: Close out in the corpus

- [ ] **Step 1:** Read and then update through the Corpus MCP, in one write:
  - `products/socialspec/socialspec-inspector-design.md`: record the App Group deviation, the Ivory share check's results and the Services decision.
  - `products/socialspec/ideas/socialspec-profile-inspector-for-mastodon-and.md`: `state: implemented` if TestFlight and the DMG are out, else `active`; say what shipped and where to get it.
  - `products/socialspec/README.md`: the repo, the install links, what's not checked.
- [ ] **Step 2:** Tick everything in `.claude/TASKS.md`; final handoff with the install links.
