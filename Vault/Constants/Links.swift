import Foundation

// The single allowlisted outbound URL in the entire codebase. §5.2 + §5.5.
// The privacy audit script greps the source tree for `http` and excludes only this file.
enum Links {
    static let privacyPolicy = URL(string: "https://vault.app/privacy")!
}
