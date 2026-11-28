# SocialSpec Inspector

See what someone's own website says about them, straight from your Mastodon app.

Open a profile in Ivory (or Ice Cubes, Mastodon's app, Safari…), tap share, and choose **SocialSpec Inspector**.
If the website on that profile publishes [SocialSpec](https://socialspec.org) files, a sheet shows:

- **Blog**: their recent posts, from the site's feed
- **About**: their `about.md`
- **Following**: who they follow, from `following.opml`, with each feed ready to copy or share to your reader
- **Contact**: their `contact.vcf`, with Add to Contacts

You can also open the app and paste a profile link or `@user@server`.

**Keyboard shortcut:** the app adds an **Inspect a Profile** action to Shortcuts. Copy a profile's link (in Ivory: Copy Link), then run the action; with no profile given it uses the clipboard. To give it a key, open Shortcuts, make a shortcut from the action, and add a keyboard shortcut in its details (Mac), or run it from Spotlight or Siri.

<p>
  <img src="docs/screenshots/iphone-blog.png" width="200" alt="A profile's Blog tab: the site's latest posts">
  <img src="docs/screenshots/iphone-about.png" width="200" alt="The About tab: the site's about.md">
  <img src="docs/screenshots/iphone-following.png" width="200" alt="The Following tab: the feeds they follow, each ready to share to a reader">
  <img src="docs/screenshots/iphone-contact.png" width="200" alt="The Contact tab: their contact card, with Add to Contacts">
  <img src="docs/screenshots/iphone-home.png" width="200" alt="The home screen: look someone up, recent lookups, how to use it">
</p>

## Install

- **Mac:** https://dist.puddingtime.net/socialspec-inspector/mac/install.html (notarized, updates itself)
- **iPhone and iPad:** https://testflight.apple.com/join/xhgXDUZd (TestFlight; install the TestFlight app first)

## How it decides what to trust

Every view says where the files came from and how sure it is the site is this person's:

- **verified by `<server>`**: the account's Mastodon server confirmed the site links back with `rel="me"`
- **site links back to this account**: the site's `contact.vcf` names this account
- **linked from profile, not verified**: neither of the above, so take it with a grain of salt

Only links to a site's root count: a link to `github.com/you` isn't your site.

## What it fetches

The profile from the account's server, then from up to four linked sites:
`/.well-known/about.md`, `/.well-known/following.opml`, `/.well-known/contact.vcf`, and a feed
(`/feed.xml`, `/feed.json`, or the homepage's `<link rel="alternate">`). Every response is checked to be
the file it claims to be. Requests time out after 10 seconds and stop at 2 MB. Nothing leaves your device
except those requests; see [PRIVACY.md](PRIVACY.md).

On the web, the same thing exists as a userscript for Mastodon:
https://gist.github.com/pdxmph/f229429d549d69cc4753bb7cd6041a34

## Building

`swift test` runs the core tests. The app is built and released with the author's factory tooling;
`project.yml` is an [XcodeGen](https://github.com/yonaskolb/XcodeGen) spec.

## License

MIT. See [LICENSE](LICENSE).

The app icon adds a magnifier to the SocialSpec mark from [socialspec.org](https://socialspec.org) (sources in `design/`). The mark is SocialSpec's and isn't covered by the MIT license.
