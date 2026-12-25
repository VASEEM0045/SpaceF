import Foundation

/// Quick navigation preset for jumping across unsandboxed iOS roots (or Simulator fallback).
struct RootLocation: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let subtitle: String
    let path: String
    let systemImage: String
}

/// Breadcrumb component representing a tappable ancestor segment.
struct BreadcrumbSegment: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let path: String
    let isRoot: Bool
}

/// Filesystem safety checks, sandbox detection, and critical path protection.
enum PathSafety {
    /// Paths whose subtree must NEVER be deleted or moved by the app.
    private static let protectedSubtreeRoots: [String] = [
        "/System",
        "/usr",
        "/bin",
        "/sbin"
    ]

    /// Exact directory roots blocked from deletion to prevent catastrophic wipes.
    private static let protectedExactRoots: Set<String> = [
        "/",
        "/Library",
        "/Library/Caches",
        "/Applications",
        "/private",
        "/private/var",
        "/private/var/mobile",
        "/private/var/mobile/Media",
        "/private/var/mobile/Containers",
        "/var",
        "/var/mobile",
        "/var/mobile/Media",
        "/var/mobile/Containers",
        "/etc",
        "/private/etc",
        "/dev",
        "/cores",
        "/Developer"
    ]

    /// Virtual pseudo-filesystems that should not be recursively walked.
    static let nonTraversableDirectories: Set<String> = [
        "/dev",
        "/net",
        "/home",
        "/.vol"
    ]

    static func normalize(_ rawPath: String) -> String {
        guard !rawPath.isEmpty else { return "/" }
        let standardized = (rawPath as NSString).standardizingPath
        if standardized.isEmpty { return "/" }
        if standardized.count > 1 && standardized.hasSuffix("/") {
            return String(standardized.dropLast())
        }
        return standardized
    }

    /// Detects whether the current process has unsandboxed read access outside its app container.
    static func isUnsandboxed() -> Bool {
        let fm = FileManager.default
        if (try? fm.contentsOfDirectory(atPath: "/var/mobile")) != nil {
            return true
        }
        if (try? fm.contentsOfDirectory(atPath: "/var/mobile/Media")) != nil {
            return true
        }
        return false
    }

    /// Default initial directory: `/var/mobile` on TrollStore 2, or app container on Simulator.
    static func defaultStartPath(unsandboxed: Bool) -> String {
        guard unsandboxed else {
            return normalize(NSHomeDirectory())
        }
        let fm = FileManager.default
        if (try? fm.contentsOfDirectory(atPath: "/var/mobile")) != nil {
            return "/var/mobile"
        }
        if (try? fm.contentsOfDirectory(atPath: "/var/mobile/Media")) != nil {
            return "/var/mobile/Media"
        }
        return "/"
    }

    /// Preset quick-jump locations adapted to runtime privilege level.
    static func availableRoots(unsandboxed: Bool) -> [RootLocation] {
        if unsandboxed {
            return [
                RootLocation(
                    id: "/var/mobile",
                    title: "Mobile Home",
                    subtitle: "/var/mobile",
                    path: "/var/mobile",
                    systemImage: "iphone"
                ),
                RootLocation(
                    id: "/var/mobile/Downloads",
                    title: "Downloads",
                    subtitle: "/var/mobile/Downloads",
                    path: "/var/mobile/Downloads",
                    systemImage: "arrow.down.circle.fill"
                ),
                RootLocation(
                    id: "/var/mobile/Media/DCIM",
                    title: "DCIM / Media",
                    subtitle: "/var/mobile/Media/DCIM",
                    path: "/var/mobile/Media/DCIM",
                    systemImage: "camera.fill"
                ),
                RootLocation(
                    id: "/var/mobile/Containers/Data/Application",
                    title: "App Data Containers",
                    subtitle: "/var/mobile/Containers/Data/Application",
                    path: "/var/mobile/Containers/Data/Application",
                    systemImage: "square.grid.2x2.fill"
                ),
                RootLocation(
                    id: "/var/containers/Bundle/Application",
                    title: "TrollStore Apps",
                    subtitle: "/var/containers/Bundle/Application",
                    path: "/var/containers/Bundle/Application",
                    systemImage: "shippingbox.fill"
                ),
                RootLocation(
                    id: "/",
                    title: "System Root",
                    subtitle: "/",
                    path: "/",
                    systemImage: "internaldrive"
                )
            ]
        }

        let home = normalize(NSHomeDirectory())
        let docs = normalize((home as NSString).appendingPathComponent("Documents"))
        return [
            RootLocation(
                id: home,
                title: "App Container (Sandbox)",
                subtitle: home,
                path: home,
                systemImage: "shippingbox"
            ),
            RootLocation(
                id: docs,
                title: "Documents",
                subtitle: docs,
                path: docs,
                systemImage: "doc.fill"
            )
        ]
    }

    /// Returns a human-readable reason if deleting or moving the path is blocked, or `nil` if allowed.
    static func deletionBlockReason(for rawPath: String) -> String? {
        let normalized = normalize(rawPath)
        let resolved = normalize(URL(fileURLWithPath: normalized).resolvingSymlinksInPath().path)
        let candidates = Set([normalized, resolved])

        for candidate in candidates {
            if protectedExactRoots.contains(candidate) {
                return "\"\(candidate)\" is a critical iOS system or root directory and cannot be removed."
            }
            for root in protectedSubtreeRoots {
                if candidate == root || candidate.hasPrefix(root + "/") {
                    return "\"\(candidate)\" is inside protected system path \"\(root)\" and cannot be removed."
                }
            }
            // Protect /private/System etc.
            if candidate == "/private/Library/Caches" {
                return "\"\(candidate)\" is a protected cache root directory and cannot be removed."
            }
        }
        return nil
    }

    /// Builds tappable breadcrumb segments from an absolute POSIX path.
    static func breadcrumbs(for rawPath: String) -> [BreadcrumbSegment] {
        let normalized = normalize(rawPath)
        if normalized == "/" {
            return [BreadcrumbSegment(id: "/", title: "/", path: "/", isRoot: true)]
        }

        var segments: [BreadcrumbSegment] = [
            BreadcrumbSegment(id: "/", title: "/", path: "/", isRoot: true)
        ]
        var running = ""
        for part in normalized.split(separator: "/") {
            let component = String(part)
            running += "/" + component
            segments.append(
                BreadcrumbSegment(
                    id: running,
                    title: component,
                    path: running,
                    isRoot: false
                )
            )
        }
        return segments
    }

    static func displayTitle(for rawPath: String) -> String {
        let normalized = normalize(rawPath)
        if normalized == "/" {
            return "All Files"
        }
        return (normalized as NSString).lastPathComponent
    }

    static func parentPath(of rawPath: String) -> String? {
        let normalized = normalize(rawPath)
        guard normalized != "/" else { return nil }
        let parent = (normalized as NSString).deletingLastPathComponent
        return parent.isEmpty ? "/" : normalize(parent)
    }
}
