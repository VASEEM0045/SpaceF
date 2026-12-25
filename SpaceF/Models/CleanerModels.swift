import Foundation

/// Configurable minimum size options for the Large Files Finder.
enum LargeFileThreshold: Int64, CaseIterable, Identifiable, Sendable {
    case mb50 = 52_428_800
    case mb100 = 104_857_600
    case mb250 = 262_144_000
    case mb500 = 524_288_000
    case gb1 = 1_073_741_824

    var id: Int64 { rawValue }

    var label: String {
        switch self {
        case .mb50: return "> 50 MB"
        case .mb100: return "> 100 MB"
        case .mb250: return "> 250 MB"
        case .mb500: return "> 500 MB"
        case .gb1: return "> 1 GB"
        }
    }
}

/// Sub-sections inside the Cleaner tab.
enum CleanerSection: String, CaseIterable, Identifiable, Sendable {
    case largeFiles = "Large Files"
    case junkCaches = "Caches & Temp"
    case emptyItems = "Empty & 0-Byte"

    var id: String { rawValue }
}

/// Complete snapshot produced by `DashboardIndexService` powering both Dashboard & Cleaner.
struct StorageIndexSnapshot: Sendable {
    let scannedRoot: String
    let scannedAt: Date
    let totalIndexedBytes: Int64
    let totalFilesScanned: Int
    let categories: [DashboardCategory: CategorySummary]
    let largeFiles: [StorageItem]       // All files >= 50 MB, sorted largest-first
    let cacheDirectories: [StorageItem] // Safe-to-clear Library/Caches or tmp directories
    let emptyDirectories: [StorageItem]
    let zeroByteFiles: [StorageItem]

    static let empty = StorageIndexSnapshot(
        scannedRoot: "",
        scannedAt: .distantPast,
        totalIndexedBytes: 0,
        totalFilesScanned: 0,
        categories: [:],
        largeFiles: [],
        cacheDirectories: [],
        emptyDirectories: [],
        zeroByteFiles: []
    )

    var totalCacheBytes: Int64 {
        cacheDirectories.reduce(0) { $0 + $1.sizeBytes }
    }

    var totalLargeBytes: Int64 {
        largeFiles.reduce(0) { $0 + $1.sizeBytes }
    }
}
