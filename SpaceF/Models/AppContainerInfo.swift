import Foundation

/// Human-readable app metadata resolved from iOS container metadata plists
/// and `/var/containers/Bundle/Application/*/Info.plist`.
struct AppContainerInfo: Equatable, Hashable, Sendable {
    let bundleID: String
    let displayName: String
    let version: String?
    let bundlePath: String?
}
