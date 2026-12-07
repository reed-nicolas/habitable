import Foundation

/// Data spec 10.1: the small settings kept in UserDefaults.
struct Preferences {
    let defaults: UserDefaults

    private enum Key {
        static let isSignedIn = "session.isSignedIn"
        static let favoriteIDs = "favorites.buildingIDs"
    }

    /// A mock sign-in flag. It gives no per-person access control.
    var isSignedIn: Bool {
        get { defaults.bool(forKey: Key.isSignedIn) }
        nonmutating set { defaults.set(newValue, forKey: Key.isSignedIn) }
    }

    /// Newest first.
    var favoriteIDs: [String] {
        get { defaults.stringArray(forKey: Key.favoriteIDs) ?? [] }
        nonmutating set { defaults.set(newValue, forKey: Key.favoriteIDs) }
    }

    func reset() {
        for key in [Key.isSignedIn, Key.favoriteIDs] {
            defaults.removeObject(forKey: key)
        }
    }
}
