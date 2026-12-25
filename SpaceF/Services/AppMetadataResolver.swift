import Foundation

/// Resolves real human-readable app names and bundle identifiers for iOS UUID containers
/// under `/var/mobile/Containers/Data/Application` and `/var/containers/Bundle/Application`.
actor AppMetadataResolver {
    static let shared = AppMetadataResolver()

    private let bundleRoots = [
        "/var/containers/Bundle/Application",
        "/private/var/containers/Bundle/Application"
    ]

    private var cachedByBundleID: [String: AppContainerInfo] = [:]
    private var cachedByContainerPath: [String: AppContainerInfo] = [:]
    private var didIndexBundles = false

    /// Returns resolved app info for a container directory UUID path if available.
    func resolveContainer(at path: String) -> AppContainerInfo? {
        ensureBundleIndex()
        let normalized = PathSafety.normalize(path)
        if let cached = cachedByContainerPath[normalized] {
            return cached
        }

        // Case 1: Data container — read `.com.apple.mobile_container_manager.metadata.plist`
        let metadataPath = (normalized as NSString)
            .appendingPathComponent(".com.apple.mobile_container_manager.metadata.plist")
        if let dict = NSDictionary(contentsOfFile: metadataPath),
           let bundleID = dict["MCMMetadataIdentifier"] as? String,
           !bundleID.isEmpty {
            if let indexed = cachedByBundleID[bundleID] {
                cachedByContainerPath[normalized] = indexed
                return indexed
            }
            let fallback = AppContainerInfo(
                bundleID: bundleID,
                displayName: Self.humanizeBundleID(bundleID),
                version: nil,
                bundlePath: nil
            )
            cachedByContainerPath[normalized] = fallback
            return fallback
        }

        // Case 2: Bundle container — inspect child `*.app/Info.plist`
        if let info = Self.readAppBundleInfo(inside: normalized) {
            cachedByBundleID[info.bundleID] = info
            cachedByContainerPath[normalized] = info
            return info
        }

        return nil
    }

    func invalidate() {
        didIndexBundles = false
        cachedByBundleID.removeAll()
        cachedByContainerPath.removeAll()
    }

    // MARK: - Helpers

    static func isContainerParentDirectory(_ path: String) -> Bool {
        let lower = PathSafety.normalize(path).lowercased()
        return lower == "/var/mobile/containers/data/application"
            || lower == "/private/var/mobile/containers/data/application"
            || lower == "/var/containers/bundle/application"
            || lower == "/private/var/containers/bundle/application"
            || lower == "/var/mobile/containers/shared/appgroup"
            || lower == "/private/var/mobile/containers/shared/appgroup"
    }

    private func ensureBundleIndex() {
        guard !didIndexBundles else { return }
        didIndexBundles = true
        let fm = FileManager.default

        for root in bundleRoots {
            guard let uuids = try? fm.contentsOfDirectory(atPath: root) else { continue }
            for uuid in uuids {
                let containerPath = (root as NSString).appendingPathComponent(uuid)
                if let info = Self.readAppBundleInfo(inside: containerPath) {
                    cachedByBundleID[info.bundleID] = info
                    cachedByContainerPath[containerPath] = info
                }
            }
        }
    }

    private static func readAppBundleInfo(inside containerPath: String) -> AppContainerInfo? {
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(atPath: containerPath),
              let appDir = entries.first(where: { $0.hasSuffix(".app") }) else {
            return nil
        }

        let appPath = (containerPath as NSString).appendingPathComponent(appDir)
        let infoPlistPath = (appPath as NSString).appendingPathComponent("Info.plist")
        guard let plist = NSDictionary(contentsOfFile: infoPlistPath),
              let bundleID = plist["CFBundleIdentifier"] as? String,
              !bundleID.isEmpty else {
            return nil
        }

        let displayName = (plist["CFBundleDisplayName"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            ?? (plist["CFBundleName"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            ?? (appDir as NSString).deletingPathExtension

        let version = plist["CFBundleShortVersionString"] as? String
        return AppContainerInfo(
            bundleID: bundleID,
            displayName: displayName,
            version: version,
            bundlePath: appPath
        )
    }

    private static func humanizeBundleID(_ bundleID: String) -> String {
        let tail = bundleID.split(separator: ".").last.map(String.init) ?? bundleID
        return tail.replacingOccurrences(of: "-", with: " ").capitalized
    }
}
