import Foundation

/// Real device volume capacity metrics read via `URLResourceValues`.
struct DeviceStorageStats: Equatable, Sendable {
    let totalBytes: Int64
    let usedBytes: Int64
    let availableBytes: Int64

    static let empty = DeviceStorageStats(totalBytes: 0, usedBytes: 0, availableBytes: 0)

    var formattedTotal: String { SpaceFormatting.byteCount(totalBytes) }
    var formattedUsed: String { SpaceFormatting.byteCount(usedBytes) }
    var formattedAvailable: String { SpaceFormatting.byteCount(availableBytes) }

    var usedFraction: Double {
        guard totalBytes > 0 else { return 0 }
        return min(1.0, max(0.0, Double(usedBytes) / Double(totalBytes)))
    }

    var availableFraction: Double {
        guard totalBytes > 0 else { return 0 }
        return min(1.0, max(0.0, Double(availableBytes) / Double(totalBytes)))
    }
}
