# SocialSpec Inspector privacy policy

SocialSpec Inspector collects nothing about you.

- **What it sends, and to whom.** When you share or enter a Mastodon profile, the app asks that account's
  Mastodon server (and, if that fails, the server the link came from) for the public profile. It then asks
  the websites linked from that profile for their public SocialSpec files (`/.well-known/about.md`,
  `/.well-known/following.opml`, `/.well-known/contact.vcf`) and their feed. These requests go straight from
  your device to those servers. Each one names the app in its User-Agent, as `SocialSpecInspector/<version>`.
- **What it keeps.** Results are kept in memory for up to six hours while the app is running, then
  forgotten. The app keeps no cache on disk. The one thing it saves is a short list of the last 20 people
  you looked up (their name and `@user@server`), so the home screen can offer them again; it stays on your
  device, in storage the app and its share extension share, and Clear on the home screen deletes it. The
  app doesn't sync it or send it anywhere.
- **What it doesn't do.** No accounts, no sign-in, no analytics, no advertising, no tracking and no crash
  reporting service. There is no server of ours.
- **Contacts.** If you choose Add to Contacts, the system's contact card opens and you decide whether to
  save it. The app never reads your contacts.

Questions: open an issue at https://github.com/pdxmph/socialspec-inspector/issues.

Last updated 2026-11-27.
