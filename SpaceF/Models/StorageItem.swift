import Foundation

/// Visual classification for icons and sorting by type.
enum StorageItemCategory: String, Sendable, Comparable {
    case folder
    case dcimFolder
    case downloadFolder
    case picturesFolder
    case moviesFolder
    case containersFolder
    case hiddenFolder
    case archive
    case image
    case video
    case audio
    case document
    case code
    case application
    case gameRom
    case symlink
    case other

    static func < (lhs: StorageItemCategory, rhs: StorageItemCategory) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    static func classify(name: String, isDirectory: Bool, isSymlink: Bool) -> StorageItemCategory {
        if isSymlink && !isDirectory {
            return .symlink
        }
        let lowerName = name.lowercased()
        if isDirectory {
            switch lowerName {
            case "dcim": return .dcimFolder
            case "download", "downloads": return .downloadFolder
            case "pictures", "photos", "photodata", "images": return .picturesFolder
            case "movies", "videos", "video": return .moviesFolder
            case "containers", "application", "applications": return .containersFolder
            default:
                return name.hasPrefix(".") ? .hiddenFolder : .folder
            }
        }

        let ext = (name as NSString).pathExtension.lowercased()
        switch ext {
        case "zip", "tar", "gz", "tgz", "bz2", "xz", "7z", "rar", "ipsw", "xip":
            return .archive
        case "ipa", "tipa", "app", "deb":
            return .application
        case "nsp", "xci", "iso", "bin", "dylib", "dmg":
            return .gameRom
        case "jpg", "jpeg", "png", "heic", "heif", "gif", "webp", "bmp", "tiff", "svg", "dng", "raw":
            return .image
        case "mp4", "mov", "m4v", "mkv", "avi", "webm", "flv":
            return .video
        case "mp3", "m4a", "aac", "wav", "flac", "ogg", "caf", "aiff":
            return .audio
        case "pdf", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "txt", "md", "rtf", "csv", "epub":
            return .document
        case "swift", "m", "h", "c", "cpp", "py", "js", "ts", "json", "plist", "xml", "yml", "yaml", "sh", "log", "sql", "db", "sqlite":
            return .code
        default:
            return .other
        }
    }
}

/// Sort criteria available in the analyzer header and sort menu.
enum SortOption: String, CaseIterable, Identifiable, Sendable {
    case size = "Size"
    case name = "Name"
    case date = "Date"
    case type = "Type"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .size: return "internaldrive"
        case .name: return "textformat.abc"
        case .date: return "calendar"
        case .type: return "square.grid.2x2"
        }
    }
}

/// Immutable, preformatted snapshot of a single file or directory entry.
/// Precomputing display strings keeps SwiftUI `body` evaluation fast during scrolling.
struct StorageItem: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let displayName: String
    let subtitle: String?
    let path: String
    let isDirectory: Bool
    let isSymlink: Bool
    let isProtected: Bool
    let sizeBytes: Int64
    let logicalBytes: Int64
    let fileCount: Int
    let folderCount: Int
    let modificationDate: Date?
    let permissions: UInt16
    let ownerUID: UInt32
    let groupGID: UInt32
    let inode: UInt64
    let category: StorageItemCategory
    let storagePercentage: Double
    let formattedSize: String
    let formattedPercentage: String
    let formattedCounts: String
    let hasAccessError: Bool

    var url: URL {
        URL(fileURLWithPath: path)
    }

    var fileExtension: String {
        (name as NSString).pathExtension.lowercased()
    }

    init(
        name: String,
        displayName: String? = nil,
        subtitle: String? = nil,
        path: String,
        isDirectory: Bool,
        isSymlink: Bool,
        sizeBytes: Int64,
        logicalBytes: Int64,
        fileCount: Int,
        folderCount: Int,
        modificationDate: Date?,
        permissions: UInt16,
        ownerUID: UInt32,
        groupGID: UInt32,
        inode: UInt64,
        totalDeviceBytes: Int64,
        hasAccessError: Bool = false
    ) {
        self.id = path
        self.name = name
        self.displayName = displayName ?? name
        self.subtitle = subtitle
        self.path = path
        self.isDirectory = isDirectory
        self.isSymlink = isSymlink
        self.isProtected = PathSafety.deletionBlockReason(for: path) != nil
        self.sizeBytes = sizeBytes
        self.logicalBytes = logicalBytes
        self.fileCount = fileCount
        self.folderCount = folderCount
        self.modificationDate = modificationDate
        self.permissions = permissions
        self.ownerUID = ownerUID
        self.groupGID = groupGID
        self.inode = inode
        self.category = StorageItemCategory.classify(
            name: name,
            isDirectory: isDirectory,
            isSymlink: isSymlink
        )
        let pct = totalDeviceBytes > 0
            ? (Double(sizeBytes) / Double(totalDeviceBytes)) * 100.0
            : 0.0
        self.storagePercentage = pct
        self.formattedSize = SpaceFormatting.byteCount(sizeBytes)
        self.formattedPercentage = SpaceFormatting.percentage(pct)
        self.formattedCounts = SpaceFormatting.storageCount(files: fileCount, folders: folderCount)
        self.hasAccessError = hasAccessError
    }
}
