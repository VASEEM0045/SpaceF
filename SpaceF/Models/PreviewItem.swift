import Foundation

/// Quick search & extension filter chips available in Browse and Category views.
enum FileFilterChip: String, CaseIterable, Identifiable, Sendable {
    case all = "All"
    case ipa = ".ipa"
    case zip = ".zip"
    case mp4 = ".mp4"
    case images = "Images"
    case over500MB = ">500MB"

    var id: String { rawValue }

    func matches(_ item: StorageItem) -> Bool {
        switch self {
        case .all:
            return true
        case .ipa:
            return ["ipa", "tipa"].contains(item.fileExtension)
        case .zip:
            return ["zip", "rar", "7z", "tar", "gz", "tgz"].contains(item.fileExtension)
        case .mp4:
            return ["mp4", "mov", "mkv", "m4v"].contains(item.fileExtension)
        case .images:
            return ["jpg", "jpeg", "png", "heic", "heif", "webp", "gif"].contains(item.fileExtension)
        case .over500MB:
            return item.sizeBytes >= 524_288_000
        }
    }
}

/// Preview target passed to `FilePreviewSheet`.
struct PreviewTarget: Identifiable, Hashable, Sendable {
    let id: String
    let item: StorageItem

    init(_ item: StorageItem) {
        self.id = item.path
        self.item = item
    }

    var prefersTextInspector: Bool {
        switch item.fileExtension {
        case "txt", "md", "log", "json", "plist", "xml", "yml", "yaml",
             "swift", "py", "sh", "csv", "ini", "conf", "cfg", "h", "m", "c", "cpp", "js", "ts":
            return true
        default:
            return false
        }
    }
}
