import Foundation

/// Throttled snapshot emitted while scanning a directory tree.
struct ScanProgress: Equatable, Sendable {
    let currentEntry: String
    let scannedItems: Int
    let completedTopLevel: Int
    let totalTopLevel: Int
    let scannedBytes: Int64

    static let idle = ScanProgress(
        currentEntry: "",
        scannedItems: 0,
        completedTopLevel: 0,
        totalTopLevel: 0,
        scannedBytes: 0
    )

    var fraction: Double? {
        guard totalTopLevel > 0 else { return nil }
        return min(1.0, max(0.0, Double(completedTopLevel) / Double(totalTopLevel)))
    }

    var formattedScannedBytes: String {
        SpaceFormatting.byteCount(scannedBytes)
    }
}
