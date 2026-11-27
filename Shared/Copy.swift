/// Every sentence the home screens show, in one place.
enum Copy {
    static let whatTitle = "What is SocialSpec?"
    static let what = """
    SocialSpec is a few small files a personal website can publish: who you are (about.md), \
    who you follow (following.opml) and how to reach you (contact.vcf). They live on your own site, \
    so they're yours, and any app can read them.
    """
    static let howTitle = "How to use it"
    static let howSteps = [
        "Open someone's profile in your Mastodon app.",
        "Tap the share button.",
        "Choose SocialSpec Inspector.",
    ]
    static let howNote = """
    If the website on their profile publishes SocialSpec files, you'll see their blog, \
    their about page, who they follow and how to reach them.
    """
    static let pasteTitle = "Look someone up"
    static let pastePlaceholder = "Profile link or @user@server"
    static let inspect = "Inspect"
    static let recentTitle = "Recent"
    static let recentClear = "Clear"
    static let recentNote = "Kept on this device only."
    static let publishTitle = "Publish your own"
    static let publishIntro = """
    Put any of these files on your website, then link your site from your Mastodon profile \
    (verified with rel="me" if you can).
    """
    static let files: [(path: String, what: String)] = [
        ("/.well-known/about.md", "A short page about you, in Markdown. Front matter can hold a one-line summary."),
        ("/.well-known/following.opml", "The feeds you follow, as an OPML file. Folders become groups."),
        ("/.well-known/contact.vcf", "A contact card (vCard) with how you'd like to be reached."),
    ]
    static let learnMore = "Learn more at socialspec.org"
}
