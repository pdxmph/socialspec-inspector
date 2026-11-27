import SocialSpecCore

extension RecentLookupStore {
    /// The App Group the app and its share extension both open (project.yml entitlements).
    #if os(iOS)
    static let appGroup = "group.com.mph.SocialSpecInspector"
    #else
    static let appGroup = "WS4GXJ44LJ.com.mph.SocialSpecInspector"
    #endif

    /// Nil only when the build lacks the App Group entitlement; the app then keeps no list.
    static let shared = RecentLookupStore(appGroup: appGroup)
}
